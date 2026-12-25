# File: tests/test_assumptions.py
# Purpose: The Assumptions page: saving, going back, limits, the live preview, seeds that must not
#          overwrite a changed value, and protection against requests from other sites.
#          Needs a test database (DB_NAME ending in _test); puts every value back afterwards.

import os
import re
import unittest

HAVE_DB = os.getenv("DB_NAME", "").endswith("_test")
KEY = "stems|Trek|RCS Pro Blendr|height_mm"
SPACER_KEY = "frame_sizes|Trek|Madone SL Gen 8 2025|stock_spacer_mm"


@unittest.skipUnless(HAVE_DB, "set DB_NAME to a test database (ending in _test)")
class AssumptionsPage(unittest.TestCase):
    def setUp(self):
        from bikefit.db import get_connection
        from routes import create_app
        self.get_connection = get_connection
        self.client = create_app().test_client()
        self.undo_all()

    def tearDown(self):
        self.undo_all()
        with self.get_connection() as conn, conn.cursor() as cur:
            cur.execute("DELETE FROM fits WHERE rider_id IN (SELECT id FROM riders WHERE name LIKE 'Webtest %')")
            cur.execute("DELETE FROM riders WHERE name LIKE 'Webtest %'")

    def undo_all(self):
        from bikefit import assumptions as A
        with self.get_connection() as conn:
            for it in A.load_items(conn):
                if it.status != "estimate":
                    A.undo(conn, it.key)

    def token(self):
        page = self.client.get("/assumptions").get_data(as_text=True)
        return re.search(r'name="csrf" value="([0-9a-f]+)"', page).group(1)

    def post(self, path, **data):
        data.setdefault("csrf", self.token())
        return self.client.post(path, data=data)

    def height(self, table="stems", model="RCS Pro Blendr"):
        with self.get_connection() as conn, conn.cursor() as cur:
            cur.execute(f"SELECT DISTINCT height_mm FROM {table} WHERE model = %s", (model,))
            return [r[0] for r in cur.fetchall()]

    def test_the_page_lists_the_marked_numbers_in_groups(self):
        page = self.client.get("/assumptions").get_data(as_text=True)
        for text in ("Default rules for missing data", 'class="fold-name">Canyon<', 'class="fold-name">Trek<', "RCS Pro Blendr stem",
                     "CP0048 PACE T-Bar", "Endurace CF SLX 2026, size 2XL", "How to measure"):
            self.assertIn(text, page)

    def test_values_to_type_in_are_on_their_own_page_and_both_are_folded(self):
        a = self.client.get("/assumptions").get_data(as_text=True)
        i = self.client.get("/inputs").get_data(as_text=True)
        self.assertIn("Manual inputs", a)                  # the switch between the two
        self.assertIn('<details class="tile fold"', a)     # groups start folded (no "open" attribute)
        self.assertNotIn('<details class="tile fold" data-fold open', a)
        self.assertNotIn("Default rules for missing data", i)

    def test_save_changes_the_value_for_every_row_and_records_it(self):
        r = self.post("/assumptions/save", key=KEY, value="31", status="measured", note="size L")
        self.assertEqual(r.status_code, 302)
        self.assertEqual(self.height(), [31.0])
        page = self.client.get("/assumptions").get_data(as_text=True)
        self.assertIn("Measured", page)
        self.assertIn("size L", page)
        self.assertIn("Go back to 20 mm", page)

    def test_a_changed_value_changes_the_calculation_fewer_spacers_for_a_taller_stem(self):
        from bikefit.calc import Fitted, evaluate_all
        from bikefit.data import load_sizes
        from bikefit.settings import DEFAULTS
        fit = Fitted(500, 650, 230, 720)

        def hy():  # spacers of the best setup
            with self.get_connection() as conn:
                s = next(s for s in load_sizes(conn) if "Madone" in s.frame and s.size == "L")
                return evaluate_all([s], fit, DEFAULTS)[0].handlebar.best.spacers_mm
        before = hy()
        self.post("/assumptions/save", key=KEY, value="30", status="estimate", note="")
        self.assertLess(hy(), before)

    def test_undo_restores_the_original_and_the_estimate_mark(self):
        self.post("/assumptions/save", key=KEY, value="31", status="measured", note="")
        self.assertEqual(self.post("/assumptions/undo", key=KEY).status_code, 302)
        self.assertEqual(self.height(), [20.0])
        from bikefit import assumptions as A
        with self.get_connection() as conn:
            it = A.find(conn, KEY)
        self.assertEqual(it.status, "estimate")

    def test_measured_clears_the_estimate_flag_on_the_part(self):
        from bikefit.data import load_sizes

        def flags():
            with self.get_connection() as conn:
                return {p.estimated for s in load_sizes(conn) if "Madone" in s.frame for p in s.parts}
        self.assertEqual(flags(), {True})
        self.post("/assumptions/save", key=KEY, value="25", status="measured", note="")
        self.assertEqual(flags(), {False})

    def test_bad_input_gets_a_plain_message_and_changes_nothing(self):
        for value, text in (("abc", "not a number"), ("500", "between"), ("-1", "between"), ("", "Enter a number")):
            r = self.post("/assumptions/save", key=KEY, value=value, status="estimate", note="")
            self.assertEqual(r.status_code, 400)
            self.assertIn(text, r.get_data(as_text=True))
        self.assertEqual(self.height(), [20.0])
        r = self.post("/assumptions/save", key=SPACER_KEY, value="45", status="estimate", note="")   # above Trek's maximum of 40
        self.assertEqual(r.status_code, 400)
        r = self.post("/assumptions/save", key="stems|Nobody|Nothing|height_mm", value="5", status="estimate", note="")
        self.assertEqual(r.status_code, 400)
        r = self.post("/assumptions/save", key=KEY, value="25", status="whatever", note="")
        self.assertEqual(r.status_code, 400)

    def test_requests_without_the_token_or_from_another_site_are_refused(self):
        self.assertEqual(self.client.post("/assumptions/save", data=dict(key=KEY, value="30", status="estimate")).status_code, 403)
        self.assertEqual(self.post("/assumptions/save", csrf="wrong", key=KEY, value="30", status="estimate").status_code, 403)
        tok = self.token()
        r = self.client.post("/assumptions/save", data=dict(csrf=tok, key=KEY, value="30", status="estimate"),
                             headers={"Origin": "http://evil.example"})
        self.assertEqual(r.status_code, 403)
        self.assertEqual(self.client.get("/assumptions/save").status_code, 405)      # POST only
        self.assertEqual(self.height(), [20.0])

    def test_preview_says_what_changes_and_saves_nothing(self):
        import json
        rider = "Webtest Rider"
        # A fit the Madone L matches with 15 mm of spacers (made up): it stops matching with a much taller stem.
        self.client.post("/fits", data=dict(rider=rider, fit_date="2030-01-02", hx="500", hy="650", sx="230", sy="720"))
        r = self.post("/assumptions/preview", key=KEY, value="20")
        self.assertEqual(json.loads(r.data)["error"], None)
        r = self.post("/assumptions/preview", key=KEY, value="120")
        d = json.loads(r.data)
        self.assertIsNone(d["error"])
        self.assertTrue(all(isinstance(x, str) for x in d["lines"]))
        self.assertEqual(self.height(), [20.0])                                       # nothing saved
        self.assertIn("between", json.loads(self.post("/assumptions/preview", key=KEY, value="999").data)["error"])

    def test_seeds_do_not_overwrite_a_changed_value(self):
        self.post("/assumptions/save", key=KEY, value="27", status="measured", note="")
        self.post("/assumptions/save", key="stems|Canyon|ST0035|height_mm", value="52", status="estimate", note="")
        for f in ("seed_trek_madone_sl_gen8_2025.sql", "seed_estimated_cockpit_geometry.sql", "seed_assumption_marks.sql"):
            self.run_seed(f)
        self.assertEqual(self.height(), [27.0])
        self.assertEqual(self.height(model="ST0035"), [52.0])
        self.assertEqual(self.height("cockpits", "CP0048 PACE T-Bar"), [43.0])         # untouched ones still get their seed value

    def run_seed(self, name):
        from pathlib import Path
        sql = (Path(__file__).resolve().parents[1] / "seed" / name).read_text()
        with self.get_connection() as conn:
            conn.execute(sql)

    def test_the_canyon_stack_we_doubt_survives_a_bike_seed_rerun(self):
        key = "frame_sizes|Canyon|Endurace CF SLX 2026 2XL|stack_mm"
        self.post("/assumptions/save", key=key, value="652", status="estimate", note="BikeInsights")
        self.run_seed("seed_canyon_endurace_cf_slx_2026.sql")
        with self.get_connection() as conn, conn.cursor() as cur:
            cur.execute("""SELECT fs.stack_mm, fs.manufacturer_specs->'doubted_fields' IS NOT NULL
                           FROM frame_sizes fs JOIN frames f ON f.id = fs.frame_id
                           WHERE f.model = 'Endurace CF SLX' AND fs.size = '2XL'""")
            self.assertEqual(cur.fetchone(), (652.0, True))
        self.post("/assumptions/undo", key=key)
        with self.get_connection() as conn, conn.cursor() as cur:
            cur.execute("""SELECT fs.stack_mm FROM frame_sizes fs JOIN frames f ON f.id = fs.frame_id
                           WHERE f.model = 'Endurace CF SLX' AND fs.size = '2XL'""")
            self.assertEqual(cur.fetchone()[0], 622.0)


