# File: routes/assumptions.py
# Purpose: The Assumptions page: every estimated, assumed or doubted number, and a way to
#          correct it. Changes are POST only, with the token from routes/security.py.

from flask import Blueprint, flash, redirect, render_template, request, url_for

from bikefit import assumptions as A
from bikefit import components as C
from bikefit.db import get_connection
from routes import security

bp = Blueprint("assumptions", __name__)


ORDER = ["default_spacer_mm", "default_stem_clamp_mm", "default_stem_angle_deg", "default_headset_cover_mm",
         "default_seatpost_offset_mm", "default_seatpost_min_insertion_mm"]
SECTIONS = (("Handlebar", ORDER[:4]), ("Seatpost", ORDER[4:]))


ORDER = ["default_spacer_mm", "default_stem_clamp_mm", "default_stem_angle_deg", "default_headset_cover_mm",
         "default_seatpost_offset_mm", "default_seatpost_min_insertion_mm"]
SECTIONS = (("Handlebar", ORDER[:4]), ("Seatpost", ORDER[4:]))
LIMIT_SECTIONS = (("Either direction", ["limit_tol_hy_mm", "limit_tol_hx_mm", "limit_tol_sx_mm", "limit_tol_sy_mm"]),
                  ("Ranges", ["limit_stem_min_mm", "limit_stem_max_mm", "limit_spacer_step_mm"]))


def render_page(section="assumptions", errors=None, entered=None, status=200):
    common = dict(loop_id=lambda it: A.anchor_id(it)[2:], errors=errors or {}, entered=entered or {}, csrf=security.token())
    with get_connection() as conn:
        if section == "components":
            comps = C.load_components(conn)
        else:
            items = A.load_items(conn)
    if section == "components":
        panels = [(t, label, sorted((c for c in comps if c.kind == k), key=lambda c: (c.brand, c.model))) for t, k, label in C.KINDS]
        return render_template("components.html", panels=panels, brands=sorted({c.brand for c in comps}), **common), status
    by_field = {i.field: i for i in items if i.group == "defaults"}
    sections = [(t, [by_field[f] for f in fs if f in by_field]) for t, fs in SECTIONS]
    by_field = {i.field: i for i in items if i.group == "limits"}
    limits = [(t, [by_field[f] for f in fs if f in by_field]) for t, fs in LIMIT_SECTIONS]
    return render_template("defaults.html", sections=sections, limits=[x for x in limits if x[1]], **common), status


def back_to(item):
    nxt = request.form.get("next", "")
    if item.page == "components" and nxt.startswith("/") and not nxt.startswith("//"):
        from routes.parts import with_args
        return redirect(with_args(nxt, open=C.anchor(item.table, item.key.split("|")[1], item.owner)))
    if item.page == "components":
        return redirect(url_for("assumptions.components_page") + "#" + C.anchor(item.table, item.key.split("|")[1], item.owner))
    return redirect(url_for("assumptions.page") + "#" + A.anchor_id(item))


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


@bp.get("/components")
def components_page():
    return render_page("components")


@bp.get("/brands")
@bp.get("/inputs")
def old_pages():
    return redirect(url_for("assumptions.components_page"), 301)


@bp.post("/assumptions/save")
def save():
    security.check()
    key = request.form.get("key", "")
    try:
        with get_connection() as conn:
            item, _ = A.save(conn, key, request.form.get("value"), request.form.get("status"),
                             request.form.get("note"))
    except A.Invalid as e:
        nxt = request.form.get("next", "")
        if nxt.startswith("/") and not nxt.startswith("//"):          # from the pop-up: say it on the page
            from routes.parts import with_args
            flash(str(e))
            return redirect(with_args(nxt, open=C.anchor(key.split("|")[0], key.split("|")[1], key.split("|")[2])))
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
