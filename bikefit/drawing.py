# File: bikefit/drawing.py
# Purpose: The side-view drawing of a bike in its adjusted setup, drawn to scale
#          from the database geometry. Plain numbers in, an SVG string out; no
#          database and no web code.
#
# Coordinates are millimetres from the bottom bracket centre, x forward and y up
# (the same as bicycle H and S, docs/glossary.md). Saddle x is stored positive
# behind the bottom bracket, so it is drawn at -Sx.
#
# A part is drawn only when the numbers it needs are in the database. Nothing is
# guessed, with two stated exceptions: the wheel radius (700c rim of 622 mm plus
# a 28 mm tyre, because the database says "28 inch" but not the tyre) and the
# saddle outline (a plain 250 mm bar around the rail centre).

import math
from dataclasses import dataclass, field

from bikefit.calc import bicycle_h

WHEEL_RADIUS_MM = 622 / 2 + 28
SADDLE_HALF_LENGTH_MM = 125
SADDLE_THICKNESS_MM = 25


@dataclass
class Drawing:
    lines: list = field(default_factory=list)     # (x1, y1, x2, y2, css class)
    circles: list = field(default_factory=list)   # (cx, cy, r, css class)
    labels: list = field(default_factory=list)    # (x, y, text, css class)
    points: dict = field(default_factory=dict)    # named points in mm, for checks


def _have(*values):
    return all(v is not None for v in values)


def build(size, setup, saddle, fitted):
    """The drawing of one size in the setup `setup` (a calc.Setup), with the
    saddle result `saddle` (calc.SaddleResult or None) and the fitted H, S."""
    d = Drawing()
    hta = math.radians(size.head_tube_angle_deg)
    stack, reach = size.stack_mm, size.reach_mm
    head_top = (reach, stack)

    # Cockpit: up the steerer through the spacers and stem height, then along the stem.
    part = setup.part
    steerer = setup.spacers_mm + part.height_mm
    clamp = (reach - steerer * math.cos(hta), stack + steerer * math.sin(hta))
    theta = math.radians(90 - size.head_tube_angle_deg + part.angle_deg)
    h = (clamp[0] + part.length_mm * math.cos(theta), clamp[1] + part.length_mm * math.sin(theta))
    d.lines += [(*head_top, *clamp, "cockpit"), (*clamp, *h, "cockpit")]
    d.circles.append((*h, 9, "bar"))
    d.points.update(H_bicycle=h, H_fitted=(fitted.hx, fitted.hy))

    # Frame: head tube, down tube, fork.
    head_bottom = None
    if _have(size.head_tube_length_mm):
        n = size.head_tube_length_mm
        head_bottom = (reach + n * math.cos(hta), stack - n * math.sin(hta))
        d.lines += [(*head_top, *head_bottom, "frame"), (0, 0, *head_bottom, "frame")]

    # Rear and front axle from chainstay, wheelbase and bottom bracket drop.
    rear = front = None
    if _have(size.chainstay_mm, size.wheelbase_mm, size.bb_drop_mm) and size.chainstay_mm > size.bb_drop_mm:
        rear = (-math.sqrt(size.chainstay_mm ** 2 - size.bb_drop_mm ** 2), size.bb_drop_mm)
        front = (rear[0] + size.wheelbase_mm, size.bb_drop_mm)
        d.lines.append((0, 0, *rear, "frame"))
        d.circles += [(*rear, WHEEL_RADIUS_MM, "wheel"), (*front, WHEEL_RADIUS_MM, "wheel")]
        if head_bottom:
            d.lines.append((*head_bottom, *front, "frame"))

    # Seat tube, top tube, seat stay, seatpost.
    sta = size.seat_tube_angle_deg
    seat_top = None
    if _have(sta, size.seat_tube_length_mm):
        a = math.radians(sta)
        seat_top = (-size.seat_tube_length_mm * math.cos(a), size.seat_tube_length_mm * math.sin(a))
        d.lines += [(0, 0, *seat_top, "frame"), (*seat_top, *head_top, "frame")]
        if rear:
            d.lines.append((*rear, *seat_top, "frame"))

    # Saddle: the fitted S is reached on the rails, so the saddle is drawn there.
    s = (-fitted.sx, fitted.sy)
    d.points["S_fitted"] = s
    if sta is not None:
        a = math.radians(sta)
        post_top = (-fitted.sy / math.tan(a), fitted.sy)
        d.points["post_top"] = post_top
        if seat_top:
            d.lines.append((*seat_top, *post_top, "post"))
        d.lines.append((*post_top, *s, "post"))
        if saddle is not None and saddle.sx_bicycle is not None:
            d.points["S_bicycle"] = (-saddle.sx_bicycle, fitted.sy)
    d.lines.append((s[0] - SADDLE_HALF_LENGTH_MM, s[1] + SADDLE_THICKNESS_MM,
                    s[0] + SADDLE_HALF_LENGTH_MM, s[1] + SADDLE_THICKNESS_MM, "saddle"))
    d.lines.append((*s, s[0], s[1] + SADDLE_THICKNESS_MM, "saddle"))

    # Fitted H and S, in yellow.
    d.circles += [(fitted.hx, fitted.hy, 16, "fitted"), (s[0], s[1], 16, "fitted")]
    d.labels += [(fitted.hx + 24, fitted.hy + 52, "H", "mark"), (s[0] + 28, s[1] - 34, "S", "mark")]
    return d


