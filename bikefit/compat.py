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
    status: str          # stock, compatible, optional, incompatible
    note: str = ""

    @property
    def label(self):
        return LABEL[self.status]

    @property
    def editable(self):
        return self.status != "stock"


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
    best = {}

    def take(frame_id, table, brand, model, status, note):
        if frame_id is None or status not in RANK or status == "unknown":
            return
        key = (frame_id, C.anchor(table, brand, model))
        old = best.get(key)
        if old is None or RANK[status] < RANK[old.status] or (RANK[status] == RANK[old.status] and not old.note and note):
            best[key] = Answer(status, note or "")

    with conn.cursor() as cur:
        for table in TABLES:
            fk = FK[table]
            cur.execute(f"""SELECT COALESCE(x.frame_id, fs.frame_id), b.name, t.model, x.status, x.notes
                            FROM frame_component_fitments x
                            JOIN {table} t ON t.id = x.{fk} JOIN brands b ON b.id = t.brand_id
                            LEFT JOIN frame_sizes fs ON fs.id = x.frame_size_id
                            WHERE x.{fk} IS NOT NULL""")
            for r in cur.fetchall():
                take(r[0], table, *r[1:3], r[3], r[4])
            cur.execute(f"""SELECT fs.frame_id, b.name, t.model FROM factory_configurations fc
                            JOIN frame_sizes fs ON fs.id = fc.frame_size_id
                            JOIN {table} t ON t.id = fc.{fk} JOIN brands b ON b.id = t.brand_id""")
            for r in cur.fetchall():
                take(r[0], table, r[1], r[2], "stock", "")
    return best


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
    if current is not None and current.status == "stock":
        raise Refused("This part ships on that frame; a factory answer cannot be changed.")
    fk = FK[part.table]
    with conn.cursor() as cur:
        cur.execute("SELECT 1 FROM frames WHERE id = %s", (frame_id,))
        if cur.fetchone() is None:
            raise Refused("That frame is not in the database any more.")
        cur.execute(f"""DELETE FROM frame_component_fitments WHERE frame_id = %s AND {fk} = ANY(%s)
                        AND status <> 'stock'""", (frame_id, part.ids))
        if status != "clear":
            for id_ in part.ids:
                cur.execute(f"""INSERT INTO frame_component_fitments (frame_id, {fk}, status, notes)
                                VALUES (%s, %s, %s, %s)""", (frame_id, id_, status, note or None))
