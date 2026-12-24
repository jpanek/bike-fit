# File: tests/test_drawing.py
# Purpose: Tests of the bike drawing. No database: the bike is made up.
#   python -m unittest discover -s tests -t .

import math
import unittest

from bikefit.calc import Fitted, evaluate
from bikefit.drawing import build, schematic_svg, to_svg
from bikefit.settings import Settings
from tests.test_fit_calc import aeroad

DRAWING_NUMBERS = dict(head_tube_length_mm=162, chainstay_mm=410, wheelbase_mm=1003, bb_drop_mm=70)


def matched(size, fitted):
    r = evaluate(size, fitted, Settings())
    assert r.match, r.handlebar.reasons + r.saddle.reasons
    return r


class DrawingMatchesTheCalculation(unittest.TestCase):
    def setUp(self):
        self.size = aeroad(**DRAWING_NUMBERS)
        self.fitted = Fitted(512, 668, 235, 735)
        self.r = matched(self.size, self.fitted)
        self.d = build(self.size, self.r.handlebar.best, self.r.saddle, self.fitted)

    def test_drawn_bicycle_h_is_the_calculated_bicycle_h(self):
        b = self.r.handlebar.best
        self.assertAlmostEqual(self.d.points["H_bicycle"][0], b.hx, places=9)
        self.assertAlmostEqual(self.d.points["H_bicycle"][1], b.hy, places=9)

    def test_fitted_h_and_s_are_marked_where_the_fit_says(self):
        self.assertEqual(self.d.points["H_fitted"], (512, 668))
        self.assertEqual(self.d.points["S_fitted"], (-235, 735))      # Sx is behind the bottom bracket

    def test_bicycle_s_plus_the_rail_move_lands_on_fitted_s(self):
        sd = self.r.saddle
        bike_s = self.d.points["S_bicycle"]
        self.assertAlmostEqual(bike_s[0] - sd.rail_shift_mm, self.d.points["S_fitted"][0], places=9)
        self.assertAlmostEqual(bike_s[1], self.fitted.sy, places=9)

    def test_seatpost_top_is_on_the_seat_tube_line_at_the_fitted_height(self):
        x, y = self.d.points["post_top"]
        self.assertAlmostEqual(y, 735)
        self.assertAlmostEqual(math.hypot(x, y), 735 / math.sin(math.radians(73.5)), places=6)
        self.assertAlmostEqual(math.hypot(x, y) - self.size.seat_tube_length_mm, self.r.saddle.extension_mm, places=6)

    def test_axles_and_wheelbase(self):
        wheels = [c for c in self.d.circles if c[3] == "wheel"]
        self.assertEqual(len(wheels), 2)
        self.assertAlmostEqual(wheels[1][0] - wheels[0][0], 1003)
        self.assertAlmostEqual(math.hypot(wheels[0][0], wheels[0][1]), 410)   # chainstay length

    def test_svg_is_well_formed_enough(self):
        svg = to_svg(self.d)
        self.assertTrue(svg.startswith("<svg") and svg.endswith("</svg>"))
        self.assertIn('class="fitted"', svg)
        self.assertEqual(svg.count("<svg"), 1)


class MissingNumbersAreLeftOut(unittest.TestCase):
    def test_no_wheels_or_fork_without_the_rear_triangle_numbers(self):
        size = aeroad()                       # no head tube length, chainstay, wheelbase or drop
        fitted = Fitted(512, 668, 235, 735)
        r = matched(size, fitted)
        d = build(size, r.handlebar.best, r.saddle, fitted)
        self.assertFalse([c for c in d.circles if c[3] == "wheel"])
        self.assertTrue(to_svg(d).startswith("<svg"))      # still draws the rest

    def test_the_form_schematic_marks_all_four_lengths(self):
        svg = schematic_svg()
        for cls in ("d-hx", "d-hy", "d-sx", "d-sy"):
            self.assertIn(cls, svg)


if __name__ == "__main__":
    unittest.main()
