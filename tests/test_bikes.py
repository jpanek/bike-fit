# File: tests/test_bikes.py
# Purpose: The Bikes page lists every model with its sizes, links assumed numbers to the
#          Assumptions page, and shows what needs measuring. Test database only.

import os
import unittest

HAVE_DB = os.environ.get("DB_NAME", "").endswith("_test")


@unittest.skipUnless(HAVE_DB, "set DB_NAME to a test database (ending in _test)")
class BikesPage(unittest.TestCase):
    def setUp(self):
        from bikefit.db import get_connection
        from routes import create_app
        from tests import second_brand
        self.get_connection, self.second_brand = get_connection, second_brand
        self.client = create_app().test_client()
        with get_connection() as conn:
            second_brand.add(conn)
            second_brand.use_defaults(conn)       # a bike with defaults and a cockpit that needs measuring

    def tearDown(self):
        with self.get_connection() as conn:
            self.second_brand.remove(conn)

    def test_page_lists_every_model_grouped_by_brand_with_sizes(self):
        r = self.client.get("/bikes")
        self.assertEqual(r.status_code, 200)
        html = r.get_data(as_text=True)
        for text in ("Aeroad CFR", "Endurace CF SLX", "Ultimate CFR", "Webtest Brand", "Webtest Speed", "Madone SL Gen 8", "Canyon", "Stack", "Seatpost"):
            self.assertIn(text, html)
        self.assertIn('data-brand="Webtest Brand"', html)
        self.assertIn('data-family="Speed"', html)
        self.assertIn('href="/bikes"', html)

    def test_assumed_numbers_link_to_their_entry_and_needs_measuring_is_said(self):
        from bikefit import assumptions as A
        html = self.client.get("/bikes").get_data(as_text=True)
        with self.get_connection() as conn:
            ids = {i.key: A.anchor_id(i) for i in A.load_items(conn)}
        spacer = ids["rule_defaults|defaults|spacer_mm|default_spacer_mm"]
        self.assertIn(f'href="/assumptions#{spacer}"', html)           # spacer information missing -> default
        needs = [v for k, v in ids.items() if k.startswith("cockpits|Webtest Brand|Webtest Cockpit")]
        self.assertTrue(needs)
        self.assertIn(f'href="/inputs#{needs[0]}"', html)               # a value to type in lives on Manual inputs
        self.assertIn("Needs measuring", html)
        self.assertIn("needs measuring", html)

    def test_the_rcr_f_pro_shows_needs_measuring_on_both_pages(self):
        from pathlib import Path
        with self.get_connection() as conn:
            conn.execute(Path("seed/seed_van_rysel_rcr_f_pro_2025.sql").read_text())
            conn.commit()
        bikes = self.client.get("/bikes").get_data(as_text=True)
        page = self.client.get("/inputs").get_data(as_text=True)
        self.assertIn("RCR-F Pro", bikes)
        self.assertIn("needs measuring", bikes)
        self.assertIn("Deda x VR RCR-F cockpit", page)
        self.assertIn("RCR-F carbon aero seatpost", page)
        self.assertIn("Needs measuring", page)

    def test_the_page_changes_nothing(self):
        r = self.client.post("/bikes")
        self.assertEqual(r.status_code, 405)

    def test_every_assumptions_anchor_exists(self):
        import re
        bikes = self.client.get("/bikes").get_data(as_text=True)
        pages = {"assumptions": self.client.get("/assumptions").get_data(as_text=True),
                 "inputs": self.client.get("/inputs").get_data(as_text=True)}
        links = set(re.findall(r'href="/(assumptions|inputs)#([^"]+)"', bikes))
        self.assertTrue(links)
        for page, a in links:
            self.assertIn(f'id="{a}"', pages[page])


if __name__ == "__main__":
    unittest.main()
