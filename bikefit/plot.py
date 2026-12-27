# File: bikefit/plot.py
# Purpose: The points the dashboard plots, worked out here so the page only
#          draws them. For each matching size, the bicycle S and H in two
#          states: "adjusted" (the best setup found) and "stock" (the bike as it
#          ships). Coordinates are mm from the bottom bracket (BB): x forward,
#          y up, so the saddle is at x = -Sx.

import math

from bikefit.calc import Fitted, Setup, bicycle_h, resolve_part, stock_saddle, stock_spacers
from bikefit.drawing import build, neutral_bike


def brand_and_model(size):
    """("Van Rysel", "RCR-F Pro 2025") from a size whose frame name starts with its brand (which may
    be more than one word)."""
    frame, brand = size.frame, size.brand
    if brand and frame.startswith(brand + " "):
        return brand, frame[len(brand) + 1:]
    first, _, rest = frame.partition(" ")
    return brand or first, rest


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


def reachable_saddle(point, flag, size):
    """Where the saddle really sits when the post cannot reach: the fitted-height point moved along the
    seat tube by the card's number (down for "short", up for "long"). None when the angle is unknown."""
    if not flag or point is None or size.seat_tube_angle_deg is None:
        return None
    mm = float(flag["text"].split()[0])
    a = math.radians(size.seat_tube_angle_deg)
    return (point[0] - flag["dir"] * mm * math.cos(a), point[1] + flag["dir"] * mm * math.sin(a))


def saddle_flag(sd):
    """Where the bike's own saddle height is off the fitted one, which the plot cannot show to scale:
    {"dir": -1 (below the chart) or 1 (above it), "text": "74 mm short"}, the same numbers and words as
    the Seatpost / Saddle rows on the card (presenters._saddle_rows). None when the post reaches."""
    if sd is None:
        return None
    if sd.rail_height_mm is not None and sd.rail_range:                  # seat mast cap
        lo, hi = sd.rail_range
        if sd.rail_height_mm < lo:
            return {"dir": 1, "text": f"{lo - sd.rail_height_mm:.0f} mm low"}      # the cap cannot go down to the fit
        if sd.rail_height_mm > hi:
            return {"dir": -1, "text": f"{sd.rail_height_mm - hi:.0f} mm high"}    # the cap cannot go up to the fit
    if sd.insertion_mm is not None and sd.insertion_range:
        lo, hi = sd.insertion_range
        if sd.insertion_mm < lo:
            return {"dir": -1, "text": f"{lo - sd.insertion_mm:.0f} mm short"}     # the post is too short: the saddle sits low
        if sd.insertion_mm > hi:
            return {"dir": 1, "text": f"{sd.insertion_mm - hi:.0f} mm long"}       # the post cannot go low enough: the saddle sits high
    return None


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
    state = _state(h, s, fitted)
    flag = saddle_flag(sd)
    if flag:
        state["sflag"] = flag
        real = reachable_saddle(s, flag, size)
        if real is not None:
            state["sreal"] = [_round(real[0]), _round(real[1])]
            state["dsreal"] = [_round(real[0] + fitted.sx), _round(real[1] - fitted.sy)]
    return state


def miss_state(result, fitted):
    """The nearest the handlebar gets to the fit (outside the tolerance, that is why it does not
    match). The saddle is shown where the bike ships with it: it is the setback that is off."""
    b = result.handlebar.best
    return b.hx, b.hy


def bike_layer(fitted):
    """The faint neutral bike behind the plot: lines [x1, y1, x2, y2, class] and circles
    [cx, cy, r, class], drawn through the fitted S and H (bikefit.drawing.neutral_bike)."""
    d = neutral_bike(fitted)
    r = lambda *v: [round(x, 1) if isinstance(x, float) else x for x in v]
    return {"lines": [r(*ln) for ln in d.lines], "circles": [r(*c) for c in d.circles]}


