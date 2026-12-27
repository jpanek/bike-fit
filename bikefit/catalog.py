# File: bikefit/catalog.py
# Purpose: Every bike in the database for the Bikes page: one entry per model (brand, name, year),
#          with a row per size; the stem, cockpit and seatpost lead to their entry on the Components
#          page, a default spacer figure to the default value. Read-only; the calculation of matches is not involved.

from dataclasses import dataclass, field

from bikefit import assumptions as A
from bikefit.components import load_components
from bikefit.data import load_sizes


@dataclass
class Cell:
    text: str
    link: str = ""            # "/assumptions#id" or "/inputs#id", "" when the number is published


@dataclass
class Row:
    size: str
    stack: Cell
    reach: Cell
    hta: Cell
    sta: Cell
    stem: Cell
    spacers: Cell
    seatpost: Cell


@dataclass
class Model:
    brand: str
    name: str
    year: int
    family: str
    source_url: str
    type: str = ""
    rows: list = field(default_factory=list)

    @property
    def sizes(self):
        return [r.size for r in self.rows]


def ref(item):
    """Where an entry lives: its page and its anchor (the page opens it)."""
    return f"/{item.page}#{A.anchor_id(item)}"


def _n(v, unit=""):
    if v is None:
        return "?"
    return (f"{v:.1f}".rstrip("0").rstrip(".") if isinstance(v, float) else str(v)) + unit


def _by_key(items):
    return {i.key: i for i in items}


def load_catalog(conn):
    """Models grouped in database order (brand, model, year); every size, matched or not."""
    items = A.load_items(conn)
    keys = _by_key(items)
    defaults = {i.field: i for i in items if i.group == "defaults"}
    parts = {}
    for c in load_components(conn):
        parts.setdefault((c.table, c.model), []).append(c)

    def part_link(table, brand, model):
        """The component's entry on the Components page (its own brand, which may differ from the frame's)."""
        cs = parts.get((table, model), [])
        c = next((c for c in cs if c.brand == brand), cs[0] if cs else None)
        return f"/components#{c.anchor}" if c else ""
    # Source page of each frame (the sizes carry the frame's name, so look it up the same way).
    with conn.cursor() as cur:
        cur.execute("""SELECT b.name || ' ' || f.model || ' ' || f.model_year, f.source_url
                       FROM frames f JOIN brands b ON b.id = f.brand_id""")
        sources = dict(cur.fetchall())
    models = {}
    for s in load_sizes(conn):
        m = models.get(s.frame)
        if m is None:
            m = models[s.frame] = Model(s.brand, s.model, int(s.frame.rsplit(" ", 1)[1]), s.family or "", sources.get(s.frame) or "", s.type)
        brand, frame_year = s.brand, f"{s.model} {s.frame.rsplit(' ', 1)[1]}"

        def link(*ks):
            return next((ref(keys[k]) for k in ks if k in keys), "")

        stack = Cell(_n(s.stack_mm))
        # Stock stem or cockpit: leads to its entry on the Components page.
        p = s.stock_part
        if p is None:
            stem = Cell("?")
        else:
            table = "stems" if p.kind == "stem" else "cockpits"
            stem = Cell(f"{p.model} {_n(p.length_mm)} mm", part_link(table, brand, p.model))
        # Spacers: assumed for this size, or the default rule.
        sp_link = ""
        if "spacers" in s.defaults_used:
            sp_link = ref(defaults["default_spacer_mm"])
        spacers = Cell(f"{_n(s.stock_spacer_mm)} mm, up to {_n(s.max_spacer_mm)}", sp_link)
        # Seatpost.
        post = s.seatpost
        if post is None:
            sp = Cell("?")
        elif post.kind == "mast":
            sp = Cell(f"{post.model}, rail {_n(post.min_rail_mm)} to {_n(post.max_rail_mm)} mm")
        else:
            sp = Cell(f"{post.model}, setback {_n(post.offset_mm)} mm", part_link("seatposts", brand, post.model))
        m.rows.append(Row(s.size, stack, Cell(_n(s.reach_mm)), Cell(_n(s.head_tube_angle_deg, "°")),
                          Cell(_n(s.seat_tube_angle_deg, "°")), stem, spacers, sp))
    return list(models.values())
