# File: scripts/fit_match.py
# Purpose: Terminal program. Give it the fitted H, S from a bike fit; it says
#          which bikes and sizes in the database match, and with what setup.
#          It only reads the database, never writes.
#
#   python scripts/fit_match.py --hx 500 --hy 640 --sx 230 --sy 720
#   python scripts/fit_match.py --fit 3                 (a fit saved with scripts/fits.py; see scripts/fits.py list)
#   python scripts/fit_match.py --fit 3 --tolerance 15
#   python scripts/fit_match.py --check-stock            (effective-stack check, no fit needed)
#
# Match or out of match only; matching bikes are not ranked. Limits and the
# tolerance are in bikefit/settings.py.

import argparse
import sys
from pathlib import Path
from dataclasses import replace

# Make the project root importable, so "bikefit" is found when this file is run directly.
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from bikefit.calc import Fitted, evaluate_all, stock_check
from bikefit.data import load_sizes
from bikefit.settings import DEFAULTS

# -----------------------------------------------------------------------------
# Output
# -----------------------------------------------------------------------------

def g(v):
    return f"{v:g}"


def signed(v):
    return f"{round(v, 1) + 0.0:+.1f}"


def print_summary(results):
    print("Summary (M = match, - = out of match, ? = can't be calculated)")
    frame = None
    for r in results:
        if r.size.frame != frame:
            frame = r.size.frame
            print(f"\n  {frame}")
        mark = "?" if r.cannot_calculate else ("M" if r.match else "-")
        print(f"    {r.size.size:<4} {mark}")
    print()


def estimate_note(part):
    if part.estimated:
        return f"angle {g(part.angle_deg)}°, height {g(part.height_mm)} mm are ESTIMATES"
    return f"angle {g(part.angle_deg)}°, height {g(part.height_mm)} mm"


def print_match(r, settings):
    s, hb, sd = r.size, r.handlebar, r.saddle
    b = hb.best
    kind = "cockpit" if b.part.kind == "cockpit" else "stem"
    print(f"  {s.frame}  size {s.size}")
    print(f"    {kind} {b.part.model} {g(b.part.length_mm)} mm, spacers {g(b.spacers_mm)} mm"
          f"   ({estimate_note(b.part)})")
    print(f"    bicycle H  Hx {b.hx:.1f}  Hy {b.hy:.1f}"
          f"    gap  Hx {signed(b.gap_hx)}  Hy {signed(b.gap_hy)} mm")
    if sd.insertion_mm is not None:
        lo, hi = sd.insertion_range
        print(f"    seatpost   inserted {sd.insertion_mm:.0f} mm (allowed {g(lo)} to {g(hi)}), "
              f"{sd.extension_mm:.0f} mm showing")
    if sd.rail_height_mm is not None:
        lo, hi = sd.rail_range
        print(f"    seat mast  {sd.post.model}: rails at {sd.rail_height_mm:.0f} mm (allowed {g(lo)} to {g(hi)})")
    if sd.rail_shift_mm is not None:
        way = "back" if sd.rail_shift_mm > 0 else "forward"
        print(f"    saddle     Sx {sd.sx_bicycle:.1f} at the rail centre; "
              f"move {abs(sd.rail_shift_mm):.1f} mm {way} on the rails to reach fitted Sx")
    for n in sd.notes:
        print(f"    note       {n}")
    print(f"    {hb.n_within} of {hb.n_tried} setups are within tolerance (the closest is shown)")
    print("    adjustments from the bike as it ships:")
    for a in r.adjustments:
        print(f"      - {a.text}")


def print_out(r):
    s = r.size
    if r.cannot_calculate:
        print(f"  {s.frame}  size {s.size}: can't be calculated: {r.cannot_calculate}")
        return
    reasons = []
    if not r.handlebar.ok:
        reasons += r.handlebar.reasons
    if not r.saddle.ok:
        reasons += r.saddle.reasons
    print(f"  {s.frame}  size {s.size}: " + "; ".join(reasons))
    if not r.handlebar.ok:
        b = r.handlebar.best
        print(f"      closest handlebar setup: {g(b.part.length_mm)} mm, spacers {g(b.spacers_mm)} mm,"
              f" gap Hx {signed(b.gap_hx)}  Hy {signed(b.gap_hy)} mm")