def to_svg(d, margin=50, css_class="bike-svg"):
    """The drawing as an inline SVG string. Strokes stay thin at any size (CSS)."""
    xs, ys = [], []
    for x1, y1, x2, y2, _ in d.lines:
        xs += [x1, x2]; ys += [y1, y2]
    for cx, cy, r, _ in d.circles:
        xs += [cx - r, cx + r]; ys += [cy - r, cy + r]
    x0, x1_ = min(xs) - margin, max(xs) + margin
    y0, y1_ = min(ys) - margin, max(ys) + margin
    f = lambda v: f"{v:.1f}"
    out = [f'<svg class="{css_class}" viewBox="{f(x0)} {f(-y1_)} {f(x1_ - x0)} {f(y1_ - y0)}" '
           'role="img" aria-label="Side view of the bike in the adjusted setup">']
    for ax, ay, bx, by, cls in d.lines:
        out.append(f'<line class="{cls}" x1="{f(ax)}" y1="{f(-ay)}" x2="{f(bx)}" y2="{f(-by)}"/>')
    for cx, cy, r, cls in d.circles:
        out.append(f'<circle class="{cls}" cx="{f(cx)}" cy="{f(-cy)}" r="{f(r)}"/>')
    for x, y, text, cls in d.labels:
        out.append(f'<text class="{cls}" x="{f(x)}" y="{f(-y)}">{text}</text>')
    out.append("</svg>")
    return "".join(out)


def schematic_svg():
    """A generic bike with H and S and the lengths Hx, Hy, Sx, Sy marked, for the
    form. Illustrative numbers, not any real bike. Each dimension line has a class
    d-hx, d-hy, d-sx, d-sy so the page can highlight the one being typed."""
    from bikefit.calc import Part, Setup, SizeData
    size = SizeData(frame="", model="", size="", stack_mm=570, reach_mm=395, head_tube_angle_deg=73.0,
                    seat_tube_angle_deg=73.5, seat_tube_length_mm=520, effective_stack_mm=None,
                    max_spacer_mm=20, head_tube_length_mm=150, chainstay_mm=410,
                    wheelbase_mm=990, bb_drop_mm=70)
    part = Part("", 100, -10, 43)
    hx, hy = bicycle_h(size.stack_mm, size.reach_mm, size.head_tube_angle_deg, 100, -10, 43, 10)
    from bikefit.calc import Fitted
    fitted = Fitted(hx, hy, 215, 700)
    d = build(size, Setup(part, 10, hx, hy, 0, 0), None, fitted)
    d.circles = [c for c in d.circles if c[3] != "fitted"]
    d.labels = []
    sx, sy = -fitted.sx, fitted.sy
    d.lines += [(0, 0, hx, 0, "dim d-hx"), (hx, 0, hx, hy, "dim d-hy"),
                (0, 0, sx, 0, "dim d-sx"), (sx, 0, sx, sy, "dim d-sy")]
    d.circles += [(0, 0, 10, "bb"), (hx, hy, 18, "pt pt-h"), (sx, sy, 18, "pt pt-s")]
    d.labels += [(hx / 2, 28, "Hx", "dimtext d-hx"), (hx + 30, hy / 2, "Hy", "dimtext d-hy"),
                 (sx / 2, 28, "Sx", "dimtext d-sx"), (sx - 30, sy / 2, "Sy", "dimtext d-sy dimtext-end"),
                 (0, -42, "BB", "dimtext")]
    return to_svg(d, margin=70, css_class="schematic")


# -----------------------------------------------------------------------------
# A neutral road bike around the fitted S and H (the faint drawing on the dashboard)
# -----------------------------------------------------------------------------

