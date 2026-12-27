# File: bikefit/data.py
# Purpose: Read the bikes from the database into the plain objects that
#          calc.py works with. Read-only. Used by the terminal program and
#          reusable by a web app: load_sizes(conn) with any psycopg connection.

import dataclasses
import types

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


def _still_estimated(specs):
    """True while some estimated field of this part has not been replaced by a measurement."""
    ef = (specs or {}).get("estimated_fields")
    if not ef:
        return False
    user = specs.get("user_values") or {}
    return any(not isinstance(v, dict) or user.get(k, {}).get("status") != "measured"
               for k, v in ef.items() if isinstance(v, dict))


def load_sizes(conn, category="road"):
    """One SizeData per frame size, with the stem or cockpit lengths that can be
    used on it.

    Allowed parts for a size: every length of the same part model (same brand
    and model name) as the factory parts of that frame, plus parts listed as
    stock, optional or compatible in frame_component_fitments, minus parts
    listed as incompatible there.
    """
    with conn.cursor() as cur:
        frames = _rows(cur, """
            SELECT f.id AS frame_id, b.name AS brand, f.model, f.model_year, f.family,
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
        configs = _rows(cur, """
            SELECT frame_size_id, cockpit_id, stem_id, seatpost_id
            FROM factory_configurations ORDER BY id
        """)
        fitments = _rows(cur, """
            SELECT frame_id, frame_size_id, cockpit_id, stem_id, status
            FROM frame_component_fitments
            WHERE cockpit_id IS NOT NULL OR stem_id IS NOT NULL
        """)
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
        post_fitments = _rows(cur, """
            SELECT frame_id, frame_size_id, seatpost_id, status
            FROM frame_component_fitments
            WHERE seatpost_id IS NOT NULL
        """)

    parts = {}   # (kind, id) -> (brand_id, Part)
    for kind, rows in (("cockpit", cockpits), ("stem", stems)):
        for r in rows:
            if r["length_mm"] is None:
                continue
            parts[(kind, r["id"])] = (r["brand_id"], Part(
                r["model"], r["length_mm"], r["angle_deg"], r["height_mm"],
                kind, _still_estimated(r["specs"])))
    family = {}  # (kind, brand_id, model) -> [part keys]
    for key, (brand_id, p) in parts.items():
        family.setdefault((key[0], brand_id, p.model), []).append(key)
    post_by_id = {r["id"]: Seatpost(r["model"], r["offset_mm"], r["length_mm"],
                                    r["min_insertion_mm"], r["max_insertion_mm"], r["id"],
                                    shape=r["shape"])
                  for r in posts}

    masts_by_size = {}
    for m in masts:
        masts_by_size.setdefault(m["frame_size_id"], []).append(m)
    configs_by_size = {}
    for c in configs:
        configs_by_size.setdefault(c["frame_size_id"], []).append(c)
    frame_sizes = {}
    for f in frames:
        frame_sizes.setdefault(f["frame_id"], []).append(f["size_id"])

    def part_key(row):
        if row["cockpit_id"] is not None:
            return ("cockpit", row["cockpit_id"])
        return ("stem", row["stem_id"])

    rules = load_defaults(conn)
    rule_settings = settings_from_rules(rules)
    sizes = []
    for f in frames:
        keys, stock_key, post = set(), None, None
        # Parts of the same model as the factory parts of any size of this frame.
        for sid in frame_sizes[f["frame_id"]]:
            for c in configs_by_size.get(sid, []):
                for k in (("cockpit", c["cockpit_id"]), ("stem", c["stem_id"])):
                    if k[1] is not None and k in parts:
                        brand_id, p = parts[k]
                        keys.update(family[(k[0], brand_id, p.model)])
        for c in configs_by_size.get(f["size_id"], []):
            for k in (("cockpit", c["cockpit_id"]), ("stem", c["stem_id"])):
                if k[1] is not None and k in parts and stock_key is None:
                    stock_key = k
            if post is None and c["seatpost_id"] is not None:
                post = post_by_id.get(c["seatpost_id"])
        for fit in fitments:
            applies = (fit["frame_id"] == f["frame_id"]
                       or fit["frame_size_id"] == f["size_id"])
            k = part_key(fit)
            if not applies or k not in parts:
                continue
            if fit["status"] in ("stock", "optional", "compatible"):
                keys.add(k)
            elif fit["status"] == "incompatible":
                keys.discard(k)
        # Other seatposts known to fit this frame (not the one it ships with).
        cand_ids = set()
        for pf in post_fitments:
            if pf["frame_id"] == f["frame_id"] or pf["frame_size_id"] == f["size_id"]:
                if pf["status"] in ("stock", "optional", "compatible"):
                    cand_ids.add(pf["seatpost_id"])
                elif pf["status"] == "incompatible":
                    cand_ids.discard(pf["seatpost_id"])
        candidates = [post_by_id[i] for i in sorted(cand_ids)
                      if i in post_by_id and (post is None or i != post.id)]
        # Seat mast bikes (Trek): the stock cap is the seatpost, the other caps are candidates.
        mast_posts = [Seatpost(m["name"], m["offset_mm"], None, None, None, None,
                               m["rail_height_min_mm"], m["rail_height_max_mm"], "mast")
                      for m in masts_by_size.get(f["size_id"], [])]
        if mast_posts:
            post, candidates = mast_posts[0], mast_posts[1:]
        allowed = sorted((parts[k][1] for k in keys), key=lambda p: p.length_mm)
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
        if any(p.height_mm is None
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
            model=f["model"], size=f["size"], brand=f["brand"], family=f["family"],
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


