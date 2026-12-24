# File: bikefit/plot.py
# Purpose: The points the dashboard plots, worked out here so the page only
#          draws them. For each matching size, the bicycle S and H in two
#          states: "adjusted" (the best setup found) and "stock" (the bike as it
#          ships). Coordinates are mm from the bottom bracket (BB): x forward,
#          y up, so the saddle is at x = -Sx.

import math

from bikefit.calc import bicycle_h, resolve_part, stock_saddle, stock_spacers
from bikefit.drawing import neutral_bike


def _round(v):
    return round(v, 2)


def _state(h, s, fitted):
    """Points and their differences from the fit. h, s: (x, y) or None."""
    fh = (fitted.hx, fitted.hy)
    fs = (-fitted.sx, fitted.sy)
    diff = lambda p, f: None if p is None else [_round(p[0] - f[0]), _round(p[1] - f[1])]
    dh = diff(h, fh)
    return {
        "h": None if h is None else [_round(h[0]), _round(h[1])],
        "s": None if s is None else [_round(s[0]), _round(s[1])],
        "dh": dh,
        "ds": diff(s, fs),
        "distance": None if dh is None else _round(math.hypot(*dh)),
    }


def adjusted_state(result, fitted):
    """The best setup. The saddle sits on the fit: the rails make up the difference."""
    b = result.handlebar.best
    return _state((b.hx, b.hy), (-fitted.sx, fitted.sy), fitted)


def stock_state(result, fitted, settings):
    """The bike as it ships: factory cockpit or stem with the maximum spacers, and
    the saddle at the fitted height in the middle of its rails."""
    size, part = result.size, result.size.stock_part
    part = resolve_part(part, settings) if part is not None else None
    h = None
    if (part is not None and part.height_mm is not None
            and None not in (size.stack_mm, size.reach_mm, size.head_tube_angle_deg)):
        h = bicycle_h(size.stack_mm, size.reach_mm, size.head_tube_angle_deg, part.length_mm,
                      part.angle_deg, part.height_mm, stock_spacers(size, settings))
    sd = stock_saddle(size, fitted, settings)
    s = (-sd.sx_bicycle, fitted.sy) if sd is not None and sd.sx_bicycle is not None else None
    if h is None and s is None:
        return None
    return _state(h, s, fitted)


def bike_layer(fitted):
    """The faint neutral bike behind the plot: lines [x1, y1, x2, y2, class] and circles
    [cx, cy, r, class], drawn through the fitted S and H (bikefit.drawing.neutral_bike)."""
    d = neutral_bike(fitted)
    r = lambda *v: [round(x, 1) if isinstance(x, float) else x for x in v]
    return {"lines": [r(*ln) for ln in d.lines], "circles": [r(*c) for c in d.circles]}


def plot_data(results, fitted, settings):
    """{tolerance, closest (id of the nearest adjusted setup), fitted, setups: [{id, adjusted, stock}]} for the matching sizes, in the
    order given. id counts from 1 and is the number on the tile."""
    setups = []
    for r in (r for r in results if r.match):
        setups.append({"id": len(setups) + 1,
                       "name": r.size.frame.partition(" ")[2], "brand": r.size.brand or r.size.frame.partition(" ")[0],
                       "family": r.size.family or r.size.model,
                       "size": r.size.size,
                       "adjusted": adjusted_state(r, fitted),
                       "stock": stock_state(r, fitted, settings)})
    closest = min(setups, key=lambda s: s["adjusted"]["distance"])["id"] if setups else None
    return {"tolerance": settings.tolerance_mm, "closest": closest,
            "fitted": {"h": [fitted.hx, fitted.hy], "s": [-fitted.sx, fitted.sy]},
            "bike": bike_layer(fitted),
            "setups": setups}