@unittest.skipUnless(HAVE_DB, "set DB_NAME to a test database (ending in _test)")
class DefaultRules(unittest.TestCase):
    def setUp(self):
        from bikefit.db import get_connection
        from routes import create_app
        from tests import second_brand
        self.get_connection = get_connection
        self.second_brand = second_brand
        self.client = create_app().test_client()
        with get_connection() as conn:
            second_brand.add(conn)
            second_brand.use_defaults(conn)

    def tearDown(self):
        from bikefit import assumptions as A
        with self.get_connection() as conn:
            for it in A.load_items(conn):
                if it.status not in ("estimate", "needs"):
                    A.undo(conn, it.key)
            self.second_brand.remove(conn)

    def items(self):
        from bikefit import assumptions as A
        with self.get_connection() as conn:
            return {i.key: i for i in A.load_items(conn)}

    def test_the_defaults_are_listed_first_with_the_bikes_using_them(self):
        its = self.items()
        d = [i for i in its.values() if i.group == "defaults"]
        self.assertEqual([(i.field, i.current) for i in d], [
            ("default_spacer_mm", 30.0), ("default_stem_angle_deg", -6.0),
            ("default_stem_clamp_mm", 40.0), ("default_headset_cover_mm", 10.0),
            ("default_seatpost_setback_round_mm", 15.0), ("default_seatpost_setback_aero_mm", 0.0),
            ("default_seatpost_min_insertion_mm", 80.0)])
        self.assertTrue(any("Webtest Speed" in a for a in d[0].affects))        # spacer information missing
        self.assertTrue(d[2].affects)     # a list, either the bikes using it or "no bike uses it"
        self.assertEqual(list(its.values())[0].group, "defaults")

    def test_a_cockpit_without_a_height_needs_measuring_and_gets_no_default(self):
        from bikefit.calc import Fitted, evaluate_all
        from bikefit.data import load_sizes
        from bikefit.settings import DEFAULTS
        its = self.items()
        needs = [i for i in its.values() if i.group == "needs" and i.table == "cockpits" and i.part.startswith("Webtest")]
        self.assertEqual([i.part for i in needs], ["Webtest Brand Webtest Cockpit cockpit"])
        self.assertEqual(needs[0].status, "needs")

        def result():
            with self.get_connection() as conn:
                s = next(s for s in load_sizes(conn) if "Webtest" in s.frame and s.size == "L")
                return evaluate_all([s], Fitted(500, 650, 230, 720), DEFAULTS)[0], s
        r, s = result()
        self.assertIn("no height saved", r.cannot_calculate)
        self.assertEqual(s.defaults_used, ("spacers", "angle"))      # the angle default may fill in, but the missing height still stops it
        key = needs[0].key
        page = self.client.get("/assumptions")
        with self.client.session_transaction() as sess:
            sess["csrf"] = "tok"
        rr = self.client.post("/assumptions/save", data=dict(csrf="tok", key=key, value="43", status="measured", note="measured"))
        self.assertEqual(rr.status_code, 302)
        r, s = result()
        self.assertIsNone(r.cannot_calculate)
        self.assertIn("angle", s.defaults_used)             # now only the angle is still a default
        self.assertEqual(self.items()[key].status, "measured")
        self.client.post("/assumptions/undo", data=dict(csrf="tok", key=key))
        self.assertEqual(self.items()[key].status, "needs")

    def test_changing_a_default_only_affects_the_bikes_using_it(self):
        from bikefit import assumptions as A
        its = self.items()
        key = [k for k, i in its.items() if i.field == "default_spacer_mm"][0]
        with self.client.session_transaction() as sess:
            sess["csrf"] = "tok"
        self.assertEqual(self.client.post("/assumptions/save", data=dict(csrf="tok", key=key, value="45", status="estimate", note="")).status_code, 302)
        from bikefit.data import load_sizes
        with self.get_connection() as conn:
            sizes = load_sizes(conn)
        webtest = [s for s in sizes if "Webtest" in s.frame]
        canyon = [s for s in sizes if s.frame.startswith("Canyon")]
        self.assertEqual({(s.max_spacer_mm, s.stock_spacer_mm) for s in webtest}, {(45.0, 45.0)})
        self.assertNotIn(45.0, {s.max_spacer_mm for s in canyon})
        self.client.post("/assumptions/undo", data=dict(csrf="tok", key=key))
        with self.get_connection() as conn:
            self.assertEqual(A.find(conn, key).current, 30.0)

    def test_the_defaults_can_not_be_set_to_nonsense(self):
        its = self.items()
        key = [k for k, i in its.items() if i.field == "default_stem_clamp_mm"][0]
        with self.client.session_transaction() as sess:
            sess["csrf"] = "tok"
        r = self.client.post("/assumptions/save", data=dict(csrf="tok", key=key, value="500", status="estimate", note=""))
        self.assertEqual(r.status_code, 400)
        self.assertIn("between", r.get_data(as_text=True))


