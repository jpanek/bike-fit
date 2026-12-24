# File: bikefit/data.py
# Purpose: Read the bikes from the database into the plain objects that
#          calc.py works with. Read-only. Used by the terminal program and
#          reusable by a web app: load_sizes(conn) with any psycopg connection.

from bikefit.calc import Part, Seatpost, SizeData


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
                   fs.max_spacer_height_mm, fs.stock_spacer_mm, fs.head_tube_length_mm,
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
            SELECT id, model, offset_mm, length_mm, min_insertion_mm, max_insertion_mm
            FROM seatposts
        """)
        masts = _rows(cur, """
            SELECT id, frame_size_id, name, offset_mm, rail_height_min_mm, rail_height_max_mm, is_stock
            FROM seat_masts ORDER BY frame_size_id, is_stock DESC, rail_height_min_mm, id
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
                                    r["min_insertion_mm"], r["max_insertion_mm"], r["id"])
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
        sizes.append(SizeData(
            frame=f"{f['brand']} {f['model']} {f['model_year']}",
            model=f["model"], size=f["size"], brand=f["brand"], family=f["family"],
            stack_mm=f["stack_mm"], reach_mm=f["reach_mm"],
            head_tube_angle_deg=f["head_tube_angle_deg"],
            seat_tube_angle_deg=f["seat_tube_angle_deg"],
            seat_tube_length_mm=f["seat_tube_length_mm"],
            effective_stack_mm=f["effective_stack_mm"],
            max_spacer_mm=f["max_spacer_height_mm"], stock_spacer_mm=f["stock_spacer_mm"],
            parts=allowed,
            stock_part=parts[stock_key][1] if stock_key else None,
            seatpost=post, seatpost_candidates=candidates,
            head_tube_length_mm=f["head_tube_length_mm"], chainstay_mm=f["chainstay_length_mm"],
            wheelbase_mm=f["wheelbase_mm"], bb_drop_mm=f["bb_drop_mm"]))
    return sizes


