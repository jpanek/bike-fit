# File: bikefit/assumptions.py
# Purpose: The numbers in the database that are assumed, estimated or doubted rather than
#          published, so they can be listed and corrected against a real bike (the
#          Assumptions page). No web code here.
#
# The marks live in the data rows (manufacturer_specs JSON), set by the seed files:
#   estimated_fields.<field>  {value, basis, meaning}  an assumed or estimated value
#   doubted_fields.<field>    {published, alternative, basis, meaning}  a published value we doubt
# A value changed on the page is written to its column and recorded next to the marks:
#   user_values.<field>       {value, status, note, changed_at, original}
# status is "estimate" (a better guess) or "measured" (taken from a real bike). Seeds never
# overwrite a field that has a user_values entry. Going back restores the original value.

import dataclasses
import datetime
import re
from dataclasses import dataclass, field

from bikefit.calc import evaluate_all
from bikefit.data import load_settings, load_sizes
from bikefit.store import list_fits

# What each editable field is, in plain words, its limits, and how to measure it.
FIELDS = {
    "height_mm": dict(
        label="Height", unit="mm", lo=0, hi=120, step=0.5,
        plain="How far the middle of the stem clamp sits above the top of the frame, before any spacers. It includes the headset cover.",
        off="A few mm either way. One mm here moves the bars about one mm.",
        measure="With the stem on the bike, measure from the top of the frame (where the headset cover meets the head tube) up to the centre of the bar clamp, along the steerer. Take away any spacers you can see between the two, and enter the rest."),
    "angle_deg": dict(
        label="Angle", unit="°", lo=-30, hi=30, step=0.5,
        plain="How far the stem points up or down from square to the steerer. Negative points down.",
        off="A couple of degrees. At 100 mm long, one degree moves the bar about 2 mm up or down.",
        measure="Lay a digital level along the top of the stem, then on the steerer or head tube, and subtract: the stem angle is the angle of the stem against the line square to the steerer."),
}
FIELDS.update({
    "default_spacer_mm": dict(
        label="Spacers", unit="mm", lo=0, hi=60, step=5,
        plain="The spacer height under the stem, when a bike's own spacer figures aren't known. Used for the most allowed and for what it ships with.",
        off="One or two spacers, 5 to 10 mm. It limits how low the bars can go.",
        measure="Check a real bike of this make: how many spacers does the frame allow (the maker's manual or build page), and how many come fitted."),
    "default_stem_angle_deg": dict(
        label="Stem angle", unit="°", lo=-30, hi=30, step=0.5,
        plain="The angle of a stem or cockpit whose own angle isn't known. Negative points down.",
        off="A few degrees. At 100 mm long, one degree moves the bar about 2 mm up or down.",
        measure="Lay a digital level along the top of the stem, then on the steerer or head tube, and subtract."),
    "default_stem_clamp_mm": dict(
        label="Stem clamp height", unit="mm", lo=10, hi=80, step=1,
        plain="How tall the stem clamp is when the height of a stem or one-piece cockpit isn't known. Half of it, to the middle of the clamp, counts.",
        off="Normal road stems are 39 to 44 mm tall, so within about 2 mm of the middle.",
        measure="Measure the clamp of the stem on a real bike from its bottom face to its top face."),
    "default_headset_cover_mm": dict(
        label="Headset cover", unit="mm", lo=0, hi=40, step=1,
        plain="The cover between the frame and the stem, used with the clamp height when the height of a stem or cockpit isn't known.",
        off="Covers vary: low ones are 5 to 9 mm, others 10 or 15 mm, so up to 5 mm either way.",
        measure="Measure the headset top cover (the part above the frame, below the first spacer or the stem) on a real bike."),
})
FIELDS.update({
    "offset_mm": dict(
        label="Seatpost offset", unit="mm", lo=0, hi=40, step=1,
        plain="How far the clamp centre sits behind the centre of the seatpost shaft.",
        off="Common carbon posts are 0, 15 or 25 mm; each 10 mm moves the saddle about 10 mm.",
        measure="Measure from the centre line of the shaft to the centre of the saddle clamp, on the post itself."),
    "min_insertion_mm": dict(
        label="Seatpost minimum insertion", unit="mm", lo=30, hi=200, step=1,
        plain="The least of the post that must stay inside the seat tube (the minimum-insertion mark on the post). The most is taken as 100 mm more.",
        off="Carbon posts are usually marked 60 to 110 mm.",
        measure="Read the minimum insertion line printed on the post, and measure from the bottom end to it."),
})
FIELDS.update({
    "default_seatpost_offset_mm": dict(
        label="Seatpost offset", unit="mm", lo=0, hi=40, step=1,
        plain="How far the saddle clamp sits behind the centre of the seatpost shaft, for any seatpost whose offset isn't known. The same for round and aero posts.",
        off="Usually 15 to 20 mm on a classic round post, 0 to 25 mm in all. Each 10 mm moves the saddle about 10 mm.",
        measure="Measure from the centre line of the shaft to the centre of the saddle clamp, on the post itself."),
    "default_seatpost_min_insertion_mm": dict(
        label="Seatpost minimum insertion", unit="mm", lo=30, hi=200, step=1,
        plain="For any seatpost with no published minimum insertion, round or aero; the most is taken as 100 mm more. Not used for a seat mast.",
        off="Carbon posts are usually marked 60 to 110 mm.",
        measure="Read the minimum insertion line printed on the post, and measure from the bottom end to it."),
})
LIMITS = {   # key in rule_defaults -> (label, unit, lo, hi, step, plain, off)
    "tol_hy_mm": ("Handlebar height (Hy)", 0, 50, 1,
                  "How far the handlebar height of a bike may be from the fitted height, up or down. One number that counts both ways: 10 means 10 mm higher or 10 mm lower is still a match.",
                  "A matter of taste: it decides how many sizes count as matching."),
    "tol_hx_mm": ("Handlebar reach (Hx)", 0, 50, 1,
                  "How far the handlebar reach of a bike may be from the fitted reach, forward or back. One number that counts both ways.",
                  "A matter of taste: it decides how many sizes count as matching."),
    "tol_sx_mm": ("Saddle offset (Sx)", 0, 50, 1,
                  "How far the saddle may be moved forward or back on its rails to reach the fitted setback. One number that counts both ways.",
                  "Most rails give 30 mm of travel in all, so 15 either way."),
    "tol_sy_mm": ("Saddle height (Sy)", 0, 30, 1,
                  "How far the saddle height may be from the fitted height, up or down, before the size is out. 0 means the seatpost must reach the fitted height, within its insertion limits. One number that counts both ways.",
                  "Zero is strict: a seatpost that is 1 mm too short rules the size out."),
    "stem_min_mm": ("Shortest stem or cockpit", 30, 130, 5,
                    "The shortest stem or cockpit length the app will recommend. The length must also be one the maker sells.",
                    "A matter of taste."),
    "stem_max_mm": ("Longest stem or cockpit", 80, 180, 5,
                    "The longest stem or cockpit length the app will recommend. The length must also be one the maker sells.",
                    "A matter of taste."),
    "spacer_step_mm": ("Spacer step", 1, 20, 1,
                       "Spacers are tried from the most the frame allows downwards, in steps of this size, never above the maximum.",
                       "Spacers come in 2.5, 5, 10 and 15 mm; 5 mm is the usual step."),
}
for _k, (_label, _lo, _hi, _step, _plain, _off) in LIMITS.items():
    FIELDS["limit_" + _k] = dict(label=_label, unit="mm", lo=_lo, hi=_hi, step=_step, plain=_plain, off=_off,
                                 measure="Not measured: it is a rule you choose. Change it and the matches follow.")
