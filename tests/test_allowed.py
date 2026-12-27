# File: tests/test_allowed.py
# Purpose: The rules for which parts may go on a frame size (bikefit/allowed.py), with made-up parts and made-up frames.
#          The first group needs no database. The second reads the rules from a test database (DB_NAME ending in _test)
#          inside a transaction that is rolled back.
#   python -m unittest discover -s tests -t .

import os
import unittest

from bikefit.allowed import Answer, Rules, load_rules

FITS = lambda scope="frame": Answer("compatible", scope)
NO = lambda scope="frame": Answer("incompatible", scope)


def rules(builds=None, size_rows=None, frame_rows=None, frame_sizes=None):
    return Rules(builds or {}, size_rows or {}, frame_rows or {}, frame_sizes or {1: [10, 11]})


class Rule(unittest.TestCase):
    def test_a_part_that_ships_with_a_size_is_stock_there_and_nothing_more(self):
        r = rules(builds={10: [{"cockpit": 100}]})
        self.assertEqual(r.answer(10, 1, "cockpit", 100).status, "stock")
        self.assertIsNone(r.answer(11, 1, "cockpit", 100))          # another size of the frame: not known
        self.assertIsNone(r.answer(10, 1, "cockpit", 101))          # another length of the same part: not known
        self.assertEqual(r.allowed(10, 1, "cockpit"), {100})
        self.assertEqual(r.allowed(11, 1, "cockpit"), set())

    def test_a_whole_frame_answer_applies_to_every_size(self):
        r = rules(frame_rows={1: {("stem", 5): FITS(), ("stem", 6): NO()}})
        self.assertEqual(r.allowed(10, 1, "stem"), {5})
        self.assertEqual(r.allowed(11, 1, "stem"), {5})
        self.assertEqual(r.answer(10, 1, "stem", 6).status, "incompatible")

    def test_an_answer_for_a_size_beats_one_for_the_frame_either_way_round(self):
        fits_on_size = rules(size_rows={10: {("stem", 5): FITS("size")}}, frame_rows={1: {("stem", 5): NO()}})
        self.assertEqual(fits_on_size.allowed(10, 1, "stem"), {5})
        self.assertEqual(fits_on_size.allowed(11, 1, "stem"), set())
        no_on_size = rules(size_rows={10: {("stem", 5): NO("size")}}, frame_rows={1: {("stem", 5): FITS()}})
        self.assertEqual(no_on_size.allowed(10, 1, "stem"), set())
        self.assertEqual(no_on_size.allowed(11, 1, "stem"), {5})

    def test_what_ships_with_the_size_is_allowed_even_if_the_frame_row_says_no(self):
        r = rules(builds={10: [{"stem": 5}]}, frame_rows={1: {("stem", 5): NO()}})
        self.assertEqual(r.answer(10, 1, "stem", 5).status, "stock")
        self.assertEqual(r.allowed(10, 1, "stem"), {5})

    def test_kinds_do_not_mix(self):
        r = rules(frame_rows={1: {("cockpit", 5): FITS()}})
        self.assertEqual(r.allowed(10, 1, "stem"), set())
        self.assertEqual(r.allowed(10, 1, "cockpit"), {5})

    def test_the_reference_build_is_the_first_given_and_the_post_comes_from_the_first_build_that_has_one(self):
        r = rules(builds={10: [{"cockpit": 100, "seatpost": None}, {"stem": 7, "seatpost": 300}]})
        self.assertEqual(r.reference_front_end(10), ("cockpit", 100))
        self.assertEqual(r.reference_seatpost(10), 300)
        self.assertIsNone(r.reference_front_end(11))

    def test_a_frame_answer_is_stock_if_any_size_ships_it_else_fits_if_any_size_or_the_frame_says_so(self):
        r = rules(builds={10: [{"cockpit": 100}]}, size_rows={11: {("cockpit", 101): FITS("size")}},
                  frame_rows={1: {("cockpit", 102): NO()}})
        self.assertEqual(r.frame_answer(1, "cockpit", 100).status, "stock")
        self.assertEqual(r.frame_answer(1, "cockpit", 101).status, "compatible")
        self.assertEqual(r.frame_answer(1, "cockpit", 102).status, "incompatible")
        self.assertIsNone(r.frame_answer(1, "cockpit", 103))


HAVE_DB = os.environ.get("DB_NAME", "").endswith("_test")


