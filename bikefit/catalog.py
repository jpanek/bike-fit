# File: bikefit/catalog.py
# Purpose: Every bike in the database for the Bikes page: one entry per model (brand, name, year),
#          with a row per size, and for each assumed or defaulted value a pointer to its entry on
#          the Assumptions page. Read-only; the calculation of matches is not involved.

from dataclasses import dataclass, field

from bikefit import assumptions as A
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
    needs_measuring: bool = False


@dataclass
class Model:
    brand: str
    name: str
    year: int
    family: str
    source_url: str
    rows: list = field(default_factory=list)

    @property
    def sizes(self):
        return [r.size for r in self.rows]

    @property
    def needs_measuring(self):
        return any(r.needs_measuring for r in self.rows)

    @property
    def needs_link(self):
        return next((r.seatpost.link or r.stem.link for r in self.rows if r.needs_measuring), "")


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
    needs_cockpit = {i.key.split("|")[1] + "|" + i.key.split("|")[2]: i for i in items
                     if i.group == "needs" and i.table == "cockpits" and i.needs_measuring}
    needs_post = {}
    for i in items:
        if i.group == "needs" and i.table == "seatposts" and i.needs_measuring:
            needs_post.setdefault(i.key.split("|")[1] + "|" + i.key.split("|")[2], i)
    defaults = {i.field: i for i in items if i.group == "defaults"}
    # Source page of each frame (the sizes carry the frame's name, so look it up the same way).
    with conn.cursor() as cur:
        cur.execute("""SELECT b.name || ' ' || f.model || ' ' || f.model_year, f.source_url
                       FROM frames f JOIN brands b ON b.id = f.brand_id""")
        sources = dict(cur.fetchall())
    models = {}
    for s in load_sizes(conn):
        m = models.get(s.frame)
        if m is None:
            m = models[s.frame] = Model(s.brand, s.model, int(s.frame.rsplit(" ", 1)[1]), s.family or "", sources.get(s.frame) or "")
        brand, frame_year = s.brand, f"{s.model} {s.frame.rsplit(' ', 1)[1]}"

        def link(*ks):
            return next((ref(keys[k]) for k in ks if k in keys), "")

        # Stack: a doubted published number links to its entry.
        stack = Cell(_n(s.stack_mm), link(f"frame_sizes|{brand}|{frame_year} {s.size}|stack_mm"))
        # Stock stem or cockpit and the entry that explains an assumed angle or height.
        p, needs = s.stock_part, False
        if p is None:
            stem = Cell("?")
        else:
            table = "stems" if p.kind == "stem" else "cockpits"
            part_keys = [f"{table}|{brand}|{p.model}|angle_deg", f"{table}|{brand}|{p.model}|height_mm"]
            lk = link(*part_keys)
            nd = needs_cockpit.get(f"{brand}|{p.model}")
            if nd is not None:
                needs, lk = True, ref(nd)
            elif not lk:
                for fld, tag in (("default_stem_angle_deg", "angle"), ("default_stem_clamp_mm", "height")):
                    if (tag == "angle" and p.angle_default) or (tag == "height" and p.height_default):
                        lk = ref(defaults[fld])
                        break
            stem = Cell(f"{p.model} {_n(p.length_mm)} mm" if not needs else f"{p.model} {_n(p.length_mm)} mm, needs measuring", lk)
        # Spacers: assumed for this size, or the default rule.
        sp_link = link(f"frame_sizes|{brand}|{frame_year}|stock_spacer_mm")
        if not sp_link and "spacers" in s.defaults_used:
            sp_link = ref(defaults["default_spacer_mm"])
        spacers = Cell(f"{_n(s.stock_spacer_mm)} mm, up to {_n(s.max_spacer_mm)}", sp_link)
        # Seatpost.
        post = s.seatpost
        if post is None:
            sp = Cell("?")
        elif post.kind == "mast":
            sp = Cell(f"{post.model}, rail {_n(post.min_rail_mm)} to {_n(post.max_rail_mm)} mm")
        else:
            npost = needs_post.get(f"{brand}|{post.model}")
            if npost is not None or post.offset_mm is None or post.min_insertion_mm is None:
                sp = Cell(f"{post.model}, needs measuring", ref(npost) if npost is not None else "")
                needs = True
            else:
                lk = ""
                for fld, flag in ((f"default_seatpost_setback_{post.shape}_mm", post.setback_default),
                                  ("default_seatpost_min_insertion_mm", post.insertion_default)):
                    if flag and not lk:
                        lk = ref(defaults[fld])
                sp = Cell(f"{post.model}, setback {_n(post.offset_mm)} mm", lk)
        m.rows.append(Row(s.size, stack, Cell(_n(s.reach_mm)), Cell(_n(s.head_tube_angle_deg, "°")),
                          Cell(_n(s.seat_tube_angle_deg, "°")), stem, spacers, sp, needs))
    return list(models.values())