TABLES = {"stems": "stem", "cockpits": "cockpit", "frame_sizes": "size", "seatposts": "seatpost"}


class Invalid(ValueError):
    """A value that cannot be saved; the message says why, in plain words."""


@dataclass
class Item:
    key: str                  # "table|brand|owner|field", only ever looked up in the list, never used as SQL
    table: str
    field: str
    group: str                # defaults, part, needs
    part: str                 # "Trek RCS Pro Blendr stem"
    rows: list
    current: object
    original: object
    status: str               # estimate, adjusted, measured
    note: str = ""
    changed_at: str = ""
    basis: str = ""
    meaning: str = ""
    alternative: object = None
    affects: list = field(default_factory=list)
    limit_hi: object = None   # an upper limit that depends on the data (spacers: the smallest maximum)
    needs_measuring: bool = False   # a value is missing and no default may be used (a one-piece cockpit)

    @property
    def info(self):
        return FIELDS[self.field]

    @property
    def brand(self):
        """The brand it belongs to ("Default rules" for the general rules)."""
        return {"defaults": "Default rules", "limits": "Fit limits"}.get(self.group) or self.key.split("|")[1]

    @property
    def owner(self):
        """The part it belongs to, without the brand (CP0048 PACE T-Bar)."""
        return self.key.split("|")[2]

    @property
    def page(self):
        """Which page it lives on: the general default values, or the component it belongs to."""
        return "assumptions" if self.group in ("defaults", "limits") else "components"


