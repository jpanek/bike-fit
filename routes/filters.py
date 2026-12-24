# File: routes/filters.py
# Purpose: Small helpers for showing numbers.

def fmt_mm(v):
    return f"{v:g}"


def fmt_signed(v):
    return f"{round(v, 1) + 0.0:+.1f}"


def register_filters(app):
    app.add_template_filter(fmt_mm, "mm")
    app.add_template_filter(fmt_signed, "signed")
