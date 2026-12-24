# File: routes/filters.py
# Purpose: Small helpers for showing numbers.

def fmt_mm(v):
    return f"{v:g}"


def fmt_signed(v):
    return f"{round(v, 1) + 0.0:+.1f}"


def gap_words(dh):
    """How far a handlebar point is from the fit, in words: '1 mm back, 3 mm up'.
    dh is [forward, up] in mm. Whole mm; an axis that rounds to 0 is left out."""
    if dh is None:
        return "–"
    parts = []
    for v, plus, minus in ((dh[0], "forward", "back"), (dh[1], "up", "down")):
        n = round(abs(v))
        if n:
            parts.append(f"{n} mm {plus if v > 0 else minus}")
    return ", ".join(parts) if parts else "spot on"


def register_filters(app):
    app.add_template_filter(gap_words, "gap_words")
    app.add_template_filter(fmt_mm, "mm")
    app.add_template_filter(fmt_signed, "signed")


def register_static_version(app):
    """static_url('css/app.css') adds ?v=<file time>, so an edited file is never served from the browser's cache."""
    import os
    from flask import url_for

    @app.context_processor
    def helpers():
        def static_url(filename):
            try:
                v = int(os.path.getmtime(os.path.join(app.static_folder, filename)))
            except OSError:
                v = 0
            return url_for("static", filename=filename, v=v)
        return {"static_url": static_url}
