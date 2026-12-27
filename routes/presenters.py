# File: routes/presenters.py
# Purpose: Turn calculation results into what the dashboard shows: one tile for each
#          matching size, in database order, saying what to change and what stays as
#          it ships. The plotted points come from bikefit/plot.py, not from here.

from bikefit.calc import all_setups
from bikefit.plot import brand_and_model
from routes.filters import fmt_mm, fmt_signed

STOCK = "Stock"


def segments(options, was, now):
    """A segmented bar over the sorted options (all the lengths or spacer heights allowed).

    Segment i is filled when options[i] <= now; those between now and was (when the
    value goes down) are marked 'removed'. Returns None when nothing to draw.
    """
    if not options or len(options) < 2:
        return None
    options = sorted(options)
    at = lambda v: sum(1 for o in options if o <= v + 1e-9)
    kept, shown = (at(now), at(was) if was is not None else at(now))
    out = []
    for i in range(len(options)):
        if i < min(kept, shown):
            out.append("kept")
        elif i < kept:
            out.append("added")
        elif i < shown:
            out.append("removed")
        else:
            out.append("empty")
    return out


def spec_rows(r):
    """The main changes of one matching size: [{label, value, stock, bar}]."""
    b = r.handlebar.best
    sd = r.saddle
    by_kind = {a.kind: a for a in r.adjustments}

    def arrow(a):
        if a.from_value is None:
            return f"{fmt_mm(a.to_value)} mm"
        return f"{fmt_mm(a.from_value)} → {fmt_mm(a.to_value)} mm"

    def change(kind, label, options):
        a = by_kind.get(kind)
        was = a.from_value if a else None
        now = a.to_value if a else None
        return {"label": label, "value": arrow(a) if a else STOCK, "stock": a is None,
                "bar": (segments(options, was, now) if a else None)}

    part_kind = "stem_length" if b.part.kind == "stem" else "cockpit_length"
    rows = [
        change("spacers", "Spacers", r.handlebar.spacers),
        change(part_kind, b.part.kind.capitalize(), r.handlebar.lengths),
    ]
    a = by_kind.get("saddle_position")
    rows.append({"label": "Saddle", "stock": a is None, "bar": None,
                 "value": STOCK if a is None else
                 f"{a.amount_mm:.0f} mm {'back' if a.action == 'move_back' else 'forward'}"})
    a = by_kind.get("seatpost")
    if a is not None:
        rows.append({"label": "Seatpost", "stock": False, "bar": None,
                     "value": ("Replace" if not (sd and sd.post) else sd.post.model if sd.post.kind == "mast"
                                  else f"{sd.post.model}, setback {fmt_mm(a.to_value)} mm")})
    return rows


def tile(r, n):
    """One tile: a matching size of a frame."""
    b = r.handlebar.best
    brand, model = brand_and_model(r.size)
    details = [
        f"{b.part.kind.capitalize()} {b.part.model} {fmt_mm(b.part.length_mm)} mm, spacers {fmt_mm(b.spacers_mm)} mm",
        f"Bicycle H: Hx {b.hx:.1f}, Hy {b.hy:.1f}",
        f"From the fit: Hx {fmt_signed(b.gap_hx)}, Hy {fmt_signed(b.gap_hy)} mm",
    ]
    if r.saddle is not None and r.saddle.rail_height_mm is not None:
        lo, hi = r.saddle.rail_range
        details.append(f"Saddle rails at {r.saddle.rail_height_mm:.0f} mm, {r.saddle.post.model} reaches {lo:.0f} to {hi:.0f} mm")
    if r.saddle is not None and r.saddle.insertion_mm is not None:
        details.append(f"Seatpost in {r.saddle.insertion_mm:.0f} mm, {r.saddle.extension_mm:.0f} mm showing")
    return {"n": n, "brand": brand, "family": r.size.family or r.size.model, "type": r.size.type, "model": model, "size": r.size.size,
            "rows": spec_rows(r), "details": details}


def tiles(results):
    """One tile for each matching size, in the order the results come in, numbered from 1.
    The numbers are the ids in bikefit.plot.plot_data (same order, same filter)."""
    matches = [r for r in results if r.match]
    return [tile(r, i) for i, r in enumerate(matches, 1)]


def _identity(r):
    brand, model = brand_and_model(r.size)
    return {"brand": brand, "family": r.size.family or r.size.model, "type": r.size.type, "model": model, "size": r.size.size}


