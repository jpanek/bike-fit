# File: routes/filters.py
# Purpose: Small helpers for showing numbers in the templates.

def register_filters(app):
    @app.template_filter("mm")
    def mm(v):
        return f"{v:g}"

    @app.template_filter("signed")
    def signed(v):
        return f"{round(v, 1) + 0.0:+.1f}"
