# File: tests/test_fit_match_db.py
# Purpose: End-to-end check against a database that has the schema and the
#          seed files loaded. Read-only, but point it at a throwaway database
#          anyway (DB_NAME etc. in the environment). Skipped if it can't connect.
#   python -m unittest discover -s tests -t .

import unittest

from bikefit.calc import Fitted, bicycle_h, evaluate, stock_check
from bikefit.settings import Settings

try:
    from bikefit.db import get_connection
    from bikefit.data import load_sizes
    with get_connection() as _c:
        SIZES = load_sizes(_c)
except Exception:          # no database, or not loaded
    SIZES = []


def find(frame_part, size):
    for s in SIZES:
        if frame_part in s.frame and s.size == size:
            return s
    raise KeyError((frame_part, size))


@unittest.skipUnless(SIZES, "no loaded database to test against")
class AgainstDatabase(unittest.TestCase):
    def test_aeroad_xl_example(self):
        c = stock_check(find("Aeroad CFR", "XL"), Settings())
        self.assertAlmostEqual(c.hx, 510.9, delta=0.05)
        self.assertAlmostEqual(c.hy, 673.1, delta=0.05)
        self.assertAlmostEqual(c.hy_effective_check, 672.1, delta=0.05)

    def test_cockpit_lengths_come_from_the_database(self):
        # Aeroad CFR: the CP0048 and the CP0049 (both 70 to 140 mm), not the CP0018
        parts = find("Aeroad CFR", "M").parts
        for model in ("CP0048 PACE T-Bar", "CP0049 PACE Pro T-Bar"):
            self.assertEqual(sorted(p.length_mm for p in parts if p.model == model), [70, 80, 90, 100, 110, 120, 130, 140])
        self.assertFalse([p for p in parts if p.model.startswith("CP0018")])
        ult = sorted(p.length_mm for p in find("Ultimate CFR 2023", "M").parts)
        self.assertEqual(ult, [70, 80, 90, 100, 110, 120, 130])      # CP0018 (page: 70 to 130), not the PACE T-Bars

    def test_ultimate_2026_is_its_own_bike_with_its_own_seatpost(self):
        old, new = find("Ultimate CFR 2023", "L"), find("Ultimate CFR 2026", "L")
        self.assertEqual(new.stock_part.model, "CP0048 PACE T-Bar")
        self.assertEqual(new.max_spacer_mm, 20)
        self.assertEqual((new.seatpost.model, new.seatpost.offset_mm,
                          new.seatpost.min_insertion_mm, new.seatpost.max_insertion_mm),
                         ("SP095", 15, 90, 190))
        self.assertEqual(old.seatpost.model, "SP0064")          # not linked to SP095

    def test_ultimate_2026_effective_stack_check_applies_and_agrees(self):
        # Mid sizes and up agree with effective stack minus 15.9 within a few mm;
        # the 2023 Ultimate's Stack+ is defined differently, so it has no check.
        for size in ("M", "L", "XL", "2XL"):
            c = stock_check(find("Ultimate CFR 2026", size), Settings())
            self.assertIsNotNone(c.difference)
            self.assertLess(abs(c.difference), 3)
        self.assertIsNone(stock_check(find("Ultimate CFR 2023", "M"), Settings()).difference)

    def test_estimated_flag_is_carried(self):
        self.assertTrue(find("Aeroad CFR", "M").stock_part.estimated)

    def test_a_fit_built_from_a_stock_bike_matches_that_size(self):
        # Made up: take the bicycle H of Aeroad L with a 100 mm cockpit and 10 mm
        # spacers as the "fitted" H. That size must match the handlebar check.
        size = find("Aeroad CFR", "L")
        p = next(x for x in size.parts if x.length_mm == 100)
        hx, hy = bicycle_h(size.stack_mm, size.reach_mm, size.head_tube_angle_deg,
                           100, p.angle_deg, p.height_mm, 10)
        r = evaluate(size, Fitted(hx, hy, 230, 740), Settings())
        self.assertTrue(r.handlebar.ok)
        self.assertAlmostEqual(r.handlebar.best.distance, 0, places=6)
        self.assertTrue(r.match)

    def test_made_up_saddle_heights_pick_sizes(self):
        # Sy 740: Aeroad L reaches it, M needs more seatpost than Canyon allows.
        fit = Fitted(500, 640, 230, 740)
        self.assertTrue(evaluate(find("Aeroad CFR", "L"), fit, Settings()).saddle.ok)
        self.assertFalse(evaluate(find("Aeroad CFR", "M"), fit, Settings()).saddle.ok)
        # Sy 650: the seat tube of size XL is too long.
        low = Fitted(500, 640, 230, 650)
        self.assertFalse(evaluate(find("Aeroad CFR", "XL"), low, Settings()).saddle.ok)

    def test_endurace_cf_stem_is_calculated_once_angle_and_height_are_saved(self):
        r = evaluate(find("Endurace CF 2026", "S"), Fitted(500, 640, 230, 700), Settings())
        self.assertIsNone(r.cannot_calculate)


    def test_a_seatpost_listed_as_fitting_the_frame_is_used(self):
        # Inside a transaction that is rolled back: add a made-up seatpost with a
        # big setback and mark it compatible with the Ultimate CFR, then ask for
        # a saddle position the stock post's rails can't reach.
        import math
        from bikefit.db import get_connection
        base = find("Ultimate", "M")
        sta = math.radians(base.seat_tube_angle_deg)
        sy = 700.0
        sx = sy / math.tan(sta) + 45 * math.sin(sta)       # a setback of 45 mm
        fit = Fitted(500, 640, sx, sy)
        self.assertFalse(evaluate(base, fit, Settings()).saddle.ok)
        conn = get_connection()
        try:
            with conn.cursor() as cur:
                cur.execute("""INSERT INTO seatposts (model, offset_mm, length_mm,
                               min_insertion_mm, max_insertion_mm)
                               VALUES ('SP-EXAMPLE', 45, 316, 60, 160) RETURNING id""")
                pid = cur.fetchone()[0]
                cur.execute("""INSERT INTO frame_component_fitments (frame_id, seatpost_id, status)
                               SELECT f.id, %s, 'compatible' FROM frames f
                               WHERE f.model = 'Ultimate CFR'""", (pid,))
            size = next(s for s in load_sizes(conn)
                        if "Ultimate" in s.frame and s.size == "M")
            self.assertIn("SP-EXAMPLE", [p.model for p in size.seatpost_candidates])
            r = evaluate(size, fit, Settings())
            self.assertTrue(r.saddle.ok)
            self.assertTrue(r.saddle.replaced)
        finally:
            conn.rollback()
            conn.close()

    def test_a_cockpit_is_only_offered_on_frames_it_ships_on_or_fits(self):
        # Rolled back: a made-up cockpit listed as fitting the Aeroad only. It must show up on the
        # Aeroad and not on the Ultimate, and 'incompatible' must take a part off again.
        from bikefit.db import get_connection
        conn = get_connection()
        try:
            with conn.cursor() as cur:
                cur.execute("""INSERT INTO cockpits (model, length_mm, angle_deg, height_mm)
                               VALUES ('CP-EXAMPLE', 95, -6, 30) RETURNING id""")
                cid = cur.fetchone()[0]
                cur.execute("""INSERT INTO frame_component_fitments (frame_id, cockpit_id, status)
                               SELECT f.id, %s, 'compatible' FROM frames f WHERE f.model = 'Aeroad CFR'""", (cid,))
            def models(frame, size):
                s = next(x for x in load_sizes(conn) if frame in x.frame and x.size == size)
                return {p.model for p in s.parts}
            self.assertIn("CP-EXAMPLE", models("Aeroad CFR", "M"))
            self.assertNotIn("CP-EXAMPLE", models("Ultimate CFR 2026", "M"))
            with conn.cursor() as cur:
                cur.execute("UPDATE frame_component_fitments SET status = 'incompatible' WHERE cockpit_id = %s", (cid,))
            self.assertNotIn("CP-EXAMPLE", models("Aeroad CFR", "M"))
        finally:
            conn.rollback()
            conn.close()


