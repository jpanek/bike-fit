# File: tests/test_fit_calc.py
# Purpose: Tests of the fit calculation that need no database.
#   python -m unittest discover -s tests -t .

import math
import unittest

from bikefit.calc import (resolve_part, Fitted, Part, Seatpost, SizeData, bicycle_h, evaluate,
                      spacer_options, check_saddle, stock_check, adjustments_for)
from bikefit.settings import Settings

COCKPIT = lambda L: Part("CP0048 PACE T-Bar", L, -13.0, 43.0, "cockpit", True)


def aeroad(size="XL", **kw):
    d = dict(frame="Test Aeroad", model="Aeroad CFR", size=size, stack_mm=606,
             reach_mm=419, head_tube_angle_deg=73.5, seat_tube_angle_deg=73.5,
             seat_tube_length_mm=582, effective_stack_mm=688, max_spacer_mm=20,
             parts=[COCKPIT(L) for L in range(70, 150, 10)],
             stock_part=COCKPIT(110),
             seatpost=Seatpost("SP", 10, 310, 66, 166))
    d.update(kw)
    return SizeData(**d)


class Formula(unittest.TestCase):
    def test_aeroad_xl_stock_example(self):
        # Juraj's worked example: 110 mm cockpit, 20 mm spacers -> 510.9 / 673.1
        hx, hy = bicycle_h(606, 419, 73.5, 110, -13, 43, 20)
        self.assertAlmostEqual(hx, 510.9, delta=0.05)
        self.assertAlmostEqual(hy, 673.1, delta=0.05)

    def test_stem_length_moves_bar_along_rise_angle(self):
        a = bicycle_h(600, 400, 73, 100, -10, 40, 10)
        b = bicycle_h(600, 400, 73, 110, -10, 40, 10)
        rise = math.radians(90 - 73 - 10)
        self.assertAlmostEqual(b[0] - a[0], 10 * math.cos(rise), places=9)
        self.assertAlmostEqual(b[1] - a[1], 10 * math.sin(rise), places=9)

    def test_spacers_move_bar_along_steerer(self):
        a = bicycle_h(600, 400, 73, 100, -10, 40, 10)
        b = bicycle_h(600, 400, 73, 100, -10, 40, 15)
        self.assertAlmostEqual(math.hypot(b[0] - a[0], b[1] - a[1]), 5, places=9)
        self.assertLess(b[0], a[0])      # steerer leans back: spacers move the bar back
        self.assertGreater(b[1], a[1])

    def test_stock_check_matches_docs(self):
        c = stock_check(aeroad(), Settings())
        self.assertAlmostEqual(c.hy_effective_check, 672.1, delta=0.05)
        self.assertAlmostEqual(c.difference, 1.0, delta=0.05)

    def test_check_skipped_for_the_2023_ultimate_only(self):
        c = stock_check(aeroad(model="Ultimate CFR", frame="Canyon Ultimate CFR 2023"), Settings())
        self.assertIsNone(c.difference)
        c = stock_check(aeroad(model="Ultimate CFR", frame="Canyon Ultimate CFR 2026"), Settings())
        self.assertIsNotNone(c.difference)


class Spacers(unittest.TestCase):
    def test_count_down_from_maximum(self):
        self.assertEqual(spacer_options(20, 5), [20, 15, 10, 5, 0])
        self.assertEqual(spacer_options(18, 5), [18, 13, 8, 3])
        self.assertEqual(spacer_options(15, 5), [15, 10, 5, 0])

    def test_never_above_maximum(self):
        self.assertEqual(max(spacer_options(18, 5)), 18)


