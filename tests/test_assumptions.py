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
        for text in ("Trek RCS Pro Blendr stem", "Canyon CP0048 PACE T-Bar", "Spacers on the bike as it ships",
                     "Published numbers we doubt", "Endurace CF SLX 2026, size 2XL", "How to measure"):
            self.assertIn(text, page)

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


if __name__ == "__main__":
    unittest.main()
