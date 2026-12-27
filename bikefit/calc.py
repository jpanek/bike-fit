# File: bikefit/calc.py
# Purpose: The fit calculation itself. No database, no printing: plain data in,
#          plain results out, so it can be tested without a database.
#
# Terms (docs/glossary.md): "fitted" H, S are the coordinates from the bike fit.
# "Bicycle" H, S are the coordinates calculated for one bike, size and setup.
# Formulas: docs/fit-methods.md and docs/calculations.md. Lengths in mm, angles
# in degrees, everything measured from the bottom bracket centre.

import dataclasses
import math
from dataclasses import dataclass, field
from typing import Optional

from bikefit.settings import Settings


# -----------------------------------------------------------------------------
# Input data
# -----------------------------------------------------------------------------

@dataclass(frozen=True)
class Fitted:
    hx: float
    hy: float
    sx: float
    sy: float


@dataclass(frozen=True)
class Part:
    """A stem or integrated cockpit of one length."""
    model: str
    length_mm: float
    angle_deg: Optional[float]
    height_mm: Optional[float]
    kind: str = "cockpit"          # "cockpit" or "stem"
    estimated: bool = False        # angle and height are estimates, not Canyon's
    angle_default: bool = False    # the angle was missing and the default rule filled it in
    height_default: bool = False   # the height was missing (separate stem only) and the default rule filled it in
    clamp_mm: Optional[float] = None   # the maker's published clamp / stack height of the steerer clamp (not the part height)


@dataclass(frozen=True)
class Seatpost:
    model: str
    offset_mm: Optional[float]
    length_mm: Optional[float]
    min_insertion_mm: Optional[float]
    max_insertion_mm: Optional[float]
    id: Optional[int] = None
    # A seat mast cap (Trek Madone) instead of a seatpost: the maker gives the saddle rail
    # height range, measured from the bottom bracket along the seat tube line.
    min_rail_mm: Optional[float] = None
    max_rail_mm: Optional[float] = None
    kind: str = "seatpost"         # or "mast"
    shape: str = ""                # "round" (normal round post) or "aero" (the brand's own); from the data
    setback_default: bool = False
    insertion_default: bool = False
    length_default: bool = False


@dataclass
class SizeData:
    frame: str                      # e.g. "Canyon Aeroad CFR 2026"
    model: str                      # e.g. "Aeroad CFR"
    size: str
    stack_mm: Optional[float]
    reach_mm: Optional[float]
    head_tube_angle_deg: Optional[float]
    seat_tube_angle_deg: Optional[float]
    seat_tube_length_mm: Optional[float]
    effective_stack_mm: Optional[float]
    max_spacer_mm: Optional[float]
    parts: list = field(default_factory=list)       # allowed Parts
    stock_part: Optional[Part] = None
    seatpost: Optional[Seatpost] = None                  # the one it ships with
    seatpost_candidates: list = field(default_factory=list)   # other seatposts known to fit this frame
    stock_spacer_mm: Optional[float] = None   # spacers it ships with, if not the maximum
    defaults_used: tuple = ()      # "spacers" and/or "angle": a default rule filled in missing data
    # Only used to draw the bike (bikefit/drawing.py), not by the fit calculation.
    head_tube_length_mm: Optional[float] = None
    chainstay_mm: Optional[float] = None
    wheelbase_mm: Optional[float] = None
    brand: str = ""                       # e.g. "Canyon"; for the results filter, not the calculation
    family: Optional[str] = None          # e.g. "Aeroad" (frames.family)
    type: str = ""                        # frames.type (aero, race, endurance, ...); for the bike type filter
    not_calculated: str = ""              # why this size is kept out of the matches (a front end the numbers can't describe)
    bb_drop_mm: Optional[float] = None    # Canyon's "Bottom Bracket Offset" when the drop column is empty


# -----------------------------------------------------------------------------
# Handlebar position
# -----------------------------------------------------------------------------

def bicycle_h(stack, reach, head_tube_angle, length, angle, height, spacers):
    """Bicycle Hx, Hy for one setup.

    theta = 90 - head tube angle + cockpit angle
    steerer = spacers + height  (height includes the headset cover)
    Hx = reach + length * cos(theta) - steerer * cos(head tube angle)
    Hy = stack + length * sin(theta) + steerer * sin(head tube angle)
    """
    theta = math.radians(90 - head_tube_angle + angle)
    hta = math.radians(head_tube_angle)
    steerer = spacers + height
    hx = reach + length * math.cos(theta) - steerer * math.cos(hta)
    hy = stack + length * math.sin(theta) + steerer * math.sin(hta)
    return hx, hy