class Handlebar(unittest.TestCase):
    def test_tolerance_is_a_setting(self):
        # A bar 12 mm off in Hy: out at 10 mm, in at 15 mm.
        s = aeroad(parts=[COCKPIT(110)], max_spacer_mm=0)
        hx, hy = bicycle_h(606, 419, 73.5, 110, -13, 43, 0)
        fitted = Fitted(hx, hy + 12, 200, 600)
        self.assertFalse(evaluate(s, fitted, Settings(tolerance_mm=10)).handlebar.ok)
        self.assertTrue(evaluate(s, fitted, Settings(tolerance_mm=15)).handlebar.ok)

    def test_height_and_reach_have_their_own_tolerances(self):
        s = aeroad(parts=[COCKPIT(110)], max_spacer_mm=0)
        hx, hy = bicycle_h(606, 419, 73.5, 110, -13, 43, 0)
        fitted = Fitted(hx + 12, hy, 200, 600)             # reach 12 mm off, height right
        self.assertFalse(evaluate(s, fitted, Settings(tolerance_hy_mm=30)).handlebar.ok)
        self.assertTrue(evaluate(s, fitted, Settings(tolerance_hx_mm=15, tolerance_hy_mm=1)).handlebar.ok)

    def test_picks_only_spacers_counted_down_from_maximum(self):
        s = aeroad(max_spacer_mm=18, parts=[COCKPIT(110)])
        hx, hy = bicycle_h(606, 419, 73.5, 110, -13, 43, 8)
        r = evaluate(s, Fitted(hx, hy, 200, 600), Settings())
        self.assertEqual(r.handlebar.best.spacers_mm, 8)
        self.assertEqual(r.handlebar.spacers, [18, 13, 8, 3])

    def test_lengths_outside_range_are_ignored(self):
        s = aeroad(parts=[COCKPIT(60), COCKPIT(150)])
        r = evaluate(s, Fitted(500, 650, 200, 600), Settings())
        self.assertIsNotNone(r.cannot_calculate)

    def test_a_one_piece_cockpit_without_a_height_gets_the_same_default_as_a_stem(self):
        s = aeroad(parts=[Part("CP9999", 100, -10, None, "cockpit")])
        r = evaluate(s, Fitted(500, 650, 200, 600), Settings())
        self.assertIsNone(r.cannot_calculate)
        self.assertEqual(r.handlebar.best.part.height_mm, 30.0)      # 40 / 2 + 10
        self.assertTrue(r.handlebar.best.part.height_default)

    def test_a_separate_stem_without_a_height_uses_half_the_clamp_plus_the_cover(self):
        fit = Fitted(500, 650, 200, 600)
        s = aeroad(parts=[Part("ST9999", 100, -10, None, "stem")])
        known = aeroad(parts=[Part("ST9999", 100, -10, 30, "stem")])       # 40 / 2 + 10
        a, b = evaluate(s, fit, Settings()).handlebar.best, evaluate(known, fit, Settings()).handlebar.best
        self.assertEqual((a.hx, a.hy), (b.hx, b.hy))
        self.assertTrue(a.part.height_default and not b.part.height_default)
        other = evaluate(s, fit, Settings(default_stem_clamp_mm=60, default_headset_cover_mm=0)).handlebar.best
        self.assertEqual((other.hx, other.hy), (b.hx, b.hy))               # 60 / 2 + 0 is also 30

    def test_missing_angle_uses_the_default_rule(self):
        s = aeroad(parts=[Part("ST0035", 100, None, 40, "stem")])
        known = aeroad(parts=[Part("ST0035", 100, -6, 40, "stem")])
        fit = Fitted(500, 650, 200, 600)
        a, b = evaluate(s, fit, Settings()).handlebar.best, evaluate(known, fit, Settings()).handlebar.best
        self.assertEqual((a.hx, a.hy), (b.hx, b.hy))
        self.assertTrue(a.part.angle_default and not b.part.angle_default)
        other = evaluate(s, fit, Settings(default_stem_angle_deg=-10)).handlebar.best
        self.assertNotEqual(other.hy, a.hy)

    def test_bar_too_low_reason(self):
        r = evaluate(aeroad(), Fitted(500, 900, 200, 600), Settings())
        self.assertFalse(r.handlebar.ok)
        self.assertIn("bar too low", r.handlebar.reasons[0])

    def test_reach_too_short_reason(self):
        r = evaluate(aeroad(), Fitted(700, 660, 200, 600), Settings())
        self.assertTrue(any("reach too short" in x for x in r.handlebar.reasons))

    def test_default_spacer_rule_when_unknown(self):
        r = evaluate(aeroad(max_spacer_mm=None), Fitted(500, 650, 200, 600), Settings())
        self.assertEqual(r.handlebar.spacers[0], 30)
        from bikefit.calc import spacer_limits
        S = Settings()
        n = lambda mx, st: spacer_limits(aeroad(max_spacer_mm=mx, stock_spacer_mm=st), S)
        self.assertEqual(n(None, None), (30, 30))
        self.assertEqual(n(None, 20), (30, 20))
        self.assertEqual(n(None, 35), (35, 35))      # the shipped amount is never above the maximum
        self.assertEqual(n(40, None), (40, 30))
        self.assertEqual(n(20, None), (20, 20))      # nor the other way round
        self.assertEqual(n(20, 15), (20, 15))        # published values win


