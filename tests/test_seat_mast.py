# File: tests/test_seat_mast.py
# Purpose: The seat mast check (Trek) and the separate stock spacer amount, with made-up numbers
#          and no database.

import math
import unittest

from bikefit.calc import Fitted, Part, Seatpost, SizeData, check_saddle, stock_spacers
from bikefit.settings import Settings

S = Settings()
STA = 73.4
SHORT = Seatpost("short seat mast cap", 0, None, None, None, None, 650, 720, "mast")
TALL = Seatpost("tall seat mast cap", 0, None, None, None, None, 700, 780, "mast")


def size(**over):
    base = dict(frame="Test Mast 2025", model="Mast", size="M", stack_mm=550, reach_mm=385,
                head_tube_angle_deg=73.0, seat_tube_angle_deg=STA, seat_tube_length_mm=500,
                effective_stack_mm=None, max_spacer_mm=40,
                parts=[Part("Stem", float(l), -7, 20, "stem") for l in range(70, 131, 10)],
                stock_part=Part("Stem", 100.0, -7, 20, "stem"), seatpost=SHORT, seatpost_candidates=[TALL])
    base.update(over)
    return SizeData(**base)


def fit_at_rail(rail, setback_shift=0.0):
    """A fit whose saddle rails sit `rail` mm from the bottom bracket along the seat tube line."""
    a = math.radians(STA)
    sy = rail * math.sin(a)
    return Fitted(500, 650, sy / math.tan(a) + setback_shift, sy)


class SeatMast(unittest.TestCase):
    def test_rail_height_inside_the_stock_cap_range_matches_with_it(self):
        r = check_saddle(size(), fit_at_rail(680), S)
        self.assertTrue(r.ok)
        self.assertFalse(r.replaced)
        self.assertAlmostEqual(r.rail_height_mm, 680, places=3)
        self.assertEqual(r.rail_range, (650, 720))

    def test_above_the_short_cap_the_tall_cap_is_offered(self):
        r = check_saddle(size(), fit_at_rail(750), S)
        self.assertTrue(r.ok)
        self.assertTrue(r.replaced)
        self.assertEqual(r.post.model, "tall seat mast cap")

    def test_out_of_both_ranges_says_so(self):
        for rail, word in ((600, "too low"), (800, "too high")):
            r = check_saddle(size(), fit_at_rail(rail), S)
            self.assertFalse(r.ok)
            self.assertTrue(any(word in x for x in r.reasons), r.reasons)

    def test_the_rails_still_have_to_cover_the_fore_aft_gap(self):
        self.assertTrue(check_saddle(size(), fit_at_rail(680, 14), S).ok)
        self.assertFalse(check_saddle(size(), fit_at_rail(680, 16), S).ok)

    def test_stock_spacers_may_differ_from_the_maximum(self):
        self.assertEqual(stock_spacers(size(), S), 30)     # not stated: the default rule, never above the maximum
        self.assertEqual(stock_spacers(size(stock_spacer_mm=35), S), 35)


if __name__ == "__main__":
    unittest.main()


class MissingSeatpostData(unittest.TestCase):
    """A seatpost without setback or insertion limits: no default exists, so the size stays out."""

    def test_unpublished_seatpost_keeps_the_size_out_and_says_so(self):
        from bikefit.calc import Fitted, evaluate
        s = size()
        s.seatpost = Seatpost("Own shape", 10.0, 350.0, None, None, 1)      # not a normal round post
        s.seatpost_candidates = []
        r = evaluate(s, Fitted(500, 650, 200, 650), S)
        self.assertFalse(r.match)
        self.assertTrue(r.saddle.needs_measuring)
        self.assertIn("needs measuring", r.saddle.reasons[0])
        self.assertIn("minimum insertion", r.saddle.reasons[0])

    def test_setback_default_depends_on_the_recorded_shape_and_insertion_only_on_round(self):
        from bikefit.calc import resolve_post
        r = resolve_post(Seatpost("Round", None, 350.0, None, None, 1, shape="round"), S)
        self.assertEqual((r.offset_mm, r.min_insertion_mm, r.max_insertion_mm), (15.0, 80.0, 180.0))
        a = resolve_post(Seatpost("Aero", None, 350.0, None, None, 1, shape="aero"), S)
        self.assertEqual((a.offset_mm, a.min_insertion_mm), (0.0, None))          # insertion still needs measuring
        n = resolve_post(Seatpost("Unknown", None, 350.0, None, None, 1), S)
        self.assertEqual((n.offset_mm, n.min_insertion_mm), (None, None))         # never guessed from the name
        mine = resolve_post(Seatpost("Own", 10.0, 350.0, 70.0, 150.0, 1, shape="round"), S)
        self.assertEqual((mine.offset_mm, mine.min_insertion_mm, mine.max_insertion_mm), (10.0, 70.0, 150.0))   # published wins