def resolve_part(p, settings):
    """The part with the default rules applied to what is missing: the angle (-6 degrees) and the
    height (half the clamp plus the headset cover), for a stem and a one-piece cockpit alike.
    A number the part has of its own, published, estimated or measured, always wins. Where the maker
    publishes the clamp (stack) height but not the part height, that published clamp height replaces
    the default clamp height: height = published clamp / 2 + the headset cover."""
    changes = {}
    if p.angle_deg is None:
        changes.update(angle_deg=settings.default_stem_angle_deg, angle_default=True)
    if p.height_mm is None:
        if p.clamp_mm is not None:
            changes.update(height_mm=p.clamp_mm / 2 + settings.default_headset_cover_mm)
        else:
            changes.update(height_mm=settings.default_stem_clamp_mm / 2 + settings.default_headset_cover_mm,
                           height_default=True)
    return dataclasses.replace(p, **changes) if changes else p


def resolve_post(post, settings):
    """The seatpost with the default rules applied to what is missing: the offset (15 mm), the length (350 mm) and the
    minimum insertion (80 mm, the most 100 mm more), for any seatpost, round or aero. A seat
    mast has neither: it is set by its rail heights."""
    if post is None:
        return post
    changes = {}
    if post.offset_mm is None and post.kind == "seatpost":
        changes.update(offset_mm=settings.default_seatpost_offset_mm, setback_default=True)
    if post.kind == "seatpost" and post.length_mm is None:
        changes.update(length_mm=settings.default_seatpost_length_mm, length_default=True)
    if post.kind == "seatpost" and post.min_insertion_mm is None:
        mn = settings.default_seatpost_min_insertion_mm
        changes.update(min_insertion_mm=mn, insertion_default=True,
                       max_insertion_mm=post.max_insertion_mm if post.max_insertion_mm is not None else mn + 100)
    return dataclasses.replace(post, **changes) if changes else post


def spacer_limits(size, settings):
    """(most spacers allowed, spacers the bike ships with), with the default rule for what is
    missing: both missing -> the default for both; only the maximum missing -> the default, but
    not below the shipped amount; only the shipped amount missing -> the default, but not above
    the maximum."""
    d = settings.default_max_spacer_mm
    mx, st = size.max_spacer_mm, size.stock_spacer_mm
    if mx is None and st is None:
        return d, d
    if mx is None:
        return max(d, st), st
    if st is None:
        return mx, min(d, mx)
    return mx, st


def spacer_options(max_spacer_mm, step_mm):
    """Spacer heights counting down from the maximum in steps, never above it.

    20 -> 20, 15, 10, 5, 0.   18 -> 18, 13, 8, 3.
    """
    out = []
    s = float(max_spacer_mm)
    while s >= -1e-9:
        out.append(round(s, 6))
        s -= step_mm
    return out


@dataclass(frozen=True)
class Setup:
    part: Part
    spacers_mm: float
    hx: float
    hy: float
    gap_hx: float     # bicycle minus fitted
    gap_hy: float

    @property
    def distance(self):
        return math.hypot(self.gap_hx, self.gap_hy)


def all_setups(size, fitted, settings):
    """Every allowed setup of one size: allowed length x allowed spacers.

    Raises ValueError with a plain reason when the size can't be calculated.
    """
    if size.not_calculated:
        raise ValueError(size.not_calculated)
    missing = [name for name, v in (
        ("stack", size.stack_mm), ("reach", size.reach_mm),
        ("head tube angle", size.head_tube_angle_deg)) if v is None]
    if missing:
        raise ValueError("frame data missing: " + ", ".join(missing))
    max_spacer = spacer_limits(size, settings)[0]
    spacers = spacer_options(max_spacer, settings.spacer_step_mm)

    in_range = [p for p in size.parts
                if settings.stem_min_mm <= p.length_mm <= settings.stem_max_mm]
    if not in_range:
        raise ValueError(
            f"no stem or cockpit length between {settings.stem_min_mm:g} and "
            f"{settings.stem_max_mm:g} mm is known for this frame")
    usable = [q for q in (resolve_part(p, settings) for p in in_range) if q.height_mm is not None]
    if not usable:
        models = sorted({p.model for p in in_range})
        raise ValueError(
            f"{', '.join(models)} has no height saved, so bicycle H "
            "can't be calculated")

    setups = []
    for part in usable:
        for sp in spacers:
            hx, hy = bicycle_h(size.stack_mm, size.reach_mm,
                               size.head_tube_angle_deg, part.length_mm,
                               part.angle_deg, part.height_mm, sp)
            setups.append(Setup(part, sp, hx, hy, hx - fitted.hx, hy - fitted.hy))
    return setups