def _saddle_rows(sd, rail_limit):
    """The saddle problems in a few words each: [(label, short, long)]."""
    rows = []
    if sd.rail_height_mm is not None and sd.rail_range:                      # seat mast cap
        lo, hi = sd.rail_range
        if sd.rail_height_mm < lo:
            rows.append(("Saddle", f"{lo - sd.rail_height_mm:.0f} mm low"))
        elif sd.rail_height_mm > hi:
            rows.append(("Saddle", f"{sd.rail_height_mm - hi:.0f} mm high"))
    if sd.insertion_mm is not None and sd.insertion_range:
        lo, hi = sd.insertion_range
        if sd.insertion_mm < lo:
            rows.append(("Seatpost", f"{lo - sd.insertion_mm:.0f} mm short"))
        elif sd.insertion_mm > hi:
            rows.append(("Seatpost", f"{sd.insertion_mm - hi:.0f} mm long"))
    if sd.rail_shift_mm is not None and abs(sd.rail_shift_mm) > rail_limit:
        way = "back" if sd.rail_shift_mm > 0 else "forward"
        rows.append(("Setback", f"{abs(sd.rail_shift_mm) - rail_limit:.0f} mm {'forward' if way == 'back' else 'back'}"))
    return rows


def miss_tile(r, fitted, settings, n=None):
    """One size that does not match, and why, in a few words: "Bar 79 mm low", "Reach 32 mm too
    short", "Seatpost 38 mm short", each with a bar over the lengths or spacers allowed, filled as
    far as it got, and the longer explanation as the hover text. kind is "miss" (it can be calculated
    and it doesn't fit) or "unknown" (a number is missing, so nobody can say yet). n is the number
    on the plot, when it has a point there."""
    t = {**_identity(r), "n": n}
    if r.cannot_calculate:
        return {**t, "kind": "unknown", "rows": [], "why": r.cannot_calculate[:1].upper() + r.cannot_calculate[1:]}
    hb, sd = r.handlebar, r.saddle
    rows = []
    if not hb.ok:
        tol_x, tol_y = settings.tol_hx, settings.tol_hy
        setups = all_setups(r.size, fitted, settings)
        ax = min(setups, key=lambda s: abs(s.gap_hx))
        ay = min(setups, key=lambda s: abs(s.gap_hy))
        part = hb.best.part.kind.capitalize()
        if abs(ay.gap_hy) > tol_y:
            low = ay.gap_hy < 0
            rows.append({"label": "Bar", "stock": False, "bar": segments(hb.spacers, None, ay.spacers_mm),
                         "value": f"{abs(ay.gap_hy):.0f} mm {'low' if low else 'high'}",
                         "title": f"{'Most' if low else 'Fewest'} spacers ({fmt_mm(ay.spacers_mm)} mm) and still too {'low' if low else 'high'}"})
        if abs(ax.gap_hx) > tol_x:
            short = ax.gap_hx < 0
            rows.append({"label": "Reach", "stock": False, "bar": segments(hb.lengths, None, ax.part.length_mm),
                         "value": f"{abs(ax.gap_hx):.0f} mm {'short' if short else 'long'}",
                         "title": f"{'Longest' if short else 'Shortest'} {part.lower()} ({fmt_mm(ax.part.length_mm)} mm) and still too {'short' if short else 'long'}"})
        if not rows:
            # Each is reachable alone but not together: say how far off the closest setup is, the one
            # drawn when the tile is ticked, with a decimal where whole numbers would hide the miss.
            b = hb.best
            def off(gap, tol, minus, plus):
                v = abs(gap)
                txt = f"{v:.1f}" if v > tol and round(v) <= tol else f"{v:.0f}"
                return f"{txt} mm {minus if gap < 0 else plus}"
            parts = [off(b.gap_hx, tol_x, "short", "long"), off(b.gap_hy, tol_y, "low", "high")]
            rows.append({"label": "Bar", "stock": False, "bar": None, "value": ", ".join(parts),
                         "title": (f"Reach and height can each be met alone, but not together. The closest setup "
                                   f"({part.lower()} {fmt_mm(b.part.length_mm)} mm, spacers {fmt_mm(b.spacers_mm)} mm) "
                                   f"is {abs(b.gap_hx):.1f} mm {'short' if b.gap_hx < 0 else 'long'} and "
                                   f"{abs(b.gap_hy):.1f} mm {'low' if b.gap_hy < 0 else 'high'}.")})
    if sd is not None and not sd.ok:
        long_text = "; ".join(x[:1].upper() + x[1:] for x in sd.reasons)
        found = _saddle_rows(sd, settings.saddle_rail_range_mm)
        if sd.needs_measuring and not rows:
            return {**t, "kind": "unknown", "rows": [], "why": long_text}
        for label, short in found or [("Saddle", "out of reach")]:
            rows.append({"label": label, "stock": False, "bar": None, "value": short, "title": long_text})
    return {**t, "kind": "miss", "rows": rows, "why": ""}


def misses(results, fitted, settings):
    """The sizes that do not match, in database order: those that can be judged first, then those
    that can't be yet. A size that can be calculated gets the number its point has on the plot
    (the matches come first, so these follow them)."""
    n = sum(1 for r in results if r.match)
    out = []
    for r in results:
        if r.match:
            continue
        has_point = r.handlebar is not None
        if has_point:
            n += 1
        out.append(miss_tile(r, fitted, settings, n if has_point else None))
    return sorted(out, key=lambda m: m["kind"] == "unknown")
