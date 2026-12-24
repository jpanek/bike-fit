# File: routes/filters.py
# Purpose: Small helpers for showing numbers.

def fmt_mm(v):
    return f"{v:g}"


def fmt_signed(v):
    return f"{round(v, 1) + 0.0:+.1f}"


def register_filters(app):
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
