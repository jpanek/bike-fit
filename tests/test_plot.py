# File: tests/test_plot.py
# Purpose: The points the dashboard plots are the calculated values. No database: the bike is made up.
#   python -m unittest discover -s tests -t .

import math
import unittest

from bikefit.calc import Fitted, bicycle_h, evaluate
from bikefit.plot import plot_data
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



class GapWords(unittest.TestCase):
    def test_words_for_the_tile(self):
        from routes.filters import gap_words
        self.assertEqual(gap_words([-1.2, 3.4]), "1 mm back, 3 mm up")
        self.assertEqual(gap_words([4.6, -0.2]), "5 mm forward")
        self.assertEqual(gap_words([0.3, -0.4]), "spot on")
        self.assertEqual(gap_words(None), "–")


if __name__ == "__main__":
    unittest.main()
