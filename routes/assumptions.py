# File: routes/assumptions.py
# Purpose: The Assumptions page: every estimated, assumed or doubted number, and a way to
#          correct it. Changes are POST only, with the token from routes/security.py.

from flask import Blueprint, flash, jsonify, redirect, render_template, request, url_for

from bikefit import assumptions as A
from bikefit.db import get_connection
from routes import security

bp = Blueprint("assumptions", __name__)


def render_page(errors=None, entered=None, status=200):
    with get_connection() as conn:
        items = A.load_items(conn)
    parts = {}
    for it in items:
        if it.group == "part":
            parts.setdefault(it.part, []).append(it)
    groups = {"part": parts,
              "defaults": [i for i in items if i.group == "defaults"],
              "needs": [i for i in items if i.group == "needs"],
              "spacers": [i for i in items if i.group == "spacers"],
              "doubted": [i for i in items if i.group == "doubted"]}
    import re
    return render_template("assumptions.html", loop_id=lambda it: re.sub(r"[^a-z0-9]+", "-", it.key.lower()).strip("-"), groups=groups, errors=errors or {}, entered=entered or {},
                           csrf=security.token()), status


@bp.get("/assumptions")
def page():
    return render_page()


@bp.post("/assumptions/save")
def save():
    security.check()
    key = request.form.get("key", "")
    try:
        with get_connection() as conn:
            item, _ = A.save(conn, key, request.form.get("value"), request.form.get("status"),
                             request.form.get("note"))
    except A.Invalid as e:
        return render_page({key: str(e)}, {key: request.form}, 400)
    flash(f"Saved {item.info['label'].lower()} of {item.part}. It counts for every fit now.")
    return redirect(url_for("assumptions.page"))


@bp.post("/assumptions/undo")
def undo():
    security.check()
    try:
        with get_connection() as conn:
            item = A.undo(conn, request.form.get("key", ""))
    except A.Invalid as e:
        return render_page({request.form.get("key", ""): str(e)}, {}, 400)
    flash(f"Went back to the original {item.info['label'].lower()} of {item.part}.")
    return redirect(url_for("assumptions.page"))


@bp.post("/assumptions/preview")
def preview():
    security.check()
    try:
        with get_connection() as conn:
            lines = A.preview(conn, request.form.get("key", ""), request.form.get("value"))
    except A.Invalid as e:
        return jsonify(error=str(e), lines=[])
    return jsonify(error=None, lines=lines)