def plot_data(results, fitted, settings):
    """{tolerance, closest (id of the nearest adjusted setup), fitted, setups: [{id, match, adjusted, stock}]}.
    The matching sizes come first, in the order given, then the sizes that do not match (and can be
    calculated). id counts from 1 and is the number on the tile."""
    setups = []

    def entry(r, adjusted, match):
        setups.append({"id": len(setups) + 1, "match": match,
                       "name": brand_and_model(r.size)[1], "brand": brand_and_model(r.size)[0],
                       "family": r.size.family or r.size.model, "size": r.size.size,
                       "adjusted": adjusted, "stock": stock_state(r, fitted, settings)})

    for r in (r for r in results if r.match):
        entry(r, adjusted_state(r, fitted), True)
    n_match = len(setups)
    for r in (r for r in results if not r.match and r.handlebar is not None):
        h = miss_state(r, fitted)
        stock = stock_state(r, fitted, settings)
        s = stock["s"] if stock and stock["s"] else None
        miss = _state(h, s, fitted)
        for key in ("sflag", "sreal", "dsreal"):
            if stock and stock.get(key):
                miss[key] = stock[key]
        entry(r, miss, False)
    closest = min(setups[:n_match], key=lambda s: s["adjusted"]["distance"])["id"] if n_match else None
    return {"tolerance": settings.tolerance_mm,
            "tol": {"h": [settings.tol_hx, settings.tol_hy], "s": [settings.saddle_rail_range_mm, settings.saddle_height_tol_mm]},
            "closest": closest,
            "fitted": {"h": [fitted.hx, fitted.hy], "s": [-fitted.sx, fitted.sy]},
            "bike": bike_layer(fitted),
            "setups": setups}


# -----------------------------------------------------------------------------
# The Geometry page: bikes as they ship, no fit
# -----------------------------------------------------------------------------

# A drawn saddle needs a height, and with no fit there is none. Every bike gets the same one, so the
# saddles are comparable; only the setback of the seatpost it ships with differs.
REFERENCE_SADDLE_HEIGHT_MM = 700


def _mm(v):
    return None if v is None else round(v, 1)


def compare_setup(size, settings):
    """One size as it ships: its geometry for the table and its drawing (lines and circles, classes
    as in bikefit.drawing). Anything the database does not have is None and is left out of the drawing."""
    part = resolve_part(size.stock_part, settings) if size.stock_part is not None else None
    spacers = stock_spacers(size, settings)
    h = None
    if (part is not None and None not in (size.stack_mm, size.reach_mm, size.head_tube_angle_deg)):
        h = bicycle_h(size.stack_mm, size.reach_mm, size.head_tube_angle_deg, part.length_mm,
                      part.angle_deg, part.height_mm, spacers)
    saddle = stock_saddle(size, Fitted(0, 0, 0, REFERENCE_SADDLE_HEIGHT_MM), settings)
    sx = saddle.sx_bicycle if saddle is not None else None
    post = size.seatpost
    ratio = size.stack_mm / size.reach_mm if None not in (size.stack_mm, size.reach_mm) else None

    drawing = None
    if h is not None:
        d = build(size, Setup(part, spacers, h[0], h[1], 0, 0), saddle,
                  Fitted(h[0], h[1], sx if sx is not None else 0, REFERENCE_SADDLE_HEIGHT_MM))
        keep = lambda cls: cls not in ("fitted", "mark") and (sx is not None or cls not in ("saddle", "post"))
        r = lambda *v: [round(x, 1) if isinstance(x, float) else x for x in v]
        drawing = {"lines": [r(*ln) for ln in d.lines if keep(ln[4])],
                   "circles": [r(*c) for c in d.circles if keep(c[3])]}
    return {
        "geo": {
            "stack": _mm(size.stack_mm), "reach": _mm(size.reach_mm), "ratio": None if ratio is None else round(ratio, 2),
            "hta": _mm(size.head_tube_angle_deg), "sta": _mm(size.seat_tube_angle_deg),
            "stl": _mm(size.seat_tube_length_mm), "htl": _mm(size.head_tube_length_mm),
            "cs": _mm(size.chainstay_mm), "wb": _mm(size.wheelbase_mm), "bbd": _mm(size.bb_drop_mm),
            "stem": None if part is None else _mm(part.length_mm),
            "hx": None if h is None else _mm(h[0]), "hy": None if h is None else _mm(h[1]),
            "setback": None if post is None or post.kind == "mast" else _mm(post.offset_mm),
        },
        "drawing": drawing,
    }


def compare_data(sizes, settings):
    """{compare: True, mode: "stock", setups: [{id, brand, name, family, size, geo, drawing}]} for the
    Geometry page, in the order given. The drawing script reads it the way it reads plot_data."""
    setups = []
    for n, size in enumerate(sizes, start=1):
        brand, name = brand_and_model(size)
        setups.append({"id": n, "brand": brand, "name": name, "family": size.family or size.model,
                       "size": size.size, **compare_setup(size, settings)})
    return {"compare": True, "mode": "stock", "setups": setups}
