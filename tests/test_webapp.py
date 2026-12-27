# File: tests/test_webapp.py
# Purpose: Tests of the web pages. They write fits, so they only run against a
#          database named in DB_NAME that ends in "_test" (never bike_fit), and
#          delete what they add. Rider names and numbers are made up.
#   DB_NAME=bike_fit_test python -m unittest tests.test_webapp

import os
import unittest

HAVE_DB = os.getenv("DB_NAME", "").endswith("_test")


@unittest.skipUnless(HAVE_DB, "set DB_NAME to a test database (ending in _test)")
class WebApp(unittest.TestCase):
    def setUp(self):
        from bikefit.db import get_connection
        from routes import create_app
        self.get_connection = get_connection
        self.client = create_app().test_client()
        with get_connection() as conn:
            from bikefit.store import ensure_tables
            ensure_tables(conn)

    def tearDown(self):
        with self.get_connection() as conn, conn.cursor() as cur:
            cur.execute("DELETE FROM fits WHERE rider_id IN (SELECT id FROM riders WHERE name LIKE 'Webtest %')")
            cur.execute("DELETE FROM riders WHERE name LIKE 'Webtest %'")

    def post(self, **over):
        data = dict(rider="Webtest Rider", fit_date="2030-01-02",
                    hx="500", hy="640", sx="230", sy="720")
        data.update(over)
        return self.client.post("/fits", data=data)

    def test_home_and_new_fit_pages_load(self):
        for url in ("/", "/fits/new", "/geometry"):
            r = self.client.get(url)
            self.assertEqual(r.status_code, 200)
            self.assertIn(b"GURUFIT", r.data)

    def test_save_then_show_matching_frames_without_noise(self):
        r = self.post()
        self.assertEqual(r.status_code, 302)
        page = self.client.get(r.location).get_data(as_text=True)
        self.assertIn("Webtest Rider", page)
        self.assertIn("Aeroad CFR 2026", page)               # a frame that matches
        self.assertIn("20 → 10 mm", page)                    # a change, as a spec row
        self.assertIn("Stock", page)                         # unchanged parts say so
        for noise in ("estimate", "Tolerance", "not ranked", "do not match"):
            self.assertNotIn(noise, page)

    def test_results_are_a_dashboard_and_assets_are_versioned(self):
        import json
        import re
        r = self.post()
        page = self.client.get(r.location).get_data(as_text=True)
        for needle in ('id="plot-main"', 'id="plot-s"', 'id="plot-h"', 'name="mode" value="stock"'):
            self.assertIn(needle, page)
        data = json.loads(re.search(r'id="plot-data">(.*?)</script>', page, re.S).group(1))
        ticks = re.findall(r'<input class="tick"[^>]*>', page)
        self.assertEqual(len(ticks), len(data["setups"]))            # one tile for each plotted setup
        self.assertEqual([t for t in ticks if " checked" in t].__len__(), 1)    # the closest starts ticked
        self.assertIn(f'id="tick{data["closest"]}" value="{data["closest"]}" checked', page)
        self.assertRegex(page, r"/static/css/app\.css\?v=\d+")
        self.assertRegex(page, r"/static/js/dashboard\.js\?v=\d+")
        self.assertIn('<svg class="schematic"', self.client.get("/fits/new").get_data(as_text=True))

    def test_tiles_and_plot_carry_brand_and_model_family_for_the_filter(self):
        import json, re
        from tests import second_brand
        with self.get_connection() as conn:
            second_brand.add(conn)
        try:
            page = self.client.get(self.post().location).get_data(as_text=True)
            tiles = re.findall(r'data-brand="([^"]*)" data-family="([^"]*)"', page.split('id="misses"')[0])   # the matches only
            self.assertIn(("Canyon", "Aeroad"), tiles)
            self.assertIn(("Canyon", "Endurace"), tiles)
            self.assertIn(("Webtest Brand", "Speed"), tiles)
            plot = json.loads(re.search(r'id="plot-data">(.*?)</script>', page, re.S).group(1))
            self.assertEqual([(s["brand"], s["family"]) for s in plot["setups"] if s["match"]], tiles)
            nomatch = re.findall(r'class="tile bike c\d+ miss miss"[^>]*data-brand="([^"]*)" data-family="([^"]*)"', page)
            self.assertEqual([(s["brand"], s["family"]) for s in plot["setups"] if not s["match"]], nomatch)    # same order, same numbers
            self.assertIn('id="bike-filter"', page)
            self.assertIn('id="filter-empty"', page)
        finally:
            with self.get_connection() as conn:
                second_brand.remove(conn)

    def test_tiles_carry_the_bike_type_from_the_database_on_both_pages(self):
        import re
        with self.get_connection() as conn, conn.cursor() as cur:
            cur.execute("SELECT DISTINCT type FROM frames WHERE category = 'road'")
            types = {r[0] for r in cur.fetchall()}
        geo = self.client.get("/geometry").get_data(as_text=True)
        self.assertEqual(set(re.findall(r'class="tile geo-tile"[^>]*data-type="([^"]*)"', geo)), types)
        fit = self.client.get(self.post().location).get_data(as_text=True)
        self.assertTrue(set(re.findall(r'class="tile bike c\d+"[^>]*data-type="([^"]*)"', fit)) <= types)

    def test_a_fit_nothing_matches_says_so_in_one_line(self):
        r = self.post(hx="900", hy="1200", sx="50", sy="1500")
        page = self.client.get(r.location).get_data(as_text=True)
        self.assertIn("No frame in the database matches this fit.", page)

    def test_bad_input_is_refused_and_saves_nothing(self):
        r = self.post(hx="abc", fit_date="nope")
        self.assertEqual(r.status_code, 400)
        self.assertIn(b"must be a number", r.data)
        with self.get_connection() as conn, conn.cursor() as cur:
            cur.execute("SELECT count(*) FROM riders WHERE name LIKE 'Webtest %'")
            self.assertEqual(cur.fetchone()[0], 0)

    def test_bikes_that_do_not_match_are_listed_folded_with_their_reasons(self):
        import re
        r = self.post(hx="480", hy="650", sx="-60", sy="700")          # out of reach for most bikes
        page = self.client.get(r.headers["Location"]).get_data(as_text=True)
        self.assertIn('<details class="misses" id="misses">', page)   # no "open": closed until opened
        self.assertIn("Bikes that don't match", page)
        self.assertRegex(page, r'<article class="tile bike c\d+ miss miss"[^>]*data-id="\d+"[^>]*data-brand="[^"]+" data-family="[^"]+"')
        self.assertRegex(page, r'<input class="tick" type="checkbox" id="tick\d+" value="\d+">')   # tick one to plot it
        self.assertRegex(page, r">\d+ mm (low|high|short|long)<")
        self.assertNotIn("most spacers (", page)                       # the long wording is only the hover text
        self.assertIn('class="seg"', page.split('id="misses"')[1])    # the same bars as the matches
        for m in re.findall(r'class="tile miss unknown".*?</article>', page, re.S):
            self.assertNotRegex(m, r"\d+ mm (low|high|short|long)")   # not calculable is not "doesn't fit"

    def fit_numbers(self, fit_id):
        with self.get_connection() as conn, conn.cursor() as cur:
            cur.execute("SELECT hx_mm, hy_mm, sx_mm, sy_mm FROM fits WHERE id = %s", (fit_id,))
            return cur.fetchone()

    def test_numbers_can_be_tried_out_without_saving_and_then_saved(self):
        import re
        loc = self.post(hx="500", hy="640", sx="230", sy="720").headers["Location"]
        fit_id = int(loc.rsplit("/", 1)[1])
        saved = self.client.get(loc).get_data(as_text=True)
        self.assertIn("data-edit-numbers", saved)
        self.assertNotIn("Save these numbers", saved)                  # nothing tried yet
        tried = self.client.get(loc + "?hx=500&hy=600&sx=230&sy=720").get_data(as_text=True)
        self.assertIn("Save these numbers", tried)
        self.assertIn("Reset to saved", tried)
        self.assertIn('data-editing', tried)
        self.assertIn('name="hy" value="600"', tried)
        self.assertNotEqual(re.findall(r'id="plot-data">(.*?)</script>', saved, re.S), re.findall(r'id="plot-data">(.*?)</script>', tried, re.S))
        self.assertEqual(self.fit_numbers(fit_id), (500.0, 640.0, 230.0, 720.0))        # looking changed nothing
        bad = self.client.get(loc + "?hy=abc")
        self.assertIn("must be a number", bad.get_data(as_text=True))
        self.assertEqual(self.fit_numbers(fit_id), (500.0, 640.0, 230.0, 720.0))
        token = re.search(r'name="csrf" value="([0-9a-f]+)"', tried).group(1)
        self.assertEqual(self.client.post(f"/fits/{fit_id}/numbers", data=dict(hx="500", hy="600", sx="230", sy="720")).status_code, 403)
        r = self.client.post(f"/fits/{fit_id}/numbers", data=dict(csrf=token, hx="500", hy="600", sx="230", sy="720"))
        self.assertEqual(r.status_code, 302)
        self.assertEqual(self.fit_numbers(fit_id), (500.0, 600.0, 230.0, 720.0))
        r = self.client.post(f"/fits/{fit_id}/numbers", data=dict(csrf=token, hx="500", hy="x", sx="230", sy="720"))
        self.assertEqual(self.fit_numbers(fit_id), (500.0, 600.0, 230.0, 720.0))        # a bad value saves nothing

    def test_archived_fit_is_hidden_and_can_be_restored(self):
        import re
        loc = self.post(label="archivetest").headers["Location"]
        fit_id = int(loc.rsplit("/", 1)[1])
        page = self.client.get(loc).get_data(as_text=True)
        token = re.search(r'name="csrf" value="([0-9a-f]+)"', page).group(1)
        self.assertIn(f"/fits/{fit_id}/archive", page)
        self.assertEqual(self.client.post(f"/fits/{fit_id}/archive").status_code, 403)
        r = self.client.post(f"/fits/{fit_id}/archive", data=dict(csrf=token))
        self.assertEqual(r.status_code, 302)
        self.assertNotIn("archivetest", self.client.get("/").get_data(as_text=True))
        self.assertEqual(self.client.get(loc).status_code, 302)                       # back to the list
        self.assertEqual(self.client.post(f"/fits/{fit_id}/numbers", data=dict(csrf=token, hx="1", hy="1", sx="1", sy="1")).status_code, 404)
        self.assertIn("archivetest", self.client.get("/fits/archived").get_data(as_text=True))
        self.assertEqual(self.fit_numbers(fit_id), (500.0, 640.0, 230.0, 720.0))      # kept
        self.client.post(f"/fits/{fit_id}/restore", data=dict(csrf=token))
        self.assertEqual(self.client.get(loc).status_code, 200)
        self.assertIn("archivetest", self.client.get("/").get_data(as_text=True))

    def test_unknown_fit_is_404(self):
        self.assertEqual(self.client.get("/fits/999999999").status_code, 404)


class DatabaseDown(unittest.TestCase):
    def test_plain_message_when_database_is_unreachable(self):
        from unittest import mock
        from bikefit.db import DB_DOWN_MESSAGE, check_connection
        with mock.patch.dict(os.environ, {"DB_PORT": "1"}):
            self.assertEqual(check_connection(), DB_DOWN_MESSAGE)


if __name__ == "__main__":
    unittest.main()
