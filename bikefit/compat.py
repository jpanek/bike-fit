# File: bikefit/compat.py
# Purpose: Which cockpit, stem and seatpost goes on which frame, for the Compatibility page and
#          the pop-up of a part. An answer comes from the factory builds (stock), from the
#          compatibility table (stock, compatible, optional, incompatible) or is missing, which
#          means "not known", never "does not fit". Only an answer given for a whole frame model is
#          written here: "fits" or "does not fit". No web code.

from dataclasses import dataclass

from bikefit import components as C

# Strongest answer first. When a part has several records (its lengths) with different answers for
# one frame, the strongest one counts.
RANK = {"stock": 0, "compatible": 1, "optional": 2, "incompatible": 3, "unknown": 4}
LABEL = {"stock": "Stock", "compatible": "Fits", "optional": "Optional", "incompatible": "Doesn't fit", "unknown": "Not known"}
KIND_LABEL = {t: label for t, _, label in C.KINDS}
KIND_SINGULAR = {t: k for t, k, _ in C.KINDS}
FK = C.FK
TABLES = [t for t, _, _ in C.KINDS]


@dataclass
class Part:
    table: str
    brand: str
    model: str
    ids: list
    lengths: list

    @property
    def anchor(self):
        return C.anchor(self.table, self.brand, self.model)

    @property
    def kind(self):
        return KIND_SINGULAR[self.table]

    @property
    def name(self):
        return self.model


@dataclass
class Frame:
    id: int
    brand: str
    name: str            # "Aeroad CFR 2026"

    @property
    def label(self):
        return f"{self.brand} {self.name}"


@dataclass
class Answer:
    status: str          # the strongest answer over the lengths: stock, compatible, optional, incompatible
    note: str = ""
    text: str = ""       # "Stock 90-120, fits 130-140" when the answer differs by length
    stock_ids: frozenset = frozenset()   # the records (lengths) of the part that ship on the frame
    partial: bool = False                # some record of the part does not ship on the frame

    @property
    def label(self):
        return self.text or LABEL[self.status]

    @property
    def editable(self):
        """A stock answer is a fact of the bike; what is left of the part can still be answered."""
        return self.status != "stock" or self.partial


def _runs(lengths, every):
    """'90-120, 140' : the lengths as ranges over the part's own list of lengths."""
    out, run = [], []
    for v in every:
        if v in lengths:
            run.append(v)
        elif run:
            out.append(run); run = []
    if run:
        out.append(run)
    f = lambda v: f"{v:g}"
    return ", ".join(f(r[0]) if len(r) == 1 else f"{f(r[0])}\u2013{f(r[-1])}" for r in out)


def _text(groups, every):
    """The answer by length. groups: [(status, lengths)] strongest first, each length once. Empty
    for a part with a single length, or when one answer covers every length."""
    groups = [(st, ls) for st, ls in groups if ls]
    if len(every) < 2 or not groups or (len(groups) == 1 and len(groups[0][1]) == len(every)):
        return ""
    return ", ".join(f"{(LABEL[st] if i == 0 else LABEL[st].lower())} {_runs(ls, every)}"
                     for i, (st, ls) in enumerate(groups))


def load_frames(conn):
    with conn.cursor() as cur:
        cur.execute("""SELECT f.id, b.name, f.model || ' ' || f.model_year FROM frames f
                       JOIN brands b ON b.id = f.brand_id ORDER BY b.name, f.model, f.model_year""")
        return [Frame(*r) for r in cur.fetchall()]


def load_parts(conn):
    """Every cockpit, stem and seatpost as one entry per brand and model (its lengths are one part)."""
    out = []
    with conn.cursor() as cur:
        for table in TABLES:
            cur.execute(f"""SELECT t.id, b.name, t.model, t.length_mm FROM {table} t
                            JOIN brands b ON b.id = t.brand_id ORDER BY b.name, t.model, t.length_mm, t.id""")
            groups = {}
            for id_, brand, model, length in cur.fetchall():
                groups.setdefault((brand, model), []).append((id_, length))
            for (brand, model), rows in groups.items():
                out.append(Part(table, brand, model, [r[0] for r in rows],
                                sorted({float(r[1]) for r in rows if r[1] is not None})))
    return out


