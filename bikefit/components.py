# File: bikefit/components.py
# Purpose: Every unique cockpit, stem and seatpost in the database, with its parameters, for the
#          Components page. A number the maker publishes is a fact (shown, not editable). A number
#          we estimated or measured is editable. A number nobody has gives the default, and can be
#          entered here too. An edit goes to every row of the component (every length), so it
#          counts for every bike that uses it. No web code here.

import re
from dataclasses import dataclass, field

from bikefit import assumptions as A
from bikefit.data import load_defaults

KINDS = (("cockpits", "cockpit", "Cockpits"), ("stems", "stem", "Stems"), ("seatposts", "seatpost", "Seatposts"))
FIELDS = {"cockpits": ("height_mm", "angle_deg"), "stems": ("height_mm", "angle_deg"),
          "seatposts": ("offset_mm", "min_insertion_mm"), "handlebars": ()}
FK = {"stems": "stem_id", "cockpits": "cockpit_id", "seatposts": "seatpost_id", "handlebars": "handlebar_id"}
# The Compatibility page also answers for separate handlebars. They have no editable numbers, so the Components and
# Assumptions pages stay with KINDS. A handlebar's size is its width.
ALL_KINDS = KINDS + (("handlebars", "handlebar", "Handlebars"),)
SIZE_COLUMN = {"cockpits": "length_mm", "stems": "length_mm", "seatposts": "length_mm", "handlebars": "width_mm"}


def anchor(table, brand, model):
    """The id of a component's tile (links from the Bikes page end with it)."""
    return "c-" + re.sub(r"[^a-z0-9]+", "-", f"{table}|{brand}|{model}".lower()).strip("-")


@dataclass
class Value:
    field: str
    label: str
    unit: str
    value: object             # what is stored, None when nothing is
    state: str                # published, estimated, measured, default
    default: object = None    # what the default rule gives
    item: object = None       # the editable entry (None for a published fact)


@dataclass
class Component:
    table: str
    kind: str
    brand: str
    model: str
    lengths: list
    shape: str
    values: list = field(default_factory=list)
    bikes: list = field(default_factory=list)

    @property
    def anchor(self):
        return anchor(self.table, self.brand, self.model)

    @property
    def length_text(self):
        if not self.lengths:
            return ""
        lo, hi = min(self.lengths), max(self.lengths)
        f = lambda v: f"{v:g}"
        return f"{f(lo)} mm" if lo == hi else f"{f(lo)} to {f(hi)} mm"


def load_components(conn, kinds=KINDS):
    """Every unique component of these kinds (the three kinds with editable numbers unless told otherwise)."""
    items = {i.key: i for i in A.load_items(conn) if i.table in FIELDS}
    rules = load_defaults(conn)
    default_of = {"angle_deg": rules["stem_angle_deg"],
                  "height_mm": rules["stem_clamp_mm"] / 2 + rules["headset_cover_mm"],
                  "offset_mm": rules["seatpost_offset_mm"], "min_insertion_mm": rules["seatpost_min_insertion_mm"]}
    out = []
    with conn.cursor() as cur:
        for table, kind, _ in kinds:
            fields = FIELDS[table]
            size = SIZE_COLUMN[table]
            cols = "".join(f", t.{f}" for f in fields)
            extra = ", COALESCE(t.manufacturer_specs->>'shape', '')" if table == "seatposts" else ", ''"
            cur.execute(f"""SELECT t.id, b.name, t.model, t.{size}{extra}{cols}
                            FROM {table} t JOIN brands b ON b.id = t.brand_id
                            ORDER BY b.name, t.model, t.{size}, t.id""")
            groups = {}
            for row in cur.fetchall():
                groups.setdefault((row[1], row[2]), []).append(row)
            for (brand, model), rows in groups.items():
                ids = [r[0] for r in rows]
                cur.execute(f"""SELECT DISTINCT b2.name, f.model, f.model_year FROM factory_configurations fc
                               JOIN frame_sizes fs ON fs.id = fc.frame_size_id JOIN frames f ON f.id = fs.frame_id
                               JOIN brands b2 ON b2.id = f.brand_id WHERE fc.{FK[table]} = ANY(%s) ORDER BY 1, 2, 3""", (ids,))
                c = Component(table, kind, brand, model, sorted({float(r[3]) for r in rows if r[3] is not None}),
                              rows[0][4], bikes=[f"{b} {m} {y}" for b, m, y in cur.fetchall()])
                for n, fld in enumerate(fields):
                    value = rows[0][5 + n]
                    it = items.get(f"{table}|{brand}|{model}|{fld}")
                    if it is None:
                        state = "published"
                    elif it.status == "measured":
                        state = "measured"
                    elif it.status == "needs":
                        state = "default"
                    else:
                        state = "estimated"
                    info = A.FIELDS[fld]
                    c.values.append(Value(fld, info["label"], info["unit"], value, state, default_of[fld], it))
                out.append(c)
    return out