@unittest.skipUnless(HAVE_DB, "set DB_NAME to a test database (ending in _test)")
class FromTheDatabase(unittest.TestCase):
    def setUp(self):
        from bikefit.db import get_connection
        self.conn = get_connection()
        with self.conn.cursor() as cur:
            cur.execute("INSERT INTO brands (name) VALUES ('Rule Test') RETURNING id")
            bid = cur.fetchone()[0]
            cur.execute("""INSERT INTO frames (brand_id, model, model_year, category, type) VALUES (%s, 'Rule', 2026, 'road', 'race')
                           RETURNING id""", (bid,))
            self.frame = cur.fetchone()[0]
            self.sizes = []
            for name in ("S", "M"):
                cur.execute("INSERT INTO frame_sizes (frame_id, size) VALUES (%s, %s) RETURNING id", (self.frame, name))
                self.sizes.append(cur.fetchone()[0])
            self.stem = []
            for length in (80, 90):
                cur.execute("INSERT INTO stems (brand_id, model, length_mm) VALUES (%s, 'Rule stem', %s) RETURNING id", (bid, length))
                self.stem.append(cur.fetchone()[0])

    def tearDown(self):
        self.conn.rollback()
        self.conn.close()

    def _row(self, status, size=None):
        with self.conn.cursor() as cur:
            cur.execute("""INSERT INTO frame_component_fitments (frame_id, frame_size_id, stem_id, status)
                           VALUES (%s, %s, %s, %s)""", (None if size else self.frame, size, self.stem[0], status))

    def test_row_order_does_not_matter(self):
        # the whole-frame "does not fit" is written last; the size answer still wins
        self._row("compatible", size=self.sizes[0])
        self._row("incompatible")
        r = load_rules(self.conn)
        self.assertEqual(r.allowed(self.sizes[0], self.frame, "stem"), {self.stem[0]})
        self.assertEqual(r.allowed(self.sizes[1], self.frame, "stem"), set())

    def test_the_marked_build_is_the_reference_even_when_it_was_loaded_later(self):
        with self.conn.cursor() as cur:
            for name, ref, stem in (("first", False, self.stem[0]), ("second", True, self.stem[1])):
                cur.execute("""INSERT INTO factory_configurations (frame_size_id, configuration_name, stem_id, is_reference)
                               VALUES (%s, %s, %s, %s)""", (self.sizes[0], name, stem, ref))
        r = load_rules(self.conn)
        self.assertEqual(r.reference_front_end(self.sizes[0]), ("stem", self.stem[1]))
        self.assertEqual(r.allowed(self.sizes[0], self.frame, "stem"), set(self.stem))     # both builds ship on the size

    def test_the_database_refuses_a_part_loaded_twice_even_with_empty_values(self):
        import psycopg
        with self.conn.cursor() as cur:
            cur.execute("SELECT brand_id FROM stems WHERE id = %s", (self.stem[0],))
            bid = cur.fetchone()[0]
            with self.assertRaises(psycopg.errors.UniqueViolation):
                cur.execute("INSERT INTO stems (brand_id, model, length_mm) VALUES (%s, 'Rule stem', 80)", (bid,))

    def test_stock_and_unknown_are_not_answers_the_table_takes(self):
        import psycopg
        for bad in ("stock", "optional", "unknown"):
            with self.assertRaises(psycopg.errors.CheckViolation):
                with self.conn.cursor() as cur:
                    cur.execute("SAVEPOINT s")
                    try:
                        cur.execute("""INSERT INTO frame_component_fitments (frame_id, stem_id, status) VALUES (%s, %s, %s)""",
                                    (self.frame, self.stem[0], bad))
                    finally:
                        cur.execute("ROLLBACK TO SAVEPOINT s")


@unittest.skipUnless(HAVE_DB, "set DB_NAME to a test database (ending in _test)")
class HandlebarsOnTheCompatibilityPage(unittest.TestCase):
    """Separate handlebars are answered like the other parts: stock where a build ships one, a pop-up, a row in the page."""

    def setUp(self):
        from routes import create_app
        self.client = create_app().test_client()

    def test_the_page_and_the_popup_of_a_handlebar(self):
        from bikefit import compat as K
        from bikefit import components as C
        from bikefit.db import get_connection
        with get_connection() as conn:
            parts = [p for p in K.load_parts(conn) if p.table == "handlebars"]
            answers = K.load_answers(conn)
        self.assertTrue(parts, "no handlebar loaded")
        bar = next(p for p in parts if p.model == "Velomann Aero Compact handlebar (Oltre Comp)")
        self.assertEqual(bar.lengths, [400.0, 420.0])                 # a handlebar's size is its width
        self.assertEqual({a.status for (f, anchor), a in answers.items() if anchor == bar.anchor}, {"stock"})
        r = self.client.get(f"/components/{bar.anchor}/popup")
        self.assertEqual(r.status_code, 200)
        self.assertIn("Oltre", r.get_data(as_text=True))
        page = self.client.get("/compatibility?by=part&part=" + bar.anchor)
        self.assertEqual(page.status_code, 200)
        self.assertIn("Handlebars", self.client.get("/compatibility").get_data(as_text=True))


if __name__ == "__main__":
    unittest.main()
