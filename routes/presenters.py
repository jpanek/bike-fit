# File: routes/presenters.py
# Purpose: Turn calculation results into what the results page shows: only the
#          frames with a match, each with its matching sizes and short change rows.

from routes.filters import fmt_mm, fmt_signed

# Bootstrap Icons name per kind of change.
ICONS = {"spacers": "layers", "cockpit_length": "arrow-left-right", "stem_length": "arrow-left-right",
         "saddle_position": "arrow-bar-right", "seatpost": "arrow-repeat",
         "saddle_height": "arrows-vertical", "none": "check2-circle"}


def change_row(a, saddle):
    """One change as {icon, label, value}."""
    def arrow(unit="mm"):
        if a.from_value is None:
            return f"{fmt_mm(a.to_value)} {unit}"
        return f"{fmt_mm(a.from_value)} → {fmt_mm(a.to_value)} {unit}"

    if a.kind == "spacers":
        label, value = "Spacers", arrow()
    elif a.kind == "cockpit_length":
        label, value = "Cockpit", arrow()
    elif a.kind == "stem_length":
        label, value = "Stem", arrow()
    elif a.kind == "saddle_position":
        label = "Saddle"
        value = f"{a.amount_mm:.0f} mm {'back' if a.action == 'move_back' else 'forward'}"
    elif a.kind == "seatpost":
        label = "Seatpost"
        value = f"{saddle.post.model}, setback {fmt_mm(a.to_value)} mm" if saddle and saddle.post else "replace"
    elif a.kind == "saddle_height":
        label = "Saddle height"
        value = f"post {a.to_value:.0f} mm in"
        if saddle and saddle.extension_mm is not None:
            value += f", {saddle.extension_mm:.0f} mm showing"
    else:
        label, value = "No changes", "as it ships"
    return {"icon": ICONS.get(a.kind, "dot"), "label": label, "value": value}


def size_view(r):
    b = r.handlebar.best
    return {
        "size": r.size.size,
        "rows": [change_row(a, r.saddle) for a in r.adjustments],
        "setup": f"{b.part.kind.capitalize()} {b.part.model} {fmt_mm(b.part.length_mm)} mm, "
                 f"spacers {fmt_mm(b.spacers_mm)} mm",
        "bicycle": f"Hx {b.hx:.1f}, Hy {b.hy:.1f}",
        "gap": f"Hx {fmt_signed(b.gap_hx)}, Hy {fmt_signed(b.gap_hy)} mm",
    }


def matching_frames(results):
    """[{brand, model, n, sizes}] for frames with a matching size, in database order."""
    frames = {}
    for r in results:
        if r.match:
            frames.setdefault(r.size.frame, []).append(size_view(r))
    out = []
    for i, (name, sizes) in enumerate(frames.items(), 1):
        brand, _, model = name.partition(" ")
        out.append({"brand": brand, "model": model, "n": i, "sizes": sizes})
    return out