DEFAULT_KEYS = {"spacer_mm": "spacers", "stem_angle_deg": "angle", "stem_clamp_mm": "height", "headset_cover_mm": "height",
                "seatpost_offset_mm": "setback",
                "seatpost_min_insertion_mm": "insertion"}


def anchor_id(item):
    """The id of an item's block on the Assumptions page (links from other pages end with it)."""
    return "a-" + re.sub(r"[^a-z0-9]+", "-", item.key.lower()).strip("-")


def _status(user):
    if not user:
        return "estimate"
    return "measured" if user.get("status") == "measured" else "adjusted"


def _frame_name(r):
    return f"{r['brand']} {r['model']} {r['year']}"


def load_items(conn):
    items = []
    with conn.cursor() as cur:
        for table, kind in (("stems", "stem"), ("cockpits", "cockpit")):
            cur.execute(f"""SELECT t.id, b.name, t.model, t.angle_deg, t.height_mm, t.manufacturer_specs
                            FROM {table} t JOIN brands b ON b.id = t.brand_id
                            WHERE t.manufacturer_specs->'estimated_fields' IS NOT NULL ORDER BY b.name, t.model, t.length_mm, t.id""")
            groups = {}
            for id_, brand, model, angle, height, specs in cur.fetchall():
                groups.setdefault((brand, model), []).append((id_, angle, height, specs))
            idcol = "stem_id" if kind == "stem" else "cockpit_id"
            for (brand, model), rows in groups.items():
                ids = [r[0] for r in rows]
                cur.execute(f"""SELECT DISTINCT b2.name, f.model, f.model_year
                                FROM factory_configurations fc
                                JOIN frame_sizes fs ON fs.id = fc.frame_size_id JOIN frames f ON f.id = fs.frame_id
                                JOIN brands b2 ON b2.id = f.brand_id
                                WHERE fc.{idcol} = ANY(%s) ORDER BY 1, 2, 3""", (ids,))
                affects = [f"{b} {m} {y}, all sizes" for b, m, y in cur.fetchall()]
                specs = rows[0][3]
                ef = specs["estimated_fields"]
                for fld, col in (("angle_deg", 1), ("height_mm", 2)):
                    if not isinstance(ef.get(fld), dict):
                        continue
                    user = (specs.get("user_values") or {}).get(fld)
                    items.append(Item(
                        f"{table}|{brand}|{model}|{fld}", table, fld, "part", f"{brand} {model}" + (" stem" if kind == "stem" else ""), ids,
                        rows[0][col], ef[fld].get("value"), _status(user),
                        (user or {}).get("note", ""), (user or {}).get("changed_at", ""),
                        ef[fld].get("basis", ""), ef[fld].get("meaning", ""), None, affects))
        # Values the maker doesn't give and nobody has estimated: the default is used until a value
        # is entered for the component. (A value we estimated is in the "part" group above.)
        for table, kind, fields in (("stems", "stem", ("height_mm", "angle_deg")),
                                    ("cockpits", "cockpit", ("height_mm", "angle_deg")),
                                    ("seatposts", "seatpost", ("offset_mm", "min_insertion_mm"))):
            fkey = {"stems": "stem_id", "cockpits": "cockpit_id", "seatposts": "seatpost_id"}[table]
            cols = ", ".join(f"t.{f}" for f in fields)
            cur.execute(f"""SELECT t.id, b.name, t.model, t.manufacturer_specs, {cols}
                            FROM {table} t JOIN brands b ON b.id = t.brand_id ORDER BY b.name, t.model, t.length_mm, t.id""")
            groups = {}
            for row in cur.fetchall():
                groups.setdefault((row[1], row[2]), []).append(row)
            for (brand, model), rows in groups.items():
                ids = [r[0] for r in rows]
                specs = rows[0][3]
                ef = specs.get("estimated_fields") or {}
                cur.execute(f"""SELECT DISTINCT b2.name, f.model, f.model_year FROM factory_configurations fc
                               JOIN frame_sizes fs ON fs.id = fc.frame_size_id JOIN frames f ON f.id = fs.frame_id
                               JOIN brands b2 ON b2.id = f.brand_id WHERE fc.{fkey} = ANY(%s) ORDER BY 1, 2, 3""", (ids,))
                bikes = cur.fetchall()
                for n, fld in enumerate(fields):
                    if isinstance(ef.get(fld), dict):
                        continue                      # estimated by us: listed above
                    value = rows[0][4 + n]
                    user = (specs.get("user_values") or {}).get(fld)
                    if value is not None and not user:
                        continue                      # published: a fact
                    label = FIELDS[fld]["label"]
                    affects = [f"{b} {m} {y}, all sizes" for b, m, y in bikes]
                    items.append(Item(
                        f"{table}|{brand}|{model}|{fld}", table, fld, "needs",
                        f"{brand} {model}" + (" stem" if kind == "stem" else " cockpit" if kind == "cockpit" else ""),
                        ids, value, None, "needs" if value is None else _status(user), (user or {}).get("note", ""),
                        (user or {}).get("changed_at", ""),
                        "Not published. The default value is used until one is entered here.",
                        FIELDS[fld]["plain"], None, affects, needs_measuring=value is None))
        # The default rules for missing data, and which bikes use them today.
        used = {"spacers": set(), "angle": set(), "height": set(), "setback": set(), "insertion": set()}
        for sz in load_sizes(conn):
            for tag in sz.defaults_used:
                used[tag].add(sz.frame)
        cur.execute("SELECT key, value, original, status, note, changed_at, basis FROM rule_defaults ORDER BY key")
        by_key = {r[0]: r for r in cur.fetchall()}
        for key in ("spacer_mm", "stem_angle_deg", "stem_clamp_mm", "headset_cover_mm",
                    "seatpost_offset_mm", "seatpost_min_insertion_mm"):
            if key not in by_key:
                continue
            _, value, original, status, note, changed_at, basis = by_key[key]
            tag = DEFAULT_KEYS[key]
            if status == "measured":
                st = "measured"
            else:
                st = "adjusted" if changed_at is not None else "estimate"
            frames = sorted(used[tag])
            items.append(Item(f"rule_defaults|defaults|{key}|default_{key}", "rule_defaults", f"default_{key}", "defaults",
                              FIELDS[f"default_{key}"]["label"], [key], value, original, st, note,
                              changed_at.isoformat() if changed_at else "", basis, "", None,
                              frames if frames else ["No bike in the database uses this default at the moment."]))
        for key in LIMITS:
            if key not in by_key:
                continue
            _, value, original, status, note, changed_at, basis = by_key[key]
            st = "measured" if status == "measured" else ("adjusted" if changed_at is not None else "estimate")
            items.append(Item(f"rule_defaults|limits|{key}|limit_{key}", "rule_defaults", f"limit_{key}", "limits",
                              LIMITS[key][0], [key], value, original, st, note,
                              changed_at.isoformat() if changed_at else "", basis, "", None,
                              ["Every fit, every bike."]))
    items.sort(key=lambda i: {"defaults": 0, "limits": 1, "needs": 2}.get(i.group, 3))
    return items


