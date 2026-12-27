# File: routes/parts.py
# Purpose: The Compatibility page, the pop-up of a part (opened from Components and from
#          Compatibility) and the form that records "fits" or "does not fit". Changes are POST only,
#          with the token from routes/security.py.

from urllib.parse import urlsplit, urlunsplit, parse_qsl, urlencode

from flask import Blueprint, abort, flash, redirect, render_template, request, url_for

from bikefit import assumptions as A
from bikefit import compat as K
from bikefit import components as C
from bikefit.db import get_connection
from routes import security

bp = Blueprint("parts", __name__)

ANSWERS = ("stock", "compatible", "optional", "incompatible", "unknown")


def safe_next(value):
    """Where to go back to: a path on this site, else the Components page."""
    if value and value.startswith("/") and not value.startswith("//") and "\\" not in value:
        return value
    return url_for("assumptions.components_page")


def with_args(path, **args):
    """The path with these query arguments set (and no pop-up arguments left over)."""
    parts = urlsplit(path)
    query = [(k, v) for k, v in parse_qsl(parts.query) if k not in ("open", "focus") and k not in args]
    query += [(k, v) for k, v in args.items() if v not in (None, "")]
    return urlunsplit(("", "", parts.path, urlencode(query), ""))


def _row(part, frame, answer):
    status = answer.status if answer else "unknown"
    return {"part": part, "frame": frame, "status": status, "label": answer.label if answer else K.LABEL[status],
            "note": answer.note if answer else "", "rank": K.RANK[status]}


@bp.get("/compatibility")
def page():
    by = "part" if request.args.get("by") == "part" else "frame"
    with get_connection() as conn:
        frames, parts, answers = K.load_frames(conn), K.load_parts(conn), K.load_answers(conn)
    if not frames or not parts:
        return render_template("compat.html", by=by, frames=frames, parts=parts, rows=[], pick=None, brands=[], kinds=[])
    if by == "frame":
        pick = next((f for f in frames if str(f.id) == request.args.get("frame")), frames[0])
        rows = [_row(p, pick, answers.get((pick.id, p.anchor))) for p in parts]
        rows.sort(key=lambda r: (r["rank"], K.TABLES.index(r["part"].table), r["part"].brand, r["part"].model))
        brands = sorted({r["part"].brand for r in rows})
    else:
        pick = next((p for p in parts if p.anchor == request.args.get("part")), parts[0])
        rows = [_row(pick, f, answers.get((f.id, pick.anchor))) for f in frames]
        rows.sort(key=lambda r: (r["rank"], r["frame"].brand, r["frame"].name))
        brands = sorted({r["frame"].brand for r in rows})
    kinds = [(t, K.KIND_LABEL[t]) for t in K.TABLES]
    return render_template("compat.html", by=by, frames=frames, parts=parts, rows=rows, pick=pick, brands=brands,
                           kinds=kinds, labels=K.LABEL, order=("stock", "compatible", "optional", "incompatible", "unknown"),
                           kind_label=K.KIND_LABEL)


def _find_part(conn, anchor):
    for p in K.load_parts(conn):
        if p.anchor == anchor:
            return p
    return None


@bp.get("/components/<anchor>/popup")
def popup(anchor):
    focus = request.args.get("focus", type=int)
    next_url = safe_next(request.args.get("next"))
    with get_connection() as conn:
        part = _find_part(conn, anchor)
        if part is None:
            abort(404)
        comp = next((c for c in C.load_components(conn) if c.anchor == anchor), None)
        frames, answers, source = K.load_frames(conn), K.load_answers(conn), K.source_url(conn, part)
    if comp is None:
        abort(404)
    given = [(f, answers[(f.id, anchor)]) for f in frames if (f.id, anchor) in answers]
    given.sort(key=lambda fa: (K.RANK[fa[1].status], fa[0].label))
    open_frames = [f for f in frames if (f.id, anchor) not in answers or answers[(f.id, anchor)].editable]
    return render_template("_popup.html", c=comp, part=part, given=given, open_frames=open_frames, focus=focus,
                           source=source, next_url=next_url, csrf=security.token(), errors={}, entered={},
                           loop_id=lambda it: A.anchor_id(it)[2:])


@bp.post("/compatibility/answer")
def answer():
    security.check()
    anchor = request.form.get("part", "")
    next_url = safe_next(request.form.get("next"))
    try:
        frame_id = int(request.form.get("frame", ""))
    except ValueError:
        frame_id = None
    try:
        with get_connection() as conn:
            part = _find_part(conn, anchor)
            if part is None or frame_id is None:
                raise K.Refused("Choose a frame.")
            K.set_answer(conn, part, frame_id, request.form.get("status", ""), request.form.get("note"))
    except K.Refused as e:
        flash(str(e))
    return redirect(with_args(next_url, open=anchor, focus=frame_id))
