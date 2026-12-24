# File: routes/presenters.py
# Purpose: Turn calculation results into what the results page shows: only the
#          frames with a match, each with its matching sizes and plain-word changes.

from routes.filters import fmt_mm, fmt_signed


def sentence(text):
    return text[:1].upper() + text[1:]


def size_view(r):
    b = r.handlebar.best
    return {
        "size": r.size.size,
        "changes": [sentence(a.text) for a in r.adjustments],
        "setup": f"{b.part.kind.capitalize()} {b.part.model} {fmt_mm(b.part.length_mm)} mm, "
                 f"spacers {fmt_mm(b.spacers_mm)} mm",
        "bicycle": f"Bicycle H {b.hx:.1f} / {b.hy:.1f} · off the fit by "
                   f"{fmt_signed(b.gap_hx)} / {fmt_signed(b.gap_hy)} mm",
    }


def matching_frames(results):
    """[{name, n, sizes}] for frames with at least one matching size, in database order."""
    frames = {}
    for r in results:
        if r.match:
            frames.setdefault(r.size.frame, []).append(size_view(r))
    return [{"name": name, "n": i, "sizes": sizes}
            for i, (name, sizes) in enumerate(frames.items(), 1)]
