# File: tools/estimate_cockpit_geometry.py
# Purpose: Estimate the stem angle and clamp height of an integrated cockpit
#          from the manufacturer's effective stack and reach. Method and
#          assumptions: docs/cockpit-estimates.md. Read-only: changes nothing.
#
# Example:
#   python tools/estimate_cockpit_geometry.py "Aeroad CFR" "Endurace CF SLX" \
#       --cockpit "CP0048 PACE T-Bar" --exclude "Endurace CF SLX:2XL"
#
# --cockpit also accepts a stem model (e.g. ST0035) for bikes with a separate stem
# whose length is the cockpit length; the handlebar is assumed to be level.
#
# Each frame is a model name from the frames table. All frames given must use
# the same cockpit model, so that one angle fits all of them.

import argparse
import sys
from math import cos, radians, sin, sqrt
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from bikefit.db import get_connection

QUERY = """
SELECT fs.size, fs.stack_mm, fs.reach_mm, fs.head_tube_angle_deg,
       fs.effective_stack_mm, fs.effective_reach_mm, fs.max_spacer_height_mm,
       c.length_mm
FROM frames f
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN factory_configurations fc ON fc.frame_size_id = fs.id
JOIN (SELECT id, model, length_mm, 'cockpit' AS kind FROM cockpits
      UNION ALL
      SELECT id, model, length_mm, 'stem' FROM stems) c
  ON (c.kind = 'cockpit' AND c.id = fc.cockpit_id)
  OR (c.kind = 'stem' AND c.id = fc.stem_id)
WHERE f.model = %s AND c.model = %s
  AND fs.stack_mm IS NOT NULL AND fs.reach_mm IS NOT NULL
  AND fs.effective_stack_mm IS NOT NULL AND fs.effective_reach_mm IS NOT NULL
  AND fs.head_tube_angle_deg IS NOT NULL AND c.length_mm IS NOT NULL
ORDER BY fs.stack_mm
"""


def steerer_frame(row):
    """Effective point relative to the head tube top, in the steerer's own
    axes: 'along' is up the steerer, 'across' is forward, square to it."""
    _, stack, reach, hta, eff_stack, eff_reach, _, length = row
    a = radians(hta)
    dx, dy = eff_reach - reach, eff_stack - stack
    return -dx * cos(a) + dy * sin(a), dx * sin(a) + dy * cos(a), length


def fit_angle(frames):
    """Find the angle s that best explains along = k + L sin s and
    across = c + L cos s, with k and c free (one pair per frame)."""

    def sum_sq(s_deg):
        s, total = radians(s_deg), 0.0
        for rows in frames.values():
            pts = [steerer_frame(r) for r in rows]
            k = sum(a - l * sin(s) for a, _, l in pts) / len(pts)
            c = sum(x - l * cos(s) for _, x, l in pts) / len(pts)
            total += sum((a - k - l * sin(s)) ** 2 + (x - c - l * cos(s)) ** 2
                         for a, x, l in pts)
        return total

    grid = [-30 + i * 0.01 for i in range(0, 3501)]
    values = [sum_sq(g) for g in grid]
    best = min(range(len(grid)), key=values.__getitem__)
    n_points = 2 * sum(len(r) for r in frames.values())
    dof = n_points - (1 + 2 * len(frames))
    one_sigma_sq = values[best] / dof if dof > 0 else float("nan")
    inside = [g for g, v in zip(grid, values) if v <= values[best] + one_sigma_sq]
    return grid[best], min(inside), max(inside), sqrt(values[best] / n_points), dof


def max_residual(frames, s_deg):
    s, worst = radians(s_deg), 0.0
    for rows in frames.values():
        pts = [steerer_frame(r) for r in rows]
        k = sum(a - l * sin(s) for a, _, l in pts) / len(pts)
        c = sum(x - l * cos(s) for _, x, l in pts) / len(pts)
        for a, x, l in pts:
            worst = max(worst, abs(a - k - l * sin(s)), abs(x - c - l * cos(s)))
    return worst


def clamp_height(row, s_deg, bar_offset):
    """Frame top to cockpit centreline at the steerer, spacers taken out."""
    _, stack, _, hta, eff_stack, _, spacer, length = row
    rise_angle = radians(90 - hta + s_deg)
    along = (eff_stack - bar_offset - stack - length * sin(rise_angle)) / sin(radians(hta))
    return along - (spacer if spacer is not None else 0.0)


def main():
    p = argparse.ArgumentParser(description="Estimate the stem angle and clamp height of an integrated cockpit from effective stack and reach.")
    p.add_argument("frames", nargs="+", help="frame model names, e.g. 'Aeroad CFR'")
    p.add_argument("--cockpit", required=True, help="cockpit model, e.g. 'CP0048 PACE T-Bar'")
    p.add_argument("--bar-offset", type=float, default=15.9,
                   help="drop from where effective stack ends to the bar centre "
                        "(15.9 = bar top of a 31.8 mm bar, 0 = clamp centre)")
    p.add_argument("--angle", type=float, help="skip the fit and use this angle")
    p.add_argument("--exclude", action="append", default=[], metavar="FRAME:SIZE",
                   help="leave out one size whose published numbers look wrong, "
                        "e.g. 'Endurace CF SLX:2XL' (can be repeated)")
    args = p.parse_args()

    frames = {}
    with get_connection() as conn, conn.cursor() as cur:
        for name in args.frames:
            cur.execute(QUERY, (name, args.cockpit))
            rows = cur.fetchall()
            if len(rows) < 3:
                p.error(f"{name}: need at least 3 sizes with a factory {args.cockpit}, found {len(rows)}")
            rows = [r for r in rows if f"{name}:{r[0]}" not in args.exclude]
            frames[name] = rows
            left_out = [e for e in args.exclude if e.startswith(name + ":")]
            if left_out:
                print(f"Left out: {', '.join(left_out)}")

    best, lo, hi, rms, dof = fit_angle(frames)
    print(f"Angle fit across {sum(len(r) for r in frames.values())} sizes ({', '.join(frames)})")
    print(f"  best angle {best:.1f} deg, about {lo:.1f} to {hi:.1f} (1 sigma), "
          f"rms {rms:.2f} mm, largest error {max_residual(frames, best):.2f} mm ({dof} degrees of freedom)")
    angle = args.angle if args.angle is not None else best
    print(f"\nClamp height at {angle:.1f} deg, bar offset {args.bar_offset} mm "
          f"(frame top to cockpit centreline at the steerer, headset cover included)")
    for name, rows in frames.items():
        print(f"  {name}: " + ", ".join(f"{r[0]} {clamp_height(r, angle, args.bar_offset):.1f}" for r in rows))


if __name__ == "__main__":
    main()