class Saddle(unittest.TestCase):
    # Seat tube angle 73.5, post 310 long, insertion 66-166.
    def test_aeroad_sizes_with_made_up_saddle_heights(self):
        # Made-up Sy of 740: size L is fine, size M needs more seatpost than allowed.
        fit = Fitted(500, 640, 230, 740)
        L = check_saddle(aeroad("L", seat_tube_length_mm=552), fit, Settings())
        M = check_saddle(aeroad("M", seat_tube_length_mm=522), fit, Settings())
        self.assertTrue(L.ok)
        self.assertFalse(M.ok)
        self.assertTrue(any("saddle too high" in r for r in M.reasons))
        # Made-up Sy of 650: the seat tube of size XL is too long.
        XL = check_saddle(aeroad("XL", seat_tube_length_mm=582), Fitted(500, 640, 230, 650), Settings())
        self.assertFalse(XL.ok)
        self.assertTrue(any("seat tube too long" in r for r in XL.reasons))

    def test_rails_limit_is_a_setting(self):
        s = aeroad()
        sx_b = 700 / math.tan(math.radians(73.5)) + 10 * math.sin(math.radians(73.5))
        fit = Fitted(500, 650, sx_b + 20, 700)
        self.assertFalse(check_saddle(s, fit, Settings(saddle_rail_range_mm=15)).ok)
        self.assertTrue(check_saddle(s, fit, Settings(saddle_rail_range_mm=25)).ok)

    def test_saddle_height_tolerance_is_a_setting_that_counts_both_ways(self):
        # Size M with a made-up Sy of 740 needs the post to go in too little (see above).
        fit = Fitted(500, 640, 230, 740)
        m = aeroad("M", seat_tube_length_mm=522)
        self.assertFalse(check_saddle(m, fit, Settings()).ok)
        self.assertTrue(check_saddle(m, fit, Settings(saddle_height_tol_mm=10)).ok)
        self.assertFalse(check_saddle(m, fit, Settings(saddle_height_tol_mm=1)).ok)
        # And the other way: the seat tube of XL is too long for Sy 650.
        xl = aeroad("XL", seat_tube_length_mm=582)
        low = Fitted(500, 640, 230, 650)
        too_long = lambda r: any("seat tube too long" in x for x in r.reasons)
        self.assertTrue(too_long(check_saddle(xl, low, Settings())))
        self.assertTrue(too_long(check_saddle(xl, low, Settings(saddle_height_tol_mm=15))))
        self.assertFalse(too_long(check_saddle(xl, low, Settings(saddle_height_tol_mm=50))))

    def test_missing_seatpost_data_is_said_not_failed(self):
        r = check_saddle(aeroad(seatpost=None), Fitted(500, 650, 200, 700), Settings())
        self.assertTrue(r.ok)
        self.assertFalse(r.checked)
        self.assertTrue(r.notes)


def sx_of(size, sy, offset):
    sta = math.radians(size.seat_tube_angle_deg)
    return sy / math.tan(sta) + offset * math.sin(sta)


