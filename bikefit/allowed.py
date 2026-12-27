# File: bikefit/allowed.py
# Purpose: The one place that says which cockpit, stem, handlebar and seatpost may go on a frame size. The matching
#          (data.py), the Compatibility page and the pop-up of a part (compat.py) all ask this module, so they cannot
#          disagree. No web code.
#
# The rules, in order, for one part on one frame size:
#   1. It ships with the size (a factory build of that size has it)            -> "stock"
#   2. The compatibility table has an answer for this size                      -> that answer
#   3. The compatibility table has an answer for the whole frame model          -> that answer
#   4. Nothing                                                                  -> not known (None), and not allowed
# An answer for a size always beats one for the whole frame, whatever the order the rows were written in. A part that
# ships with a size is allowed even when a whole-frame row says it does not fit (the build is a fact of the bike).
# Only "stock" and "compatible" allow a part; "incompatible" and not known do not. Other lengths of a part that ships
# on the frame are NOT allowed until a row says so: the table and the factory builds are the only sources.

from dataclasses import dataclass

KINDS = ("cockpit", "stem", "handlebar", "seatpost")
TABLE = {"cockpit": "cockpits", "stem": "stems", "handlebar": "handlebars", "seatpost": "seatposts"}
STOCK, FITS, DOES_NOT_FIT = "stock", "compatible", "incompatible"
ALLOWS = (STOCK, FITS)


@dataclass(frozen=True)
class Answer:
    status: str          # stock, compatible, incompatible
    scope: str           # build, size, frame
    note: str = ""
    basis: str = ""


class Rules:
    """Everything needed to answer, read once from the database. Plain dicts, so a test can build one by hand."""

    def __init__(self, builds, size_rows, frame_rows, frame_sizes):
        # builds: {size_id: [ {kind: part id} ... ]} in the order of use (the reference build first)
        # size_rows: {size_id: {(kind, id): Answer}}, frame_rows: {frame_id: {(kind, id): Answer}}
        # frame_sizes: {frame_id: [size ids]}
        self.builds = builds
        self.size_rows = size_rows
        self.frame_rows = frame_rows
        self.frame_sizes = frame_sizes

    # -- one part on one size -----------------------------------------------------------------------------------------
    def answer(self, size_id, frame_id, kind, part_id):
        key = (kind, part_id)
        for build in self.builds.get(size_id, ()):
            if build.get(kind) == part_id:
                return Answer(STOCK, "build")
        a = self.size_rows.get(size_id, {}).get(key)
        if a is not None:
            return a
        return self.frame_rows.get(frame_id, {}).get(key)

    def allowed(self, size_id, frame_id, kind):
        """Ids of the parts of this kind that may go on the size."""
        ids = {b[kind] for b in self.builds.get(size_id, ()) if b.get(kind) is not None}
        keys = set(self.frame_rows.get(frame_id, {})) | set(self.size_rows.get(size_id, {}))
        for k, pid in keys:
            if k == kind and pid not in ids:
                a = self.answer(size_id, frame_id, kind, pid)
                if a is not None and a.status in ALLOWS:
                    ids.add(pid)
        return ids

    # -- the reference (stock) setup of a size ------------------------------------------------------------------------------
    def reference_front_end(self, size_id):
        """(kind, id) of the cockpit or stem of the reference build: the build marked as the reference, else the first
        loaded. Explicit and stable (builds arrive ordered by is_reference, then id)."""
        for b in self.builds.get(size_id, ()):
            for kind in ("cockpit", "stem"):
                if b.get(kind) is not None:
                    return kind, b[kind]
        return None

    def reference_seatpost(self, size_id):
        for b in self.builds.get(size_id, ()):
            if b.get("seatpost") is not None:
                return b["seatpost"]
        return None

    # -- one part on a whole frame model (the Compatibility page and the pop-up) ------------------------------------------
    def frame_answer(self, frame_id, kind, part_id):
        """The answer for a part on a frame model: stock if any size ships it, else fits if the table says so for the
        frame or for any size, else does not fit if the table says so, else None (not known)."""
        found = [self.answer(s, frame_id, kind, part_id) for s in self.frame_sizes.get(frame_id, ())]
        found = [a for a in found if a is not None]
        if not found:
            a = self.frame_rows.get(frame_id, {}).get((kind, part_id))
            return a
        for status in (STOCK, FITS, DOES_NOT_FIT):
            hits = [a for a in found if a.status == status]
            if hits:
                # the note of a whole-frame row, if there is one, reads better than a size row's
                framed = self.frame_rows.get(frame_id, {}).get((kind, part_id))
                if framed is not None and framed.status == status:
                    return Answer(status, hits[0].scope, framed.note, framed.basis)
                return hits[0]
        return None


def load_rules(conn):
    """Read the factory builds and the compatibility table."""
    builds, size_rows, frame_rows, frame_sizes = {}, {}, {}, {}
    with conn.cursor() as cur:
        cur.execute("SELECT id, frame_id FROM frame_sizes ORDER BY id")
        for sid, fid in cur.fetchall():
            frame_sizes.setdefault(fid, []).append(sid)
        cur.execute("""SELECT frame_size_id, cockpit_id, stem_id, handlebar_id, seatpost_id FROM factory_configurations
                       ORDER BY frame_size_id, is_reference DESC, id""")
        for sid, c, s, h, p in cur.fetchall():
            builds.setdefault(sid, []).append({"cockpit": c, "stem": s, "handlebar": h, "seatpost": p})
        cur.execute("""SELECT frame_id, frame_size_id, cockpit_id, stem_id, handlebar_id, seatpost_id, status, notes, basis
                       FROM frame_component_fitments ORDER BY id""")
        for fid, sid, c, s, h, p, status, note, basis in cur.fetchall():
            for kind, pid in (("cockpit", c), ("stem", s), ("handlebar", h), ("seatpost", p)):
                if pid is None:
                    continue
                if sid is not None:
                    size_rows.setdefault(sid, {})[(kind, pid)] = Answer(status, "size", note or "", basis)
                else:
                    frame_rows.setdefault(fid, {})[(kind, pid)] = Answer(status, "frame", note or "", basis)
    return Rules(builds, size_rows, frame_rows, frame_sizes)