@dataclass(frozen=True)
class Typical:
    """Typical road bike values, used only for the neutral drawing. Not any real bike,
    and not used by the fit calculation. All of them in one place."""
    seat_tube_angle_deg: float = 73.5      # used when the line from the BB to S is too slack or too steep
    seat_tube_angle_range: tuple = (71.0, 76.0)    # the BB-to-S line is used as it is inside this range
    head_tube_angle_deg: float = 73.0
    head_tube_length_mm: float = 150.0
    stem_length_mm: float = 100.0
    stem_angle_deg: float = -10.0          # as the cockpit angle in calc.Part
    stem_height_mm: float = 40.0
    spacers_mm: float = 15.0
    fork_rake_mm: float = 45.0
    chainstay_mm: float = 410.0
    bb_drop_mm: float = 70.0
    crank_mm: float = 172.5
    seat_tube_share: float = 0.72          # seat tube height as a share of the saddle height
    min_post_showing_mm: float = 90.0


TYPICAL = Typical()


def neutral_bike(fitted, t=TYPICAL):
    """A believable road bike drawn through the fitted points: bottom bracket at the
    origin, the saddle clamp exactly at S, the bar centre exactly at H. The frame is
    worked back from them with the typical values in `t`. Returns a Drawing with only
    lines and circles (classes frame, wheel, cockpit, post, saddle, bar, crank)."""
    d = Drawing()
    cos, sin, rad = math.cos, math.sin, math.radians
    s = (-fitted.sx, fitted.sy)
    h = (fitted.hx, fitted.hy)

    # Seat tube: along the line to S when that looks like a real bike, else a typical
    # angle with a short setback at the top of the post.
    ang = math.degrees(math.atan2(s[1], -s[0]))
    sta = rad(ang if t.seat_tube_angle_range[0] <= ang <= t.seat_tube_angle_range[1] else t.seat_tube_angle_deg)
    post_top = (-s[1] / math.tan(sta), s[1])

    # Cockpit and head tube, worked back from H.
    hta = rad(t.head_tube_angle_deg)
    theta = rad(90 - t.head_tube_angle_deg + t.stem_angle_deg)
    clamp = (h[0] - t.stem_length_mm * cos(theta), h[1] - t.stem_length_mm * sin(theta))
    steerer = t.spacers_mm + t.stem_height_mm
    head_top = (clamp[0] + steerer * cos(hta), clamp[1] - steerer * sin(hta))
    head_bottom = (head_top[0] + t.head_tube_length_mm * cos(hta), head_top[1] - t.head_tube_length_mm * sin(hta))

    # Fork down to an axle that sits at the bottom bracket drop, so the wheel touches the ground
    # at the same level as the rear one.
    fork = (head_bottom[1] + t.fork_rake_mm * cos(hta) - t.bb_drop_mm) / sin(hta)
    front = (head_bottom[0] + fork * cos(hta) + t.fork_rake_mm * sin(hta), t.bb_drop_mm)
    rear = (-math.sqrt(t.chainstay_mm ** 2 - t.bb_drop_mm ** 2), t.bb_drop_mm)

    # Seat tube top: near the top tube, but never so high that no post shows.
    top_y = min(head_top[1] + 20, s[1] - t.min_post_showing_mm)
    seat_top = (-top_y / math.tan(sta), top_y)

    d.lines += [
        (0, 0, *seat_top, "frame"), (*seat_top, *head_top, "frame"), (0, 0, *head_bottom, "frame"),
        (*head_top, *head_bottom, "frame"), (*head_bottom, *front, "frame"),
        (0, 0, *rear, "frame"), (*seat_top, *rear, "frame"),
        (*head_top, *clamp, "cockpit"), (*clamp, *h, "cockpit"),
        (*seat_top, *post_top, "post"), (*post_top, *s, "post"),
        (s[0] - SADDLE_HALF_LENGTH_MM, s[1] + SADDLE_THICKNESS_MM, s[0] + SADDLE_HALF_LENGTH_MM, s[1] + SADDLE_THICKNESS_MM, "saddle"),
        (*s, s[0], s[1] + SADDLE_THICKNESS_MM, "saddle"),
    ]
    for a in (-70, 110):                                      # two cranks, opposite each other
        d.lines.append((0.0, 0.0, t.crank_mm * cos(rad(a)), t.crank_mm * sin(rad(a)), "crank"))
    d.circles += [(*rear, WHEEL_RADIUS_MM, "wheel"), (*front, WHEEL_RADIUS_MM, "wheel"), (*h, 9, "bar")]
    d.points.update(BB=(0.0, 0.0), S=s, H=h, rear_axle=rear, front_axle=front, head_top=head_top, seat_top=seat_top)
    return d
