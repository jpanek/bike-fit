# File: bikefit/data.py
# Purpose: Read the bikes from the database into the plain objects that
#          calc.py works with. Read-only. Used by the terminal program and
#          reusable by a web app: load_sizes(conn) with any psycopg connection.

import dataclasses
import types

from bikefit.allowed import ALLOWS, load_rules
from bikefit.calc import Part, Seatpost, SizeData, resolve_part, resolve_post, spacer_limits
from bikefit.settings import DEFAULTS


def load_defaults(conn):
    """The default rules for missing data in use: {'spacer_mm', 'stem_angle_deg'}. The database
    (rule_defaults, editable on the Assumptions page) wins; the built-in values are the fallback."""
    out = {"spacer_mm": DEFAULTS.default_max_spacer_mm, "stem_angle_deg": DEFAULTS.default_stem_angle_deg,
           "stem_clamp_mm": DEFAULTS.default_stem_clamp_mm, "headset_cover_mm": DEFAULTS.default_headset_cover_mm,
           "seatpost_offset_mm": DEFAULTS.default_seatpost_offset_mm,
           "seatpost_min_insertion_mm": DEFAULTS.default_seatpost_min_insertion_mm,
           "seatpost_length_mm": DEFAULTS.default_seatpost_length_mm,
           # the limits of the fit calculation (the "Fit limits" on the Assumptions page)
           "tol_hy_mm": DEFAULTS.tol_hy, "tol_hx_mm": DEFAULTS.tol_hx,
           "tol_sx_mm": DEFAULTS.saddle_rail_range_mm, "tol_sy_mm": DEFAULTS.saddle_height_tol_mm,
           "stem_min_mm": DEFAULTS.stem_min_mm, "stem_max_mm": DEFAULTS.stem_max_mm,
           "spacer_step_mm": DEFAULTS.spacer_step_mm}
    with conn.cursor() as cur:
        cur.execute("SELECT to_regclass('rule_defaults')")
        if cur.fetchone()[0] is not None:
            cur.execute("SELECT key, value FROM rule_defaults")
            out.update(dict(cur.fetchall()))
    return out


def settings_from_rules(rules):
    """The calculation settings with the values kept in the database (rule_defaults) put in."""
    return dataclasses.replace(
        DEFAULTS, default_max_spacer_mm=rules["spacer_mm"], default_stem_angle_deg=rules["stem_angle_deg"],
        default_stem_clamp_mm=rules["stem_clamp_mm"], default_headset_cover_mm=rules["headset_cover_mm"],
        default_seatpost_offset_mm=rules["seatpost_offset_mm"],
        default_seatpost_min_insertion_mm=rules["seatpost_min_insertion_mm"],
        default_seatpost_length_mm=rules["seatpost_length_mm"],
        tolerance_hy_mm=rules["tol_hy_mm"], tolerance_hx_mm=rules["tol_hx_mm"],
        saddle_rail_range_mm=rules["tol_sx_mm"], saddle_height_tol_mm=rules["tol_sy_mm"],
        stem_min_mm=rules["stem_min_mm"], stem_max_mm=rules["stem_max_mm"], spacer_step_mm=rules["spacer_step_mm"])


def load_settings(conn):
    """The settings every calculation uses: the built-in ones with the database values on top."""
    return settings_from_rules(load_defaults(conn))


def _rows(cur, sql, params=None):
    cur.execute(sql, params)
    cols = [c.name for c in cur.description]
    return [dict(zip(cols, r)) for r in cur.fetchall()]


def _published_clamp(specs):
    """The maker's published clamp height (Specialized, 'clamp_height_mm') or stack height (Giant,
    'stack_height_mm') of a stem or cockpit: the height of the steerer clamp section."""
    specs = specs or {}
    v = specs.get("clamp_height_mm", specs.get("stack_height_mm"))
    return float(v) if isinstance(v, (int, float)) else None


