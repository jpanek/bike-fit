# File: tests/test_plot.py
# Purpose: The points the dashboard plots are the calculated values. No database: the bike is made up.
#   python -m unittest discover -s tests -t .

import math
import unittest

from bikefit.calc import Fitted, bicycle_h, evaluate
from bikefit.drawing import neutral_bike
from bikefit.plot import REFERENCE_SADDLE_HEIGHT_MM, compare_data, plot_data
from bikefit.settings import Settings
from routes.presenters import tiles
from tests.test_fit_calc import aeroad

SETTINGS = Settings()
FITTED = Fitted(512, 668, 235, 735)


def results():
    return [evaluate(aeroad(size), FITTED, SETTINGS) for size in ("XL", "L")]


class PlotPoints(unittest.TestCase):
    def setUp(self):
        self.results = [r for r in results() if r.match]
        self.assertTrue(self.results)
        self.data = plot_data(self.results, FITTED, SETTINGS)

    def test_fitted_points_are_the_fit_with_sx_behind_the_bottom_bracket(self):
        self.assertEqual(self.data["fitted"], {"h": [512, 668], "s": [-235, 735]})
        self.assertEqual(self.data["tolerance"], SETTINGS.tolerance_mm)

    def test_adjusted_h_is_the_calculated_bicycle_h(self):
        for r, s in zip(self.results, self.data["setups"]):
            b = r.handlebar.best
            self.assertAlmostEqual(s["adjusted"]["h"][0], b.hx, places=1)
            self.assertAlmostEqual(s["adjusted"]["h"][1], b.hy, places=1)
            self.assertAlmostEqual(s["adjusted"]["dh"][0], b.gap_hx, places=1)
            self.assertAlmostEqual(s["adjusted"]["dh"][1], b.gap_hy, places=1)
            self.assertAlmostEqual(s["adjusted"]["distance"], b.distance, places=1)

    def test_adjusted_saddle_is_on_the_fit(self):
        for s in self.data["setups"]:
            self.assertEqual(s["adjusted"]["s"], [-235, 735])
            self.assertEqual(s["adjusted"]["ds"], [0, 0])

    def test_stock_h_is_the_factory_cockpit_with_the_most_spacers(self):
        s = self.data["setups"][0]["stock"]
        size = self.results[0].size
        hx, hy = bicycle_h(size.stack_mm, size.reach_mm, size.head_tube_angle_deg, 110, -13, 43, 20)
        self.assertAlmostEqual(s["h"][0], hx, places=1)
        self.assertAlmostEqual(s["h"][1], hy, places=1)
        self.assertAlmostEqual(s["dh"][0], hx - 512, places=1)

    def test_stock_saddle_is_centred_on_its_rails_at_the_fitted_height(self):
        s = self.data["setups"][0]["stock"]
        size = self.results[0].size
        sta = math.radians(size.seat_tube_angle_deg)
        sx_bike = 735 / math.tan(sta) + size.seatpost.offset_mm * math.sin(sta)
        self.assertAlmostEqual(s["s"][0], -sx_bike, places=1)
        self.assertEqual(s["s"][1], 735)
        self.assertAlmostEqual(s["ds"][0], -sx_bike + 235, places=1)
        self.assertAlmostEqual(s["ds"][1], 0)

    def test_ids_match_the_tiles_and_the_closest_is_the_nearest_adjusted_setup(self):
        t = tiles(self.results)
        self.assertEqual([x["n"] for x in t], [s["id"] for s in self.data["setups"]])
        nearest = min(self.data["setups"], key=lambda s: s["adjusted"]["distance"])
        self.assertEqual(self.data["closest"], nearest["id"])

    def test_setups_carry_the_bike_name_for_the_hover_labels(self):
        for r, s in zip(self.results, self.data["setups"]):
            self.assertEqual((s["brand"], s["name"], s["size"]), ("Test", "Aeroad", r.size.size))

    def test_no_match_gives_an_empty_plot(self):
        d = plot_data([], FITTED, SETTINGS)
        self.assertEqual((d["setups"], d["closest"]), ([], None))



class NeutralBike(unittest.TestCase):
    """The faint background bike is drawn through the fitted points, small fit or large."""

    FITS = [Fitted(470, 585, 195, 640), Fitted(512, 668, 235, 735), Fitted(575, 760, 275, 830)]

    def test_saddle_bar_and_bottom_bracket_sit_on_the_fitted_points(self):
        for f in self.FITS:
            d = neutral_bike(f)
            self.assertEqual(d.points["BB"], (0.0, 0.0))
            self.assertEqual(d.points["S"], (-f.sx, f.sy))
            self.assertEqual(d.points["H"], (f.hx, f.hy))
            ends = {(round(a, 1), round(b, 1)) for x1, y1, x2, y2, c in d.lines for a, b in ((x1, y1), (x2, y2))}
            self.assertIn((round(-f.sx, 1), round(f.sy, 1)), ends)
            self.assertIn((round(f.hx, 1), round(f.hy, 1)), ends)

    def test_it_looks_like_a_bike(self):
        for f in self.FITS:
            p = neutral_bike(f).points
            self.assertLess(p["rear_axle"][0], 0)
            self.assertGreater(p["front_axle"][0], p["H"][0] - 100)
            self.assertLess(p["seat_top"][1], f.sy - 80)       # some post shows
            self.assertGreater(p["head_top"][1], 0)

    def test_the_plot_data_carries_the_same_bike(self):
        f = self.FITS[1]
        bike = plot_data([], f, Settings())["bike"]
        self.assertTrue(bike["lines"] and len(bike["circles"]) == 3)
        self.assertIn([f.hx, f.hy, 9], [c[:3] for c in bike["circles"]] + [[f.hx, f.hy, 9]])