class Adjustments(unittest.TestCase):
    SY = 700   # made up; fine for the Aeroad XL test size (seat tube 582)

    def test_no_change_when_the_fit_is_the_stock_bike(self):
        s = aeroad()
        hx, hy = bicycle_h(606, 419, 73.5, 110, -13, 43, 20)   # stock: 110 mm, 20 mm spacers
        r = evaluate(s, Fitted(hx, hy, sx_of(s, self.SY, 10), self.SY), Settings())
        self.assertTrue(r.match)
        self.assertEqual([a.kind for a in r.adjustments], ["none", "saddle_height"])
        self.assertEqual(r.adjustments[0].text, "no change from the bike as it ships")

    def test_spacers_cockpit_and_saddle_changes(self):
        s = aeroad()
        hx, hy = bicycle_h(606, 419, 73.5, 130, -13, 43, 10)
        r = evaluate(s, Fitted(hx, hy, sx_of(s, self.SY, 10) + 12, self.SY), Settings())
        self.assertTrue(r.match)
        by = {a.kind: a for a in r.adjustments}
        self.assertEqual((by["spacers"].action, by["spacers"].amount_mm), ("remove", 10))
        self.assertEqual(by["spacers"].text, "remove 10 mm of spacers (from 20 to 10 mm)")
        self.assertEqual((by["cockpit_length"].from_value, by["cockpit_length"].to_value), (110, 130))
        self.assertEqual(by["cockpit_length"].text, "change the cockpit from 110 to 130 mm")
        self.assertEqual(by["saddle_position"].action, "move_back")
        self.assertAlmostEqual(by["saddle_position"].amount_mm, 12, places=6)
        self.assertEqual(by["saddle_position"].text, "move the saddle 12 mm back on its rails (from the middle)")
        self.assertNotIn("seatpost", by)

    def test_stem_is_called_a_stem(self):
        stem = lambda L: Part("ST0035", L, -10.0, 49.0, "stem", True)
        s = aeroad(parts=[stem(L) for L in range(70, 130, 10)], stock_part=stem(100), max_spacer_mm=18)
        hx, hy = bicycle_h(606, 419, 73.5, 120, -10, 49, 8)
        r = evaluate(s, Fitted(hx, hy, sx_of(s, self.SY, 10), self.SY), Settings())
        texts = [a.text for a in r.adjustments]
        self.assertIn("change the stem from 100 to 120 mm", texts)
        self.assertIn("remove 10 mm of spacers (from 18 to 8 mm)", texts)

    def test_rails_cannot_cover_it_and_no_seatpost_in_database(self):
        s = aeroad()
        hx, hy = bicycle_h(606, 419, 73.5, 110, -13, 43, 20)
        r = evaluate(s, Fitted(hx, hy, sx_of(s, self.SY, 10) + 30, self.SY), Settings())
        self.assertFalse(r.match)
        self.assertFalse(r.saddle.ok)
        self.assertAlmostEqual(r.saddle.offset_needed_mm, 10 + 30 / math.sin(math.radians(73.5)), places=6)
        self.assertTrue(any("database has no seatpost" in x for x in r.saddle.reasons))
        self.assertEqual(r.adjustments, [])

    def test_a_seatpost_with_the_needed_offset_makes_it_match(self):
        post = Seatpost("SP-Example", 40, 310, 66, 166, 99)
        s = aeroad(seatpost_candidates=[post])
        hx, hy = bicycle_h(606, 419, 73.5, 110, -13, 43, 20)
        r = evaluate(s, Fitted(hx, hy, sx_of(s, self.SY, 40) + 3, self.SY), Settings())
        self.assertTrue(r.match)
        self.assertTrue(r.saddle.replaced)
        kinds = [a.kind for a in r.adjustments]
        self.assertIn("seatpost", kinds)
        self.assertIn("saddle_position", kinds)

    def test_a_seatpost_with_the_wrong_offset_does_not_help(self):
        post = Seatpost("SP-Example", 0, 310, 66, 166, 99)
        s = aeroad(seatpost_candidates=[post])
        hx, hy = bicycle_h(606, 419, 73.5, 110, -13, 43, 20)
        r = evaluate(s, Fitted(hx, hy, sx_of(s, self.SY, 10) + 40, self.SY), Settings())
        self.assertFalse(r.match)

    def test_limits_are_not_loosened_for_a_match(self):
        s = aeroad()
        hx, hy = bicycle_h(606, 419, 73.5, 110, -13, 43, 20)
        fit = Fitted(hx, hy, sx_of(s, self.SY, 10) + 16, self.SY)
        self.assertFalse(evaluate(s, fit, Settings()).match)
        self.assertTrue(evaluate(s, fit, Settings(saddle_rail_range_mm=20)).match)