@dataclass
class HandlebarResult:
    ok: bool
    best: Optional[Setup] = None          # closest setup (within tolerance if ok)
    n_within: int = 0
    n_tried: int = 0
    reasons: list = field(default_factory=list)
    spacers: list = field(default_factory=list)
    lengths: list = field(default_factory=list)
    within: list = field(default_factory=list)    # every Setup within tolerance


def check_handlebar(size, fitted, settings):
    setups = all_setups(size, fitted, settings)
    tol_x, tol_y = settings.tol_hx, settings.tol_hy
    within = [s for s in setups
              if abs(s.gap_hx) <= tol_x and abs(s.gap_hy) <= tol_y]
    spacers = sorted({s.spacers_mm for s in setups}, reverse=True)
    lengths = sorted({s.part.length_mm for s in setups})
    if within:
        best = min(within, key=lambda s: (s.distance, s.spacers_mm, s.part.length_mm))
        return HandlebarResult(True, best, len(within), len(setups), [], spacers, lengths, within)

    best = min(setups, key=lambda s: (s.distance, s.spacers_mm, s.part.length_mm))
    reasons = []
    # Which axis can't be reached at all, whatever the other one does?
    ax = min(setups, key=lambda s: abs(s.gap_hx))
    ay = min(setups, key=lambda s: abs(s.gap_hy))
    hx_unreachable = abs(ax.gap_hx) > tol_x
    hy_unreachable = abs(ay.gap_hy) > tol_y
    if hy_unreachable:
        if ay.gap_hy < 0:
            reasons.append(
                f"bar too low: Hy is still {abs(ay.gap_hy):.0f} mm below the fit "
                f"with the maximum {spacers[0]:g} mm of spacers")
        else:
            reasons.append(
                f"bar too high: Hy is still {abs(ay.gap_hy):.0f} mm above the fit "
                f"with the fewest spacers ({spacers[-1]:g} mm)")
    if hx_unreachable:
        if ax.gap_hx < 0:
            reasons.append(
                f"reach too short: Hx is still {abs(ax.gap_hx):.0f} mm short of the "
                f"fit with the longest allowed length ({ax.part.length_mm:g} mm)")
        else:
            reasons.append(
                f"reach too long: Hx is still {abs(ax.gap_hx):.0f} mm beyond the "
                f"fit with the shortest allowed length ({ax.part.length_mm:g} mm)")
    if not reasons:
        reasons.append("Hx and Hy can each be reached on their own, but no "
                       "length and spacer combination gets both within tolerance")
    return HandlebarResult(False, best, 0, len(setups), reasons, spacers, lengths)


# -----------------------------------------------------------------------------
# Saddle position
# -----------------------------------------------------------------------------

@dataclass
class SaddleResult:
    ok: bool
    checked: bool                       # False when data needed for it is missing
    notes: list = field(default_factory=list)      # what is missing, plain words
    reasons: list = field(default_factory=list)    # why it fails
    extension_mm: Optional[float] = None
    insertion_mm: Optional[float] = None
    insertion_range: Optional[tuple] = None
    rail_height_mm: Optional[float] = None      # seat mast bikes: BB to the rails along the seat tube line
    rail_range: Optional[tuple] = None
    sx_bicycle: Optional[float] = None
    rail_shift_mm: Optional[float] = None   # fitted Sx minus bicycle Sx; + = move back
    post: Optional[Seatpost] = None         # the seatpost the numbers above are for
    needs_measuring: bool = False           # seatpost data is missing and no default may be used
    replaced: bool = False                  # True if that is not the seatpost it ships with
    # Setback a seatpost needs so the rails can cover the gap (None if not worked out).
    offset_needed_mm: Optional[float] = None        # with the saddle in the middle of its rails
    offset_range_mm: Optional[tuple] = None         # lowest and highest offset that works