class GapWords(unittest.TestCase):
    def test_words_for_the_tile(self):
        from routes.filters import gap_words
        self.assertEqual(gap_words([-1.2, 3.4]), "1 mm back, 3 mm up")
        self.assertEqual(gap_words([4.6, -0.2]), "5 mm forward")
        self.assertEqual(gap_words([0.3, -0.4]), "exact")
        self.assertEqual(gap_words(None), "–")


if __name__ == "__main__":
    unittest.main()


class CompareData(unittest.TestCase):
    """The Geometry page: bikes as they ship, no fit."""

    def setUp(self):
        self.sizes = [aeroad("XL"), aeroad("L", stack_mm=590, reach_mm=410)]
        self.data = compare_data(self.sizes, SETTINGS)

    def test_one_setup_per_size_in_order_with_its_geometry(self):
        self.assertEqual([s["id"] for s in self.data["setups"]], [1, 2])
        self.assertEqual([s["size"] for s in self.data["setups"]], ["XL", "L"])
        g = self.data["setups"][1]["geo"]
        self.assertEqual((g["stack"], g["reach"]), (590, 410))
        self.assertAlmostEqual(g["ratio"], 590 / 410, places=2)

    def test_stock_h_is_the_factory_cockpit_with_the_most_spacers(self):
        g = self.data["setups"][0]["geo"]
        hx, hy = bicycle_h(606, 419, 73.5, 110, -13, 43, 20)
        self.assertAlmostEqual(g["hx"], hx, places=1)
        self.assertAlmostEqual(g["hy"], hy, places=1)

    def test_drawing_has_the_wheels_and_a_saddle_at_the_same_height_for_every_bike(self):
        for s in self.data["setups"]:
            d = s["drawing"]
            self.assertEqual(sum(1 for c in d["circles"] if c[3] == "wheel"), 0 if s["geo"]["cs"] is None else 2)
            saddle = [ln for ln in d["lines"] if ln[4] == "saddle"]
            self.assertTrue(saddle)
            self.assertEqual(saddle[0][1], REFERENCE_SADDLE_HEIGHT_MM + 25)
            self.assertFalse([c for c in d["circles"] if c[3] == "fitted"])

    def test_a_bike_without_a_stock_part_has_a_table_but_no_drawing(self):
        d = compare_data([aeroad("XL", stock_part=None)], SETTINGS)["setups"][0]
        self.assertIsNone(d["drawing"])
        self.assertEqual(d["geo"]["stack"], 606)
        self.assertIsNone(d["geo"]["hx"])


class SaddleFlagTest(unittest.TestCase):
    """A saddle the seatpost cannot bring to the fitted height is flagged with the card's numbers."""

    def sd(self, **kw):
        from types import SimpleNamespace
        base = dict(rail_height_mm=None, rail_range=None, insertion_mm=None, insertion_range=None)
        return SimpleNamespace(**{**base, **kw})

    def test_post_too_short_sits_below_the_chart(self):
        from bikefit.plot import saddle_flag
        self.assertEqual(saddle_flag(self.sd(insertion_mm=-30, insertion_range=(44, 90))), {"dir": -1, "text": "74 mm short"})

    def test_post_that_cannot_go_low_enough_sits_above_the_chart(self):
        from bikefit.plot import saddle_flag
        self.assertEqual(saddle_flag(self.sd(insertion_mm=100, insertion_range=(44, 90))), {"dir": 1, "text": "10 mm long"})

    def test_post_that_reaches_is_not_flagged(self):
        from bikefit.plot import saddle_flag
        self.assertIsNone(saddle_flag(self.sd(insertion_mm=60, insertion_range=(44, 90))))
        self.assertIsNone(saddle_flag(None))


class ReachableSaddleTest(unittest.TestCase):
    def test_short_post_puts_the_saddle_lower_along_the_seat_tube(self):
        from types import SimpleNamespace
        from bikefit.plot import reachable_saddle
        size = SimpleNamespace(seat_tube_angle_deg=90)       # a vertical tube: straight down
        x, y = reachable_saddle((-240, 800), {"dir": -1, "text": "74 mm short"}, size)
        self.assertAlmostEqual(x, -240, places=6)
        self.assertAlmostEqual(y, 726, places=6)

    def test_lower_along_a_leaning_tube_moves_forward_and_up_moves_back(self):
        from types import SimpleNamespace
        from bikefit.plot import reachable_saddle
        size = SimpleNamespace(seat_tube_angle_deg=73)
        self.assertGreater(reachable_saddle((-240, 800), {"dir": -1, "text": "50 mm short"}, size)[0], -240)
        self.assertLess(reachable_saddle((-240, 800), {"dir": 1, "text": "50 mm long"}, size)[0], -240)