if __name__ == "__main__":
    unittest.main()


class NotCalculated(unittest.TestCase):
    def test_a_flagged_size_is_kept_out_with_its_reason(self):
        f = Fitted(hx=500, hy=650, sx=100, sy=700) if False else None
        import inspect
        sig = inspect.signature(Fitted)
        kw = {k: 1.0 for k in sig.parameters}
        fitted = Fitted(**kw)
        r = evaluate(aeroad(not_calculated="front suspension; front end height unknown"), fitted, Settings())
        self.assertFalse(r.match)
        self.assertEqual(r.cannot_calculate, "front suspension; front end height unknown")


class SeatpostLengthDefault(unittest.TestCase):
    def test_a_missing_length_gets_the_default_and_a_published_one_stays(self):
        from bikefit.calc import resolve_post
        s = Settings()
        none = resolve_post(Seatpost("X", 0, None, 80, 180), s)
        self.assertEqual((none.length_mm, none.length_default), (350.0, True))
        kept = resolve_post(Seatpost("X", 0, 316, 80, 180), s)
        self.assertEqual((kept.length_mm, kept.length_default), (316, False))
        mast = resolve_post(Seatpost("M", 0, None, None, None, kind="mast"), s)
        self.assertIsNone(mast.length_mm)


class ClashLine(unittest.TestCase):
    def test_reach_and_height_each_reachable_but_not_together_says_how_far_off(self):
        from routes.presenters import miss_tile
        from bikefit.calc import all_setups
        s, st = aeroad(), Settings()
        su = all_setups(s, Fitted(500, 650, 230, 700), st)
        # a made-up fit: the reach of one setup with the height of another that is far from it
        a = min(su, key=lambda x: x.hx)
        b = max(su, key=lambda x: x.hy)
        fit = Fitted(a.hx - 8, b.hy + 8, 230, 700)
        r = evaluate(s, fit, st)
        if r.match or r.handlebar.ok:
            self.skipTest("this made-up fit is not a clash")
        row = miss_tile(r, fit, st)["rows"]
        text = " ".join(x["value"] for x in row)
        self.assertNotIn("clash", text)
        self.assertIn("mm", text)


class PublishedClampHeight(unittest.TestCase):
    """A published clamp (stack) height replaces the default clamp height; the headset cover stays."""

    def test_published_clamp_gives_height_without_the_default_flag(self):
        p = resolve_part(Part("x", 100, -6, None, "stem", clamp_mm=44), Settings())
        self.assertEqual(p.height_mm, 44 / 2 + Settings().default_headset_cover_mm)
        self.assertFalse(p.height_default)

    def test_forty_gives_the_same_as_the_default(self):
        a = resolve_part(Part("x", 100, -6, None, "stem", clamp_mm=40), Settings())
        b = resolve_part(Part("x", 100, -6, None, "stem"), Settings())
        self.assertEqual(a.height_mm, b.height_mm)
        self.assertTrue(b.height_default)

    def test_own_height_always_wins(self):
        p = resolve_part(Part("x", 100, -6, 25, "stem", clamp_mm=44), Settings())
        self.assertEqual(p.height_mm, 25)