def _still_estimated(specs):
    """True while some estimated field of this part has not been replaced by a measurement."""
    ef = (specs or {}).get("estimated_fields")
    if not ef:
        return False
    user = specs.get("user_values") or {}
    return any(not isinstance(v, dict) or user.get(k, {}).get("status") != "measured"
               for k, v in ef.items() if isinstance(v, dict))


def load_sizes(conn, category="road"):
    """One SizeData per frame size, with the stem or cockpit lengths that can be used on it.

    Which parts may go on a size is decided by bikefit.allowed (the same rules as the Compatibility page): the parts
    of the factory builds of that size, plus the parts the compatibility table says fit the size or its frame model,
    an answer for the size beating one for the whole frame. Other lengths of a part that ships on the frame are not
    allowed unless a row says so.
    """
    with conn.cursor() as cur:
        frames = _rows(cur, """
            SELECT f.id AS frame_id, b.name AS brand, f.model, f.model_year, f.family, f.type,
                   fs.id AS size_id, fs.size, fs.stack_mm, fs.reach_mm,
                   fs.head_tube_angle_deg, fs.seat_tube_angle_deg,
                   fs.seat_tube_length_mm, fs.effective_stack_mm,
                   fs.max_spacer_height_mm, fs.stock_spacer_mm,
                   (fs.manufacturer_specs->'estimated_fields'->'stock_spacer_mm' IS NOT NULL) AS stock_marked,
                   fs.head_tube_length_mm,
                   COALESCE(fs.manufacturer_specs->>'not_calculated', '') AS not_calculated,
                   fs.chainstay_length_mm, fs.wheelbase_mm,
                   COALESCE(fs.bottom_bracket_drop_mm,
                            CASE WHEN fs.manufacturer_specs->>'Bottom Bracket Offset in mm (l)' ~ '^[0-9.]+$'
                                 THEN (fs.manufacturer_specs->>'Bottom Bracket Offset in mm (l)')::float END
                   ) AS bb_drop_mm
            FROM frames f
            JOIN brands b ON b.id = f.brand_id
            JOIN frame_sizes fs ON fs.frame_id = f.id
            WHERE f.category = %s
            ORDER BY b.name, f.model, f.model_year, fs.id
        """, (category,))
        cockpits = _rows(cur, """
            SELECT id, brand_id, model, length_mm, angle_deg, height_mm,
                   manufacturer_specs AS specs
            FROM cockpits
        """)
        stems = _rows(cur, """
            SELECT id, brand_id, model, length_mm, angle_deg, height_mm,
                   manufacturer_specs AS specs
            FROM stems
        """)
        posts = _rows(cur, """
            SELECT id, model, offset_mm, length_mm, min_insertion_mm, max_insertion_mm,
                   COALESCE(manufacturer_specs->>'shape', '') AS shape
            FROM seatposts
        """)
        masts = _rows(cur, """
            SELECT id, frame_size_id, name, offset_mm, rail_height_min_mm, rail_height_max_mm, is_stock
            FROM seat_masts ORDER BY frame_size_id, is_stock DESC, offset_mm, rail_height_min_mm, id
        """)
    rules_db = load_rules(conn)

    parts = {}   # (kind, id) -> (brand_id, Part)
    for kind, rows in (("cockpit", cockpits), ("stem", stems)):
        for r in rows:
            if r["length_mm"] is None:
                continue
            parts[(kind, r["id"])] = (r["brand_id"], Part(
                r["model"], r["length_mm"], r["angle_deg"], r["height_mm"],
                kind, _still_estimated(r["specs"]), clamp_mm=_published_clamp(r["specs"])))
    post_by_id = {r["id"]: Seatpost(r["model"], r["offset_mm"], r["length_mm"],
                                    r["min_insertion_mm"], r["max_insertion_mm"], r["id"],
                                    shape=r["shape"])
                  for r in posts}

    masts_by_size = {}
    for m in masts:
        masts_by_size.setdefault(m["frame_size_id"], []).append(m)
    frame_sizes = {}
    for f in frames:
        frame_sizes.setdefault(f["frame_id"], []).append(f["size_id"])

    rules = load_defaults(conn)
    rule_settings = settings_from_rules(rules)
    sizes = []
    for f in frames:
        sid, fid = f["size_id"], f["frame_id"]
        keys = {("cockpit", i) for i in rules_db.allowed(sid, fid, "cockpit")} | \
               {("stem", i) for i in rules_db.allowed(sid, fid, "stem")}
        keys = {k for k in keys if k in parts}
        stock_key = rules_db.reference_front_end(sid)
        if stock_key not in parts:
            stock_key = None
        post_id = rules_db.reference_seatpost(sid)
        post = post_by_id.get(post_id) if post_id is not None else None
        # Other seatposts known to fit this size (not the one it ships with).
        cand_ids = rules_db.allowed(sid, fid, "seatpost")
        candidates = [post_by_id[i] for i in sorted(cand_ids)
                      if i in post_by_id and (post is None or i != post.id)]
        # Seat mast bikes (Trek): the stock cap is the seatpost, the other caps are candidates.
        mast_posts = [Seatpost(m["name"], m["offset_mm"], None, None, None, None,
                               m["rail_height_min_mm"], m["rail_height_max_mm"], "mast")
                      for m in masts_by_size.get(f["size_id"], [])]
        if mast_posts:
            post, candidates = mast_posts[0], mast_posts[1:]
        allowed = sorted((parts[k][1] for k in keys), key=lambda p: (p.length_mm, p.model, p.kind))   # ties settle the same way every time
        # The default rules for missing data. A value that is published, measured or separately
        # estimated (a size marked with its own stock spacer assumption) is never replaced.
        max_sp, stock_sp = f["max_spacer_height_mm"], f["stock_spacer_mm"]
        if stock_sp is None and max_sp is not None and f["stock_marked"]:
            stock_sp = max_sp                       # that assumption says: the maximum
        used = []
        if max_sp is None or stock_sp is None:
            used.append("spacers")
            max_sp, stock_sp = spacer_limits(
                types.SimpleNamespace(max_spacer_mm=max_sp, stock_spacer_mm=stock_sp), rule_settings)
        if any(p.angle_deg is None
               and rule_settings.stem_min_mm <= p.length_mm <= rule_settings.stem_max_mm for p in allowed):
            used.append("angle")
        if any(p.height_mm is None and p.clamp_mm is None
               and rule_settings.stem_min_mm <= p.length_mm <= rule_settings.stem_max_mm for p in allowed):
            used.append("height")
        for q in [post] + candidates:
            rq = resolve_post(q, rule_settings)
            if rq is not None and rq.setback_default:
                used.append("setback")
            if rq is not None and rq.insertion_default:
                used.append("insertion")
            if rq is not None and rq.length_default:
                used.append("length")
        used = list(dict.fromkeys(used))
        post = resolve_post(post, rule_settings)
        candidates = [resolve_post(q, rule_settings) for q in candidates]
        allowed = [resolve_part(p, rule_settings) for p in allowed]
        stock_part = parts[stock_key][1] if stock_key else None
        stock_part = resolve_part(stock_part, rule_settings) if stock_part else None
        sizes.append(SizeData(
            frame=f"{f['brand']} {f['model']} {f['model_year']}",
            model=f["model"], size=f["size"], brand=f["brand"], family=f["family"], type=f["type"],
            stack_mm=f["stack_mm"], reach_mm=f["reach_mm"],
            head_tube_angle_deg=f["head_tube_angle_deg"],
            seat_tube_angle_deg=f["seat_tube_angle_deg"],
            seat_tube_length_mm=f["seat_tube_length_mm"],
            effective_stack_mm=f["effective_stack_mm"],
            max_spacer_mm=max_sp, stock_spacer_mm=stock_sp, defaults_used=tuple(used),
            parts=allowed,
            stock_part=stock_part,
            seatpost=post, seatpost_candidates=candidates,
            head_tube_length_mm=f["head_tube_length_mm"], chainstay_mm=f["chainstay_length_mm"],
            wheelbase_mm=f["wheelbase_mm"], bb_drop_mm=f["bb_drop_mm"],
            not_calculated=f["not_calculated"]))
    return sizes