def find(conn, key):
    for it in load_items(conn):
        if it.key == key:
            return it
    raise Invalid("That item is not on the list any more. Reload the page.")


def parse_value(item, text):
    """The number to store, or None for 'empty' where that is allowed. Raises Invalid."""
    info = item.info
    text = (text or "").strip().replace(",", ".")
    if text == "":
        if info.get("blank"):
            return None
        raise Invalid(f"Enter a number for {info['label'].lower()}.")
    try:
        v = float(text)
    except ValueError:
        raise Invalid(f"'{text}' is not a number.") from None
    if v != v or v in (float("inf"), float("-inf")):
        raise Invalid("That is not a usable number.")
    lo, hi = info["lo"], info["hi"]
    if item.limit_hi is not None:
        hi = min(hi, item.limit_hi)
    if not lo <= v <= hi:
        raise Invalid(f"{info['label']} must be between {lo:g} and {hi:g} {info['unit']}.")
    return v


def _write(cur, item, value, status, note, original_for_record):
    now = datetime.date.today().isoformat()
    if item.table == "rule_defaults":
        cur.execute("UPDATE rule_defaults SET value = %s, status = %s, note = %s, changed_at = %s WHERE key = ANY(%s)",
                    (value, status, note, now, item.rows))
        return
    cur.execute(
        f"""UPDATE {item.table} SET {item.field} = %s,
               manufacturer_specs = jsonb_set(manufacturer_specs, '{{user_values}}',
                   COALESCE(manufacturer_specs->'user_values', '{{}}'::jsonb) || jsonb_build_object(%s::text,
                       jsonb_build_object('value', %s::float8, 'status', %s::text, 'note', %s::text,
                                          'changed_at', %s::text, 'original', %s::float8)), true)
            WHERE id = ANY(%s)""",
        (value, item.field, value, status, note, now, original_for_record, item.rows))
    if item.table == "seatposts" and item.field == "min_insertion_mm":
        cur.execute("UPDATE seatposts SET max_insertion_mm = min_insertion_mm + 100 WHERE id = ANY(%s)", (item.rows,))