def _check_post(size, fitted, settings, post):
    """Saddle checks for one seatpost. Returns a SaddleResult for that post.

    extension = Sy / sin(sta) - seat tube length   (post showing above the tube)
    insertion = post length - extension
    Sx_bicycle = Sy / tan(sta) + setback * sin(sta)
    """
    res = SaddleResult(ok=True, checked=True, post=post)
    sta_r = math.radians(size.seat_tube_angle_deg)

    # A seatpost we know too little about: no default exists, so the size stays out of the matches.
    if post is not None and post.min_rail_mm is None:
        missing = []
        if post.offset_mm is None:
            missing.append("setback")
        if (post.length_mm is None or post.min_insertion_mm is None or post.max_insertion_mm is None):
            missing.append("minimum insertion")
        if missing:
            res.ok = False
            res.needs_measuring = True
            res.reasons.append("needs measuring: the seatpost's " + " and ".join(missing)
                               + " " + ("is" if len(missing) == 1 else "are") + " not published")
            res.checked = False
            return res

    # Height. A seat mast cap: the rail height (along the seat tube line, at the fitted
    # saddle height) must lie in the range published for that cap.
    if post is not None and post.min_rail_mm is not None:
        rail = fitted.sy / math.sin(sta_r)
        res.rail_height_mm = rail
        res.rail_range = (post.min_rail_mm, post.max_rail_mm)
        slack = settings.saddle_height_tol_mm / math.sin(sta_r)    # the height may be off this much, either way
        if rail + slack >= post.min_rail_mm and rail - slack <= post.max_rail_mm:
            pass
        elif rail < post.min_rail_mm:
            res.ok = False
            res.reasons.append(f"saddle too low: the rails would be at {rail:.0f} mm, "
                               f"the lowest this mast cap reaches is {post.min_rail_mm:g} mm")
        elif rail > post.max_rail_mm:
            res.ok = False
            res.reasons.append(f"saddle too high: the rails would be at {rail:.0f} mm, "
                               f"the highest this mast cap reaches is {post.max_rail_mm:g} mm")
    # Height: seatpost insertion limits.
    elif (size.seat_tube_length_mm is None or post is None or post.length_mm is None
            or post.min_insertion_mm is None or post.max_insertion_mm is None):
        res.notes.append("seat tube length or seatpost insertion limits missing: "
                         "saddle height not checked")
    else:
        ext = fitted.sy / math.sin(sta_r) - size.seat_tube_length_mm
        ins = post.length_mm - ext
        res.extension_mm = ext
        res.insertion_mm = ins
        res.insertion_range = (post.min_insertion_mm, post.max_insertion_mm)
        slack = settings.saddle_height_tol_mm / math.sin(sta_r)    # the height may be off this much, either way
        if ins - slack <= post.max_insertion_mm and ins + slack >= post.min_insertion_mm:
            pass                                                   # some height within the limit works
        elif ins < post.min_insertion_mm:
            res.ok = False
            if ins <= 0:
                res.reasons.append(
                    f"saddle too high: the seatpost is {-ins:.0f} mm too short to "
                    f"reach it (it must also go in at least {post.min_insertion_mm:g} mm)")
            else:
                res.reasons.append(
                    f"saddle too high: the seatpost would be inserted only {ins:.0f} mm "
                    f"(minimum {post.min_insertion_mm:g} mm)")
        elif ins > post.max_insertion_mm:
            res.ok = False
            res.reasons.append(
                f"saddle too low (seat tube too long): the seatpost would have to "
                f"go in {ins:.0f} mm (maximum {post.max_insertion_mm:g} mm)")

    # Fore and aft: setback and the rails.
    if post is None or post.offset_mm is None:
        res.notes.append("seatpost setback missing: saddle position (Sx) not checked")
    else:
        sx_b = fitted.sy / math.tan(sta_r) + post.offset_mm * math.sin(sta_r)
        shift = fitted.sx - sx_b
        res.sx_bicycle = sx_b
        res.rail_shift_mm = shift
        if abs(shift) > settings.saddle_rail_range_mm:
            res.ok = False
            way = "back" if shift > 0 else "forward"
            res.reasons.append(
                f"saddle would have to move {abs(shift):.1f} mm {way} on the rails "
                f"(limit {settings.saddle_rail_range_mm:g} mm)")
    res.checked = (res.extension_mm is not None or res.sx_bicycle is not None
                   or res.rail_height_mm is not None)
    return res


def stock_saddle(size, fitted, settings):
    """The saddle on the bike as it ships: its own seatpost, saddle in the middle of the rails."""
    if size.seat_tube_angle_deg is None:
        return None
    return _check_post(size, fitted, settings, size.seatpost)