if __name__ == "__main__":
    unittest.main()


@unittest.skipUnless(SIZES, "no loaded database to test against")
class AnswerByLength(unittest.TestCase):
    def test_saving_an_answer_leaves_the_lengths_that_ship_alone(self):
        # Rolled back. Aeroad CFR: the CP0048 cockpit ships in some lengths only; 'does not fit'
        # applies to the rest, is shown by length, and the stock lengths stay allowed.
        from bikefit import compat as K
        from bikefit.db import get_connection
        conn = get_connection()
        try:
            frames = {f.label: f for f in K.load_frames(conn)}
            frame = next(f for lbl, f in frames.items() if "Aeroad CFR" in lbl)
            part = next(p for p in K.load_parts(conn) if p.model.startswith("CP0048"))
            before = K.load_answers(conn)[(frame.id, part.anchor)]
            self.assertTrue(before.stock_ids)
            K.set_answer(conn, part, frame.id, "incompatible", "made-up note")
            after = K.load_answers(conn)[(frame.id, part.anchor)]
            self.assertEqual(after.status, "stock")                     # stock still counts
            self.assertEqual(after.stock_ids, before.stock_ids)
            rest = len(part.ids) - len(before.stock_ids)
            if rest:
                self.assertIn("doesn't fit", after.label)
            sizes = [s for s in load_sizes(conn) if "Aeroad CFR" in s.frame]
            self.assertTrue(all(any(p.length_mm for p in s.parts) for s in sizes))
        finally:
            conn.rollback()
            conn.close()

    def test_a_part_with_one_answer_for_all_lengths_keeps_the_plain_label(self):
        from bikefit import compat as K
        self.assertEqual(K._text([("stock", {90.0, 100.0})], [90.0, 100.0]), "")
        self.assertEqual(K._text([("stock", {90.0, 100.0}), ("compatible", {110.0})], [90.0, 100.0, 110.0]),
                         "Stock 90\u2013100, fits 110")
        self.assertEqual(K._text([("stock", {90.0})], [90.0]), "")