def print_stock_check(sizes, settings):
    print("Effective-stack check on the stock setup (maximum spacers, factory length)")
    print(f"  check = effective stack - {settings.effective_stack_offset_mm:g} mm.  "
          "A check, not a bicycle H.\n")
    print(f"  {'bike':<28}{'size':<5}{'len':>5}{'Hx':>8}{'Hy':>8}{'Hy check':>10}{'diff':>7}")
    any_est = False
    for s in sizes:
        c = stock_check(s, settings)
        if c is None:
            print(f"  {s.frame:<28}{s.size:<5}  no stock part with angle and height saved")
            continue
        any_est = any_est or c.part.estimated
        chk = f"{c.hy_effective_check:.1f}" if c.hy_effective_check is not None else "-"
        dif = f"{c.difference:+.1f}" if c.difference is not None else "-"
        extra = f"  {c.note}" if c.note else ""
        print(f"  {s.frame:<28}{s.size:<5}{g(c.part.length_mm):>5}{c.hx:>8.1f}{c.hy:>8.1f}"
              f"{chk:>10}{dif:>7}{extra}")
    if any_est:
        print("\n  Angle and height of the cockpits are estimates (docs/cockpit-estimates.md).")


def main(argv=None):
    ap = argparse.ArgumentParser(
        description="Find which bikes and sizes match a bike fit. Read-only.")
    ap.add_argument("--fit", type=int, metavar="ID", help="use a fit saved in the database (python scripts/fits.py list)")
    ap.add_argument("--hx", type=float, help="fitted Hx (mm)")
    ap.add_argument("--hy", type=float, help="fitted Hy (mm)")
    ap.add_argument("--sx", type=float, help="fitted Sx (mm, positive behind the bottom bracket)")
    ap.add_argument("--sy", type=float, help="fitted Sy (mm)")
    ap.add_argument("--check-stock", action="store_true",
                    help="only show the effective-stack check on every stock setup")
    d = DEFAULTS
    ap.add_argument("--tolerance", type=float, default=d.tolerance_mm,
                    help=f"match tolerance per axis (default {d.tolerance_mm:g} mm)")
    ap.add_argument("--stem-min", type=float, default=d.stem_min_mm)
    ap.add_argument("--stem-max", type=float, default=d.stem_max_mm)
    ap.add_argument("--spacer-step", type=float, default=d.spacer_step_mm)
    ap.add_argument("--default-max-spacer", type=float, default=d.default_max_spacer_mm)
    ap.add_argument("--rail-range", type=float, default=d.saddle_rail_range_mm)
    args = ap.parse_args(argv)

    settings = replace(
        d, tolerance_mm=args.tolerance, stem_min_mm=args.stem_min,
        stem_max_mm=args.stem_max, spacer_step_mm=args.spacer_step,
        default_max_spacer_mm=args.default_max_spacer,
        saddle_rail_range_mm=args.rail_range)

    from bikefit.db import get_connection
    with get_connection() as conn:
        sizes = load_sizes(conn)
    if not sizes:
        sys.exit("No road bikes in the database. Load them first (see README.md).")

    if args.check_stock:
        print_stock_check(sizes, settings)
        return 0

    record = None
    if args.fit is not None:
        from bikefit.store import get_fit
        with get_connection() as conn:
            record = get_fit(conn, args.fit)
        if record is None:
            sys.exit(f"No fit with id {args.fit}. See: python scripts/fits.py list")
        if record.archived_at:
            sys.exit(f"Fit {args.fit} is archived. Restore it with: python scripts/fits.py restore {args.fit}")
        fitted = record.fitted
    elif None not in (args.hx, args.hy, args.sx, args.sy):
        fitted = Fitted(args.hx, args.hy, args.sx, args.sy)
    else:
        ap.error("give --hx --hy --sx --sy, or --fit ID")

    if record:
        who = f"fit {record.id}: {record.rider}, {record.fit_date}" + (f", {record.label}" if record.label else "")
        print(who)
    print(f"Fitted H, S:  Hx {g(fitted.hx)}  Hy {g(fitted.hy)}  Sx {g(fitted.sx)}  Sy {g(fitted.sy)}")
    print(f"Tolerance {g(settings.tolerance_mm)} mm on Hx and on Hy. "
          f"Stem/cockpit {g(settings.stem_min_mm)}-{g(settings.stem_max_mm)} mm. "
          f"Spacers down from the maximum in {g(settings.spacer_step_mm)} mm steps. "
          f"Saddle on rails +/-{g(settings.saddle_rail_range_mm)} mm.\n")

    results = evaluate_all(sizes, fitted, settings)
    print_summary(results)

    matches = [r for r in results if r.match]
    print(f"MATCH ({len(matches)} of {len(results)} sizes)")
    if not matches:
        print("  none")
    for r in matches:
        print()
        print_match(r, settings)

    print(f"\nOUT OF MATCH ({len(results) - len(matches)})")
    for r in results:
        if not r.match:
            print_out(r)

    estimated = any(r.handlebar and r.handlebar.best and r.handlebar.best.part.estimated
                    for r in results)
    if estimated:
        print("\nBicycle H uses estimated cockpit angle and height (not published by Canyon): "
              "docs/cockpit-estimates.md. Treat Hy as uncertain by a few mm.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