def check_saddle(size, fitted, settings):
    """Saddle: can the seatpost reach the fitted saddle height (Sy), and can the
    rails make up the difference in Sx? If the seatpost it ships with can't, other
    seatposts known to fit the frame are tried, and the setback that would work is
    worked out. Nothing is loosened: a size stays out of match unless a seatpost
    in the database does it.
    """
    if size.seat_tube_angle_deg is None:
        return SaddleResult(True, False, ["no seat tube angle: saddle not checked"])
    sta_r = math.radians(size.seat_tube_angle_deg)

    res = _check_post(size, fitted, settings, size.seatpost)
    if res.ok:
        return res

    # Setback needed with the saddle in the middle of its rails, and the range
    # of setbacks the rails can still cover.
    base = fitted.sy / math.tan(sta_r)
    needed = (fitted.sx - base) / math.sin(sta_r)
    half = settings.saddle_rail_range_mm / math.sin(sta_r)
    res.offset_needed_mm = needed
    res.offset_range_mm = (needed - half, needed + half)

    for cand in size.seatpost_candidates:
        r2 = _check_post(size, fitted, settings, cand)
        if r2.ok and r2.checked:
            r2.replaced = True
            r2.offset_needed_mm = res.offset_needed_mm
            r2.offset_range_mm = res.offset_range_mm
            return r2

    # None works. If the rails were the problem, say what offset would fix it.
    rail_fail = any(r.startswith("saddle would have to move") for r in res.reasons)
    if rail_fail:
        lo, hi = res.offset_range_mm
        res.reasons = [
            r if not r.startswith("saddle would have to move") else
            (r + f"; a seatpost with a setback of about {needed:.0f} mm "
                 f"({lo:.0f} to {hi:.0f} mm would do) is needed, and the database "
                 f"has no seatpost with that setback that fits this frame")
            for r in res.reasons]
    return res


# -----------------------------------------------------------------------------
# Adjustments from the bike as it ships
# -----------------------------------------------------------------------------

@dataclass(frozen=True)
class Adjustment:
    """One change to the bike as it ships. Structured, with plain wording.

    kind    spacers, cockpit_length, stem_length, saddle_position, seatpost,
            saddle_height (always shown, not a change), none (nothing to change)
    action  remove, add, change, move_back, move_forward, replace, set, none
    """
    kind: str
    action: str
    from_value: Optional[float] = None
    to_value: Optional[float] = None
    amount_mm: Optional[float] = None
    text: str = ""


def stock_spacers(size, settings):
    """Spacers the bike ships with: the amount stated for the size, else the default rule
    (see spacer_limits)."""
    return spacer_limits(size, settings)[1]


def adjustments_for(size, handlebar, saddle, settings):
    """What to change on the bike as it ships to reach the best setup found.

    The stock setup is the factory cockpit or stem length with the maximum
    spacers and the saddle in the middle of its rails.
    """
    out = []
    b = handlebar.best
    stock = size.stock_part
    noun = "cockpit" if b.part.kind == "cockpit" else "stem"

    # Spacers
    s0 = stock_spacers(size, settings)
    d = s0 - b.spacers_mm
    if abs(d) > 1e-9:
        if d > 0:
            out.append(Adjustment("spacers", "remove", s0, b.spacers_mm, d,
                                  f"remove {d:g} mm of spacers (from {s0:g} to {b.spacers_mm:g} mm)"))
        else:
            out.append(Adjustment("spacers", "add", s0, b.spacers_mm, -d,
                                  f"add {-d:g} mm of spacers (from {s0:g} to {b.spacers_mm:g} mm)"))

    # Cockpit or stem length
    if stock is None:
        out.append(Adjustment(f"{noun}_length", "set", None, b.part.length_mm, None,
                              f"use a {b.part.length_mm:g} mm {noun} (the factory length is not in the database)"))
    elif abs(stock.length_mm - b.part.length_mm) > 1e-9:
        out.append(Adjustment(f"{noun}_length", "change", stock.length_mm, b.part.length_mm,
                              b.part.length_mm - stock.length_mm,
                              f"change the {noun} from {stock.length_mm:g} to {b.part.length_mm:g} mm"))

    # Seatpost and saddle position
    if saddle is not None and saddle.replaced and saddle.post is not None:
        old = size.seatpost.offset_mm if size.seatpost else None
        if saddle.post.kind == "mast":
            out.append(Adjustment("seatpost", "replace", old, saddle.post.offset_mm, None,
                                  f"switch to the {saddle.post.model}"))
        else:
            out.append(Adjustment("seatpost", "replace", old, saddle.post.offset_mm, None,
                                  f"replace the seatpost with the {saddle.post.model} "
                                  f"(setback {saddle.post.offset_mm:g} mm)"))
    if saddle is not None and saddle.rail_shift_mm is not None and abs(saddle.rail_shift_mm) >= 0.5:
        sh = saddle.rail_shift_mm
        way = "back" if sh > 0 else "forward"
        out.append(Adjustment("saddle_position", f"move_{way}", 0.0, sh, abs(sh),
                              f"move the saddle {abs(sh):.0f} mm {way} on its rails (from the middle)"))

    if not out:
        out.append(Adjustment("none", "none", text="no change from the bike as it ships"))

    # The saddle height is always set to the fit; shown, but not a change to the bike.
    if saddle is not None and saddle.insertion_mm is not None:
        out.append(Adjustment("saddle_height", "set", None, saddle.insertion_mm, None,
                              f"set the saddle height: seatpost inserted {saddle.insertion_mm:.0f} mm "
                              f"({saddle.extension_mm:.0f} mm showing)"))
    return out


