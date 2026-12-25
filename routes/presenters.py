# File: routes/presenters.py
# Purpose: Turn calculation results into what the dashboard shows: one tile for each
#          matching size, in database order, saying what to change and what stays as
#          it ships. The plotted points come from bikefit/plot.py, not from here.

from bikefit.calc import all_setups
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
    brand, _, model = r.size.frame.partition(" ")
    brand = r.size.brand or brand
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
    return {"n": n, "brand": brand, "family": r.size.family or r.size.model, "model": model, "size": r.size.size,
            "rows": spec_rows(r), "details": details}


def tiles(results):
    """One tile for each matching size, in the order the results come in, numbered from 1.
    The numbers are the ids in bikefit.plot.plot_data (same order, same filter)."""
    matches = [r for r in results if r.match]
    return [tile(r, i) for i, r in enumerate(matches, 1)]


def _identity(r):
    brand, _, model = r.size.frame.partition(" ")
    return {"brand": r.size.brand or brand, "family": r.size.family or r.size.model, "model": model, "size": r.size.size}


def miss_tile(r, fitted, settings):
    """One size that does not match, and why, drawn like the changes on a matching tile:
    a bar over the lengths or spacers allowed, filled as far as it got before running out.
    kind is "miss" (it can be calculated and it doesn't fit) or "unknown" (a number is missing,
    so nobody can say yet)."""
    t = _identity(r)
    if r.cannot_calculate:
        return {**t, "kind": "unknown", "rows": [], "why": r.cannot_calculate[:1].upper() + r.cannot_calculate[1:]}
    hb, sd = r.handlebar, r.saddle
    rows = []
    if not hb.ok:
        tol = settings.tolerance_mm
        setups = all_setups(r.size, fitted, settings)
        ax = min(setups, key=lambda s: abs(s.gap_hx))
        ay = min(setups, key=lambda s: abs(s.gap_hy))
        part = hb.best.part.kind.capitalize()
        if abs(ay.gap_hy) > tol:
            low = ay.gap_hy < 0
            rows.append({"label": "Bar height", "stock": False, "bar": segments(hb.spacers, None, ay.spacers_mm),
                         "value": f"{abs(ay.gap_hy):.0f} mm too {'low' if low else 'high'}, "
                                  f"{'most' if low else 'fewest'} spacers ({fmt_mm(ay.spacers_mm)} mm)"})
        if abs(ax.gap_hx) > tol:
            short = ax.gap_hx < 0
            rows.append({"label": "Reach", "stock": False, "bar": segments(hb.lengths, None, ax.part.length_mm),
                         "value": f"{abs(ax.gap_hx):.0f} mm too {'short' if short else 'long'}, "
                                  f"{'longest' if short else 'shortest'} {part.lower()} ({fmt_mm(ax.part.length_mm)} mm)"})
        if not rows:
            rows.append({"label": "Reach and height", "stock": False, "bar": None,
                         "value": "each fits alone, never both at once"})
    if sd is not None and not sd.ok:
        text = sd.reasons[0] if sd.reasons else "the saddle can't be placed"
        if sd.needs_measuring:
            if not rows:                       # nothing else is wrong: it can't be judged yet
                return {**t, "kind": "unknown", "rows": [], "why": text[:1].upper() + text[1:]}
            text = "Seatpost still needs measuring"
        rows.append({"label": "Saddle", "stock": False, "bar": None, "value": text[:1].upper() + text[1:]})
    return {**t, "kind": "miss", "rows": rows, "why": ""}


def misses(results, fitted, settings):
    """The sizes that do not match, in database order: those that can be judged first, then those
    that can't be yet."""
    out = [miss_tile(r, fitted, settings) for r in results if not r.match]
    return sorted(out, key=lambda m: m["kind"] == "unknown")