def save(conn, key, text, status, note):
    """Change a value. Returns (item, value). Raises Invalid with a plain message."""
    item = find(conn, key)
    if status not in ("estimate", "measured"):
        raise Invalid("Choose whether the value is an estimate or measured.")
    note = (note or "").strip()
    if len(note) > 300:
        raise Invalid("Keep the note under 300 characters.")
    value = parse_value(item, text)
    with conn.cursor() as cur:
        _write(cur, item, value, status, note, item.original)
    return item, value


def undo(conn, key):
    """Back to the original value, and the estimate mark returns."""
    item = find(conn, key)
    with conn.cursor() as cur:
        if item.table == "rule_defaults":
            cur.execute("UPDATE rule_defaults SET value = original, status = 'estimate', note = '', changed_at = NULL WHERE key = ANY(%s)",
                        (item.rows,))
            return item
        cur.execute(
            f"""UPDATE {item.table} SET {item.field} = %s,
                   manufacturer_specs = manufacturer_specs #- ARRAY['user_values', %s::text]
                WHERE id = ANY(%s)""", (item.original, item.field, item.rows))
        if item.table == "seatposts" and item.field == "min_insertion_mm":
            cur.execute("UPDATE seatposts SET max_insertion_mm = NULL WHERE id = ANY(%s)", (item.rows,))
    return item


def _matches(conn):
    fits = list_fits(conn)
    sizes = load_sizes(conn)
    settings = load_settings(conn)
    out = set()
    for f in fits:
        for r in evaluate_all(sizes, f.fitted, settings):
            if r.match:
                out.add((f.id, r.size.frame, r.size.size))
    return fits, out


def preview(conn, key, text):
    """What changing the value would do to the saved fits, without saving anything.
    Returns a list of plain sentences (empty if nothing changes). Raises Invalid."""
    item = find(conn, key)
    value = parse_value(item, text)
    fits, before = _matches(conn)
    try:
        with conn.cursor() as cur:
            _write(cur, item, value, "estimate", "", item.original)
        _, after = _matches(conn)
    finally:
        conn.rollback()
    names = {f.id: f"{f.rider}'s fit of {f.fit_date}" for f in fits}
    lines = []
    for what, keys in (("no longer matches", sorted(before - after)), ("now matches", sorted(after - before))):
        for fit_id, frame, size in keys:
            lines.append(f"{frame}, size {size} {what} {names[fit_id]}")
    return lines