# -----------------------------------------------------------------------------
# One size, everything
# -----------------------------------------------------------------------------

@dataclass
class SizeResult:
    size: SizeData
    match: bool
    handlebar: Optional[HandlebarResult]
    saddle: Optional[SaddleResult]
    cannot_calculate: Optional[str] = None
    adjustments: list = field(default_factory=list)    # only for a match


def evaluate(size, fitted, settings):
    try:
        hb = check_handlebar(size, fitted, settings)
    except ValueError as e:
        return SizeResult(size, False, None, None, cannot_calculate=str(e))
    sd = check_saddle(size, fitted, settings)
    match = hb.ok and sd.ok
    adj = adjustments_for(size, hb, sd, settings) if match else []
    return SizeResult(size, match, hb, sd, adjustments=adj)


# -----------------------------------------------------------------------------
# Effective-stack check (stock setup only; not a bicycle H)
# -----------------------------------------------------------------------------

@dataclass
class StockCheck:
    hx: float
    hy: float
    hy_effective_check: Optional[float]
    difference: Optional[float]      # bicycle Hy minus the check
    spacers_mm: float
    part: Part
    note: str = ""


def stock_check(size, settings):
    """Bicycle H of the stock setup (maximum spacers, factory length) and its
    difference from effective stack minus the offset. None if not possible."""
    p = size.stock_part
    if p is not None:
        p = resolve_part(p, settings)
    if (p is None or p.height_mm is None
            or size.stack_mm is None or size.reach_mm is None
            or size.head_tube_angle_deg is None):
        return None
    sp = stock_spacers(size, settings)
    hx, hy = bicycle_h(size.stack_mm, size.reach_mm, size.head_tube_angle_deg,
                       p.length_mm, p.angle_deg, p.height_mm, sp)
    chk = diff = None
    note = ""
    if size.frame in settings.effective_check_skip_frames:
        note = "check does not apply (effective stack defined differently)"
    elif size.effective_stack_mm is not None:
        chk = size.effective_stack_mm - settings.effective_stack_offset_mm
        diff = hy - chk
    return StockCheck(hx, hy, chk, diff, sp, p, note)


def evaluate_all(sizes, fitted, settings):
    """Evaluate every size. The one call a web app needs after loading sizes."""
    return [evaluate(s, fitted, settings) for s in sizes]


def result_to_dict(r):
    """A SizeResult as plain dicts and numbers, ready for json.dumps (a web API)."""
    from dataclasses import asdict
    d = {"frame": r.size.frame, "size": r.size.size, "match": r.match,
         "cannot_calculate": r.cannot_calculate}
    if r.handlebar:
        hb = r.handlebar
        d["handlebar"] = {"ok": hb.ok, "reasons": hb.reasons,
                          "n_within": hb.n_within, "n_tried": hb.n_tried}
        if hb.best:
            b = hb.best
            d["handlebar"]["best"] = {
                "part": asdict(b.part), "spacers_mm": b.spacers_mm,
                "hx": b.hx, "hy": b.hy, "gap_hx": b.gap_hx, "gap_hy": b.gap_hy}
    if r.saddle:
        d["saddle"] = asdict(r.saddle)
    d["adjustments"] = [asdict(a) for a in r.adjustments]
    return d