@unittest.skipUnless(HAVE_DB, "set DB_NAME to a test database (ending in _test)")
class VanRyselDefaults(unittest.TestCase):
    """The Van Rysel EDR CF: geometry and stems are published; the seatpost's setback and minimum
    insertion are not, and the defaults for a normal round post fill them in."""

    def setUp(self):
        from pathlib import Path
        from bikefit.db import get_connection
        from routes import create_app
        self.get_connection = get_connection
        self.client = create_app().test_client()
        with get_connection() as conn:
            conn.execute(Path("seed/seed_van_rysel_edr_cf_2026.sql").read_text())
            conn.commit()

    def tearDown(self):
        from bikefit import assumptions as A
        with self.get_connection() as conn:
            conn.execute("DELETE FROM seatposts WHERE model = 'Webtest Post'")
            conn.commit()
            for it in A.load_items(conn):
                if it.table == "seatposts" and it.status not in ("estimate", "needs"):
                    A.undo(conn, it.key)

    def sizes(self):
        from bikefit.data import load_sizes
        with self.get_connection() as conn:
            return [s for s in load_sizes(conn) if s.brand == "Van Rysel" and s.model == "EDR CF"]

    def test_the_defaults_fill_in_everything_that_is_not_published(self):
        from bikefit.calc import Fitted, evaluate_all
        from bikefit.settings import DEFAULTS
        sizes = self.sizes()
        self.assertEqual([s.size for s in sizes], ["XS", "S", "M", "L", "XL"])
        for s in sizes:
            self.assertEqual(s.defaults_used, ("spacers", "angle", "height", "setback_round", "insertion"))
            self.assertEqual((s.max_spacer_mm, s.stock_spacer_mm), (30.0, 30.0))
            self.assertEqual((s.stock_part.angle_deg, s.stock_part.height_mm), (-6.0, 30.0))
            self.assertEqual((s.seatpost.offset_mm, s.seatpost.min_insertion_mm, s.seatpost.max_insertion_mm), (15.0, 80.0, 180.0))
        self.assertEqual([s.stock_part.length_mm for s in sizes], [70, 80, 90, 100, 110])
        r = evaluate_all(sizes, Fitted(400, 640, 230, 720), DEFAULTS)
        self.assertFalse(any(x.saddle.needs_measuring for x in r))

    def test_a_post_of_its_own_shape_gets_no_insertion_default_and_needs_measuring(self):
        from bikefit import assumptions as A
        with self.get_connection() as conn, conn.cursor() as cur:
            cur.execute("""INSERT INTO seatposts (brand_id, model, length_mm, manufacturer_specs)
                           SELECT id, 'Webtest Post', 300, '{"needs_measuring": ["offset_mm", "min_insertion_mm"]}'::jsonb
                           FROM brands WHERE name = 'Van Rysel'""")
            conn.commit()
            needs = {i.field: i for i in A.load_items(conn) if i.group == "needs" and i.table == "seatposts"}
        self.assertEqual(set(needs), {"offset_mm", "min_insertion_mm"})
        self.assertTrue(all(i.status == "needs" for i in needs.values()))
        with self.client.session_transaction() as sess:
            sess["csrf"] = "tok"
        for fld, v in (("offset_mm", "15"), ("min_insertion_mm", "80")):
            r = self.client.post("/assumptions/save", data=dict(csrf="tok", key=needs[fld].key, value=v, status="measured", note="measured"))
            self.assertEqual(r.status_code, 302)
        with self.get_connection() as conn, conn.cursor() as cur:
            cur.execute("SELECT offset_mm, min_insertion_mm, max_insertion_mm FROM seatposts WHERE model = 'Webtest Post'")
            self.assertEqual(cur.fetchone(), (15.0, 80.0, 180.0))
        for fld in needs:
            self.client.post("/assumptions/undo", data=dict(csrf="tok", key=needs[fld].key))
        with self.get_connection() as conn, conn.cursor() as cur:
            cur.execute("SELECT offset_mm, min_insertion_mm, max_insertion_mm FROM seatposts WHERE model = 'Webtest Post'")
            self.assertEqual(cur.fetchone(), (None, None, None))


