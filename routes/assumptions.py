# File: routes/assumptions.py
# Purpose: The Assumptions page: every estimated, assumed or doubted number, and a way to
#          correct it. Changes are POST only, with the token from routes/security.py.

from flask import Blueprint, flash, jsonify, redirect, render_template, request, url_for

from bikefit import assumptions as A
from bikefit.db import get_connection
from routes import security

bp = Blueprint("assumptions", __name__)


def _brand_groups(items):
    """{brand: {owner: [items]}} in brand order; the general default rules are kept apart."""
    brands = {}
    for it in sorted(items, key=lambda i: (i.brand, i.part)):
        brands.setdefault(it.brand, {}).setdefault(it.part, []).append(it)
    return brands


def render_page(section="assumptions", errors=None, entered=None, status=200):
    with get_connection() as conn:
        items = A.load_items(conn)
    inputs = [i for i in items if i.page == "inputs"]
    assumptions = [i for i in items if i.page == "assumptions"]
    shown = inputs if section == "inputs" else [i for i in assumptions if i.group != "defaults"]
    return render_template(
        "assumptions.html", section=section, defaults=[i for i in assumptions if i.group == "defaults"],
        brands=_brand_groups(shown), n_inputs=sum(1 for i in inputs if i.status == "needs"),
        n_assumptions=len(assumptions), n_all_inputs=len(inputs),
        loop_id=lambda it: A.anchor_id(it)[2:], errors=errors or {}, entered=entered or {},
        csrf=security.token()), status


def back_to(item):
    return redirect(url_for("assumptions.inputs_page" if item.page == "inputs" else "assumptions.page") + "#" + A.anchor_id(item))


def _section_of(key):
    """The page an item lives on (to show a problem next to it)."""
    try:
        with get_connection() as conn:
            return A.find(conn, key).page
    except A.Invalid:
        return "assumptions"


@bp.get("/assumptions")
def page():
    return render_page("assumptions")


@bp.get("/inputs")
def inputs_page():
    return render_page("inputs")


@bp.post("/assumptions/save")
def save():
    security.check()
    key = request.form.get("key", "")
    try:
        with get_connection() as conn:
            item, _ = A.save(conn, key, request.form.get("value"), request.form.get("status"),
                             request.form.get("note"))
    except A.Invalid as e:
        return render_page(_section_of(key), {key: str(e)}, {key: request.form}, 400)
    flash(f"Saved {item.info['label'].lower()} of {item.part}. It counts for every fit now.")
    return back_to(item)


@bp.post("/assumptions/undo")
def undo():
    security.check()
    try:
        with get_connection() as conn:
            item = A.undo(conn, request.form.get("key", ""))
    except A.Invalid as e:
        key = request.form.get("key", "")
        return render_page(_section_of(key), {key: str(e)}, {}, 400)
    flash(f"Went back to the original {item.info['label'].lower()} of {item.part}.")
    return back_to(item)


@bp.post("/assumptions/preview")
def preview():
    security.check()
    try:
        with get_connection() as conn:
            lines = A.preview(conn, request.form.get("key", ""), request.form.get("value"))
    except A.Invalid as e:
        return jsonify(error=str(e), lines=[])
    return jsonify(error=None, lines=lines)