def load_answers(conn):
    """{(frame id, part anchor): Answer}, from the factory builds and the compatibility table."""
    by_id, every, ids_of = {}, {}, {}      # record id -> length, anchor -> all lengths, anchor -> record ids
    seen = {}                               # (frame id, anchor) -> {status: {record id}}
    notes = {}

    with conn.cursor() as cur:
        for table in TABLES:
            cur.execute(f"SELECT t.id, b.name, t.model, t.length_mm FROM {table} t JOIN brands b ON b.id = t.brand_id")
            for id_, brand, model, length in cur.fetchall():
                anchor = C.anchor(table, brand, model)
                by_id[(table, id_)] = (anchor, None if length is None else float(length))
                ids_of.setdefault(anchor, set()).add((table, id_))
                if length is not None:
                    every.setdefault(anchor, set()).add(float(length))

        def take(frame_id, table, id_, status, note):
            if frame_id is None or status not in RANK or status == "unknown" or (table, id_) not in by_id:
                return
            key = (frame_id, by_id[(table, id_)][0])
            seen.setdefault(key, {}).setdefault(status, set()).add((table, id_))
            old = notes.get(key)
            if note and (old is None or RANK[status] < old[0] or (RANK[status] == old[0] and not old[1])):
                notes[key] = (RANK[status], note)

        for table in TABLES:
            fk = FK[table]
            cur.execute(f"""SELECT COALESCE(x.frame_id, fs.frame_id), x.{fk}, x.status, x.notes
                            FROM frame_component_fitments x LEFT JOIN frame_sizes fs ON fs.id = x.frame_size_id
                            WHERE x.{fk} IS NOT NULL""")
            for r in cur.fetchall():
                take(r[0], table, r[1], r[2], r[3])
            cur.execute(f"""SELECT fs.frame_id, fc.{fk} FROM factory_configurations fc
                            JOIN frame_sizes fs ON fs.id = fc.frame_size_id WHERE fc.{fk} IS NOT NULL""")
            for r in cur.fetchall():
                take(r[0], table, r[1], "stock", "")

    out = {}
    for key, by_status in seen.items():
        anchor = key[1]
        status = min(by_status, key=lambda st: RANK[st])
        stock = frozenset(by_status.get("stock", ()))
        claimed, groups = set(), []
        for st in sorted(by_status, key=lambda st: RANK[st]):
            mine = by_status[st] - claimed
            claimed |= mine
            groups.append((st, {by_id[i][1] for i in mine if by_id[i][1] is not None}))
        out[key] = Answer(status, notes.get(key, (0, ""))[1], _text(groups, sorted(every.get(anchor, ()))),
                          frozenset(i[1] for i in stock), bool(ids_of[anchor] - stock))
    return out


def source_url(conn, part):
    with conn.cursor() as cur:
        cur.execute(f"SELECT source_url FROM {part.table} WHERE id = ANY(%s) AND source_url IS NOT NULL LIMIT 1", (part.ids,))
        row = cur.fetchone()
    return row[0] if row else ""


class Refused(ValueError):
    """An answer that cannot be written; the message says why."""


def set_answer(conn, part, frame_id, status, note):
    """Record 'fits' or 'does not fit' for every record of the part on a frame model, or take the
    answer back ('clear'). A stock answer is a fact of the bike and is never changed here."""
    if status not in ("compatible", "incompatible", "clear"):
        raise Refused("Choose fits or does not fit.")
    note = (note or "").strip()
    if len(note) > 300:
        raise Refused("Keep the note under 300 characters.")
    current = load_answers(conn).get((frame_id, part.anchor))
    stock_ids = current.stock_ids if current is not None else frozenset()
    ids = [i for i in part.ids if i not in stock_ids]        # what ships on the frame keeps its answer
    if not ids:
        raise Refused("This part ships on that frame; a factory answer cannot be changed.")
    fk = FK[part.table]
    with conn.cursor() as cur:
        cur.execute("SELECT 1 FROM frames WHERE id = %s", (frame_id,))
        if cur.fetchone() is None:
            raise Refused("That frame is not in the database any more.")
        cur.execute(f"""DELETE FROM frame_component_fitments WHERE frame_id = %s AND {fk} = ANY(%s)
                        AND status <> 'stock'""", (frame_id, ids))
        if status != "clear":
            for id_ in ids:
                cur.execute(f"""INSERT INTO frame_component_fitments (frame_id, {fk}, status, notes)
                                VALUES (%s, %s, %s, %s)""", (frame_id, id_, status, note or None))
