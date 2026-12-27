# File: tests/test_fit_store.py
# Purpose: Tests of saving and reading fits. Everything runs inside one
#          transaction that is rolled back, so nothing is kept, but use a
#          throwaway database anyway. Skipped if there is no database.
#   python -m unittest discover -s tests -t .
#
# Rider names and numbers here are made up.

import unittest
from datetime import date

from bikefit.calc import Fitted
from bikefit.store import add_fit, add_rider, ensure_tables, count_archived, get_fit, list_fits, list_riders, set_archived

try:
    from bikefit.db import get_connection
    _c = get_connection()
    _c.close()
    HAVE_DB = True
except Exception:
    HAVE_DB = False


@unittest.skipUnless(HAVE_DB, "no database to test against")
class FitStore(unittest.TestCase):
    def setUp(self):
        from bikefit.db import get_connection
        self.conn = get_connection()
        ensure_tables(self.conn)

    def tearDown(self):
        self.conn.rollback()
        self.conn.close()

    def test_ensure_tables_can_run_twice(self):
        ensure_tables(self.conn)
        ensure_tables(self.conn)

    def test_save_and_read_back(self):
        fid = add_fit(self.conn, "Example Rider", date(2030, 1, 2),
                      Fitted(500, 640, 230, 720), label="first",
                      notes="made up", details={"crank_length": 170})
        rec = get_fit(self.conn, fid)
        self.assertEqual(rec.rider, "Example Rider")
        self.assertEqual(rec.fit_date, date(2030, 1, 2))
        self.assertEqual(rec.fitted, Fitted(500, 640, 230, 720))
        self.assertEqual(rec.label, "first")
        self.assertEqual(rec.details, {"crank_length": 170})

    def test_archived_fit_is_left_out_of_lists_but_kept(self):
        fid = add_fit(self.conn, "Example Rider", date(2030, 1, 2), Fitted(500, 640, 230, 720))
        n = count_archived(self.conn)
        self.assertTrue(set_archived(self.conn, fid))
        self.assertNotIn(fid, [r.id for r in list_fits(self.conn)])
        self.assertNotIn(fid, [r.id for r in list_fits(self.conn, "Example Rider")])
        self.assertIn(fid, [r.id for r in list_fits(self.conn, archived=True)])
        self.assertEqual(count_archived(self.conn), n + 1)
        self.assertIsNotNone(get_fit(self.conn, fid).archived_at)
        self.assertTrue(set_archived(self.conn, fid, False))
        self.assertIn(fid, [r.id for r in list_fits(self.conn)])
        self.assertFalse(set_archived(self.conn, 999999999))

    def test_same_rider_is_reused(self):
        a = add_rider(self.conn, "Example Rider")
        b = add_rider(self.conn, "  Example Rider ")
        self.assertEqual(a, b)

    def test_email_is_optional_and_can_be_set(self):
        from bikefit.store import set_rider_email
        add_rider(self.conn, "Example Rider")
        self.assertIsNone(list_riders(self.conn)[0].email if len(list_riders(self.conn)) == 1 else None)
        self.assertTrue(set_rider_email(self.conn, "Example Rider", "someone@example.invalid"))
        r = [x for x in list_riders(self.conn) if x.name == "Example Rider"][0]
        self.assertEqual(r.email, "someone@example.invalid")
        self.assertFalse(set_rider_email(self.conn, "Nobody Here", "a@example.invalid"))

    def test_list_filters_by_rider(self):
        add_fit(self.conn, "Example Rider", date(2030, 1, 2), Fitted(500, 640, 230, 720))
        add_fit(self.conn, "Other Example", date(2030, 1, 3), Fitted(510, 650, 240, 730))
        names = {r.rider for r in list_fits(self.conn, "Example Rider")}
        self.assertEqual(names, {"Example Rider"})

    def test_list_riders_counts_fits(self):
        before = {r.name: r.n_fits for r in list_riders(self.conn)}
        add_fit(self.conn, "Example Rider", date(2030, 1, 2), Fitted(500, 640, 230, 720))
        add_fit(self.conn, "Example Rider", date(2030, 2, 2), Fitted(500, 640, 230, 720))
        add_rider(self.conn, "Brand New Example")
        got = {r.name: r.n_fits for r in list_riders(self.conn)}
        self.assertEqual(got["Example Rider"], before.get("Example Rider", 0) + 2)
        self.assertEqual(got["Brand New Example"], before.get("Brand New Example", 0))

    def test_rider_needs_a_name(self):
        with self.assertRaises(ValueError):
            add_rider(self.conn, "   ")

    def test_missing_fit_is_none(self):
        self.assertIsNone(get_fit(self.conn, 999999999))


if __name__ == "__main__":
    unittest.main()
