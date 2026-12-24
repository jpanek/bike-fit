# File: routes/presenters.py
# Purpose: Turn calculation results into what the results page shows: only the
#          frames with a match, each with its matching sizes and a spec sheet
#          saying what to change and what stays as it ships.

from bikefit.drawing import build, to_svg
from routes.filters import fmt_mm, fmt_signed

STOCK = "Stock"


def spec_rows(r):
    """The spec sheet of one matching size: [{label, value, stock}]."""
    b = r.handlebar.best
    sd = r.saddle
    by_kind = {a.kind: a for a in r.adjustments}

    def bar(a, lo, hi):
        """Where the stock value (was) and the new value (now) sit between lo and hi, in per cent."""
        if a is None or a.from_value is None or hi <= lo:
            return None
        pct = lambda v: round(max(0, min(100, (v - lo) / (hi - lo) * 100)), 1)
        return {"was": pct(a.from_value), "now": pct(a.to_value)}

    def change(kind, label, text, bar_range=None):
        a = by_kind.get(kind)
        return {"label": label, "value": text(a) if a else STOCK, "stock": a is None,
                "bar": bar(a, *bar_range) if bar_range else None}

    def arrow(a):
        if a.from_value is None:
            return f"{fmt_mm(a.to_value)} mm"
        return f"{fmt_mm(a.from_value)} → {fmt_mm(a.to_value)} mm"

    part_kind = "stem_length" if b.part.kind == "stem" else "cockpit_length"
    rows = [
        change("spacers", "Spacers", arrow, (0, max(r.handlebar.spacers))),
        change(part_kind, b.part.kind.capitalize(), arrow, (min(r.handlebar.lengths), max(r.handlebar.lengths))),
        change("saddle_position", "Saddle",
               lambda a: f"{a.amount_mm:.0f} mm {'back' if a.action == 'move_back' else 'forward'}"),
        change("seatpost", "Seatpost",
               lambda a: f"{sd.post.model}, setback {fmt_mm(a.to_value)} mm" if sd and sd.post else "Replace"),
    ]
    if sd is not None and sd.insertion_mm is not None:
        rows.append({"label": "Saddle height", "value": f"Post in {sd.insertion_mm:.0f} mm",
                     "stock": False, "bar": None})
    return rows


def size_view(r, fitted):
    b = r.handlebar.best
    return {
        "size": r.size.size,
        "svg": to_svg(build(r.size, b, r.saddle, fitted)),
        "rows": spec_rows(r),
        "setup": f"{b.part.kind.capitalize()} {b.part.model} {fmt_mm(b.part.length_mm)} mm, "
                 f"spacers {fmt_mm(b.spacers_mm)} mm",
        "bicycle": f"Hx {b.hx:.1f}, Hy {b.hy:.1f}",
        "gap": f"Hx {fmt_signed(b.gap_hx)}, Hy {fmt_signed(b.gap_hy)} mm",
    }


def matching_frames(results, fitted):
    """[{brand, model, n, sizes}] for frames with a matching size, in database order."""
    frames = {}
    for r in results:
        if r.match:
            frames.setdefault(r.size.frame, []).append(size_view(r, fitted))
    out = []
    for i, (name, sizes) in enumerate(frames.items(), 1):
        brand, _, model = name.partition(" ")
        out.append({"brand": brand, "model": model, "n": i, "sizes": sizes})
    return out
