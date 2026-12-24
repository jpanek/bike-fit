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
from dataclasses import dataclass, field

from bikefit.calc import evaluate_all
from bikefit.data import load_sizes
from bikefit.settings import DEFAULTS
from bikefit.store import list_fits

# What each editable field is, in plain words, its limits, and how to measure it.
FIELDS = {
    "height_mm": dict(
        label="Height", unit="mm", lo=0, hi=120, step=0.5,
        plain="How far the middle of the stem clamp sits above the top of the frame, before any spacers. It includes the headset cover.",
        off="A few mm either way. One mm here moves the bars about one mm.",
        measure="With the stem on the bike, measure from the top of the frame (where the headset cover meets the head tube) up to the centre of the bar clamp, along the steerer. Take away any spacers you can see between the two, and enter the rest."),
    "angle_deg": dict(
        label="Angle", unit="degrees", lo=-30, hi=30, step=0.5,
        plain="How far the stem points up or down from square to the steerer. Negative points down.",
        off="A couple of degrees. At 100 mm long, one degree moves the bar about 2 mm up or down.",
        measure="Lay a digital level along the top of the stem, then on the steerer or head tube, and subtract: the stem angle is the angle of the stem against the line square to the steerer."),
    "stock_spacer_mm": dict(
        label="Spacers on the bike as it ships", unit="mm", lo=0, hi=60, step=5, blank=True,
        plain="How much spacer height sits under the stem when the bike is new. It only decides what the app tells you to add or remove.",
        off="One spacer, 5 mm, or more. Does not change which bikes match.",
        measure="Look at a new bike of this model, or its build sheet, and add up the spacers under the stem. Leave it empty to mean the most the frame allows."),
    "stack_mm": dict(
        label="Stack", unit="mm", lo=400, hi=800, step=1,
        plain="Height of the top of the head tube above the bottom bracket centre.",
        off="Up to 30 mm: the two sources disagree by that much.",
        measure="Measure on a real frame of this size, level on the floor: from the centre of the bottom bracket straight up to the plane of the head tube top, or take the maker's drawing."),
}
TABLES = {"stems": "stem", "cockpits": "cockpit", "frame_sizes": "size"}


class Invalid(ValueError):
    """A value that cannot be saved; the message says why, in plain words."""


@dataclass
class Item:
    key: str                  # "table|brand|owner|field", only ever looked up in the list, never used as SQL
    table: str
    field: str
    group: str                # part, spacers, doubted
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

    @property
    def info(self):
        return FIELDS[self.field]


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
        # Spacers the bike ships with: one item per frame, all its sizes together.
        cur.execute("""SELECT f.id, b.name, f.model, f.model_year, fs.id, fs.stock_spacer_mm, fs.max_spacer_height_mm, fs.manufacturer_specs
                       FROM frame_sizes fs JOIN frames f ON f.id = fs.frame_id JOIN brands b ON b.id = f.brand_id
                       WHERE fs.manufacturer_specs->'estimated_fields'->'stock_spacer_mm' IS NOT NULL
                       ORDER BY b.name, f.model, f.model_year, fs.id""")
        frames = {}
        for fid, brand, model, year, sid, stock, mx, specs in cur.fetchall():
            frames.setdefault(fid, dict(brand=brand, model=model, year=year, rows=[], stock=stock, specs=specs, maxes=[]))
            frames[fid]["rows"].append(sid)
            frames[fid]["maxes"].append(mx if mx is not None else DEFAULTS.default_max_spacer_mm)
        for fid, f in frames.items():
            ef = f["specs"]["estimated_fields"]["stock_spacer_mm"]
            user = (f["specs"].get("user_values") or {}).get("stock_spacer_mm")
            name = f"{f['brand']} {f['model']} {f['year']}"
            items.append(Item(
                f"frame_sizes|{f['brand']}|{f['model']} {f['year']}|stock_spacer_mm", "frame_sizes", "stock_spacer_mm",
                "spacers", name, f["rows"], f["stock"], ef.get("value"), _status(user),
                (user or {}).get("note", ""), (user or {}).get("changed_at", ""),
                ef.get("basis", ""), ef.get("meaning", ""), None, [f"{name}, all sizes"], min(f["maxes"])))
        # Published values we doubt.
        cur.execute("""SELECT fs.id, b.name, f.model, f.model_year, fs.size, fs.stack_mm, fs.manufacturer_specs
                       FROM frame_sizes fs JOIN frames f ON f.id = fs.frame_id JOIN brands b ON b.id = f.brand_id
                       WHERE fs.manufacturer_specs->'doubted_fields'->'stack_mm' IS NOT NULL
                       ORDER BY b.name, f.model, f.model_year, fs.id""")
        for sid, brand, model, year, size, stack, specs in cur.fetchall():
            d = specs["doubted_fields"]["stack_mm"]
            user = (specs.get("user_values") or {}).get("stack_mm")
            name = f"{brand} {model} {year}, size {size}"
            items.append(Item(
                f"frame_sizes|{brand}|{model} {year} {size}|stack_mm", "frame_sizes", "stack_mm", "doubted", name, [sid],
                stack, d.get("published"), _status(user), (user or {}).get("note", ""), (user or {}).get("changed_at", ""),
                d.get("basis", ""), d.get("meaning", ""), d.get("alternative"), [name]))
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
    cur.execute(
        f"""UPDATE {item.table} SET {item.field} = %s,
               manufacturer_specs = jsonb_set(manufacturer_specs, '{{user_values}}',
                   COALESCE(manufacturer_specs->'user_values', '{{}}'::jsonb) || jsonb_build_object(%s::text,
                       jsonb_build_object('value', %s::float8, 'status', %s::text, 'note', %s::text,
                                          'changed_at', %s::text, 'original', %s::float8)), true)
            WHERE id = ANY(%s)""",
        (value, item.field, value, status, note, now, original_for_record, item.rows))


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
        cur.execute(
            f"""UPDATE {item.table} SET {item.field} = %s,
                   manufacturer_specs = manufacturer_specs #- ARRAY['user_values', %s::text]
                WHERE id = ANY(%s)""", (item.original, item.field, item.rows))
    return item


def _matches(conn):
    fits = list_fits(conn)
    sizes = load_sizes(conn)
    out = set()
    for f in fits:
        for r in evaluate_all(sizes, f.fitted, DEFAULTS):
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