@unittest.skipUnless(HAVE_DB, "set DB_NAME to a test database (ending in _test)")
class VanRyselRcrF(unittest.TestCase):
    """The RCR-F Pro: one-piece cockpit with no published height and an aero post with no published
    minimum insertion. Both have no default, so the bike stays out of the matches."""

    def setUp(self):
        from pathlib import Path
        from bikefit.db import get_connection
        self.get_connection = get_connection
        with get_connection() as conn:
            conn.execute(Path("seed/seed_van_rysel_rcr_f_pro_2025.sql").read_text())
            conn.commit()

    def test_stays_out_of_the_matches_and_is_listed_under_needs_measuring(self):
        from bikefit import assumptions as A
        from bikefit.calc import Fitted, evaluate_all
        from bikefit.data import load_sizes
        from bikefit.settings import DEFAULTS
        with self.get_connection() as conn:
            sizes = [s for s in load_sizes(conn) if s.model == "RCR-F Pro"]
            needs = [(i.part, i.field) for i in A.load_items(conn) if i.group == "needs" and i.part.startswith("Van Rysel")
                     and "RCR-F" in i.part]
        self.assertEqual([s.size for s in sizes], ["XXS", "XS", "S", "M", "L", "XL"])
        self.assertEqual(sorted(needs), [("Van Rysel Deda x VR RCR-F cockpit", "height_mm"),
                                         ("Van Rysel RCR-F carbon aero seatpost", "min_insertion_mm")])
        for s in sizes:
            self.assertEqual(s.defaults_used, ("spacers", "angle"))          # no stem height default for a one-piece cockpit
            self.assertEqual((s.stock_part.angle_deg, s.stock_part.height_mm), (-6.0, None))
            self.assertEqual((s.seatpost.offset_mm, s.seatpost.shape), (15.0, "aero"))
        r = evaluate_all(sizes, Fitted(450, 640, 230, 720), DEFAULTS)
        self.assertFalse(any(x.match for x in r))
        self.assertTrue(all("no height saved" in x.cannot_calculate for x in r))


if __name__ == "__main__":
    unittest.main()
