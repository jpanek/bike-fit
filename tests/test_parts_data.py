# File: tests/test_parts_data.py
# Purpose: The automatic check over the whole parts data (scripts/check_parts.py), run against the test database
#          (DB_NAME ending in _test, built with scripts/init_db.py and scripts/load_seeds.py).
#   python -m unittest discover -s tests -t .

import os
import unittest

from bikefit.db import get_connection
from scripts.check_parts import findings, norm


class PartsDataCheck(unittest.TestCase):
    def test_names_that_differ_only_in_zeros_look_alike(self):
        self.assertEqual(norm("SP095"), norm("SP0095"))
        self.assertNotEqual(norm("SP095"), norm("SP105"))

    def test_the_database_has_no_unexplained_gaps(self):
        if not os.getenv("DB_NAME", "").endswith("_test"):
            self.skipTest("needs the test database (DB_NAME ending in _test)")
        conn = get_connection()
        try:
            found = findings(conn)
        finally:
            conn.close()
        self.assertEqual(found, [], "\n".join(f"{k}: {t}" for k, t in found))


if __name__ == "__main__":
    unittest.main()
