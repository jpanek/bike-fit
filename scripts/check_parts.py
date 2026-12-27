# File: scripts/check_parts.py
# Purpose: Automatic check of the parts data (stems, cockpits, handlebars, seatposts, builds, fits).
#   python scripts/check_parts.py            checks the database in .env, prints every finding, exit code 1 if any
# The same checks run in tests/test_parts_data.py against the test database.
# A finding can be explained in a part's or build's own record: manufacturer_specs->'explained' (a sentence) or the build's notes.

import re
import sys

from bikefit.db import get_connection

PARTS = (("stems", "length_mm"), ("cockpits", "length_mm"), ("handlebars", "width_mm"), ("seatposts", "length_mm"))
FK = {"stems": "stem_id", "cockpits": "cockpit_id", "handlebars": "handlebar_id", "seatposts": "seatpost_id"}
BASES = ("brand_page", "brand_spec", "spare_parts_list", "shop", "person")
MAX_STEP = {"stems": 10, "cockpits": 10, "handlebars": 20, "seatposts": 100}


def norm(name):
    """Name with case, spaces, dashes and zeros after letters removed: SP095 and SP0095 give the same text."""
    return re.sub(r"0+(?=\d)", "", re.sub(r"[^a-z0-9]", "", name.lower()))


def findings(conn):
    out = []
    cur = conn.cursor()

    # 1. every fit and every "doesn't fit" has a basis and a source
    cur.execute("SELECT id, status, basis, source_url FROM frame_component_fitments WHERE status IN ('compatible', 'incompatible')")
    for i, status, basis, url in cur.fetchall():
        if basis not in BASES:
            out.append(("fit_basis", f"fit {i} ({status}) has basis {basis!r}"))
        if not url:
            out.append(("fit_source", f"fit {i} ({status}) has no source URL"))
    cur.execute("SELECT count(*) FROM frame_component_fitments WHERE status NOT IN ('compatible', 'incompatible')")
    if cur.fetchone()[0]:
        out.append(("fit_status", "a fit row has a status other than compatible / incompatible"))

    # 2. every build has a front end and a post, or says why not
    cur.execute("""SELECT f.model, f.model_year, fs.size, fc.configuration_name, fc.stem_id IS NULL AND fc.cockpit_id IS NULL, fc.seatpost_id IS NULL, coalesce(fc.notes, '')
                   FROM factory_configurations fc JOIN frame_sizes fs ON fs.id = fc.frame_size_id JOIN frames f ON f.id = fs.frame_id""")
    for model, year, size, cfg, no_front, no_post, notes in cur.fetchall():
        reason = re.search(r"\bno\b", notes.lower()) and "not read" not in notes.lower()
        if (no_front or no_post) and not reason:
            what = "front end" if no_front else "seatpost"
            out.append(("build_missing", f"{model} {year} size {size} build '{cfg}' has no {what} and no reason (\"not read\" is not a reason)"))
    # a frame size with no build at all
    cur.execute("""SELECT f.model, f.model_year, fs.size FROM frame_sizes fs JOIN frames f ON f.id = fs.frame_id
                   WHERE NOT EXISTS (SELECT 1 FROM factory_configurations fc WHERE fc.frame_size_id = fs.id)""")
    for model, year, size in cur.fetchall():
        out.append(("size_without_build", f"{model} {year} size {size} has no build"))

    # a size with two or more builds has exactly one reference build (the stock shown)
    cur.execute("""SELECT f.model, f.model_year, fs.size, count(*), count(*) FILTER (WHERE fc.is_reference)
                   FROM factory_configurations fc JOIN frame_sizes fs ON fs.id = fc.frame_size_id JOIN frames f ON f.id = fs.frame_id
                   GROUP BY 1, 2, 3 HAVING count(*) > 1 AND count(*) FILTER (WHERE fc.is_reference) <> 1""")
    for model, year, size, n, refs in cur.fetchall():
        out.append(("reference_build", f"{model} {year} size {size} has {n} builds and {refs} marked as the stock build (must be exactly 1)"))

    # 3. no gaps inside a run of lengths (or widths) without a note
    for table, col in PARTS:
        cur.execute(f"SELECT brand_id, model, {col}, coalesce(manufacturer_specs->>'explained', '') FROM {table} WHERE {col} IS NOT NULL ORDER BY brand_id, model, {col}")
        rows = cur.fetchall()
        by = {}
        for b, m, v, ex in rows:
            by.setdefault((b, m), []).append((float(v), ex))
        for (b, m), vals in by.items():
            vs = sorted({v for v, _ in vals})
            if any(ex for _, ex in vals):
                continue
            for a, c in zip(vs, vs[1:]):
                if c - a > MAX_STEP[table]:
                    out.append(("gap", f"{table[:-1]} '{m}': {a:g} then {c:g} (nothing between, no note)"))

    # 4. near-identical names inside a brand need a note
    for table, _ in PARTS:
        cur.execute(f"SELECT brand_id, model, coalesce(manufacturer_specs->>'explained', ''), coalesce(manufacturer_specs->>'distinct_from', '') FROM {table} GROUP BY 1, 2, 3, 4")
        seen = {}
        for b, m, ex, dist in cur.fetchall():
            seen.setdefault((b, norm(m)), []).append((m, ex or dist))
        for (b, n), names in seen.items():
            if len(names) > 1 and not all(note for _, note in names):
                out.append(("near_names", f"{table}: {[m for m, _ in names]} look alike and have no note"))
    return out


def main():
    conn = get_connection()
    found = findings(conn)
    for kind, text in found:
        print(f"{kind}: {text}")
    print(f"{len(found)} finding(s)")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
