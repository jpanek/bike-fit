# File: scripts/fits.py
# Purpose: Terminal tool to save, list and show riders' fits (fitted H, S) in
#          the database. Real rider data is only ever stored in the database.
#
#   python scripts/fits.py add --rider "NAME" --date 2026-01-31 --hx 500 --hy 640 --sx 230 --sy 720
#                      [--label TEXT] [--note TEXT] [--detail saddle_height=800 ...]
#   (add also takes --email ADDRESS for a new rider)
#   python scripts/fits.py set-email --rider "NAME" ADDRESS     (empty "" clears it)
#   python scripts/fits.py list [--rider "NAME"] [--archived]
#   python scripts/fits.py archive ID    (kept in the database, hidden from lists and the fit pages)
#   python scripts/fits.py restore ID
#   python scripts/fits.py show ID
#   python scripts/fits.py setup        (create the tables; the other commands do it too)
#
# Then use a saved fit with:  python scripts/fit_match.py --fit ID

import argparse
import sys
from pathlib import Path
from datetime import date

# Make the project root importable, so "bikefit" is found when this file is run directly.
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from bikefit.calc import Fitted
from bikefit.store import add_fit, ensure_tables, get_fit, list_fits, set_archived, set_rider_email


def parse_details(items):
    out = {}
    for item in items or []:
        if "=" not in item:
            sys.exit(f"--detail needs KEY=VALUE, got '{item}'")
        k, v = item.split("=", 1)
        try:
            out[k.strip()] = float(v) if v.strip().replace(".", "", 1).lstrip("-").isdigit() else v.strip()
        except ValueError:
            out[k.strip()] = v.strip()
    return out


def fmt(rec):
    f = rec.fitted
    label = f"  [{rec.label}]" if rec.label else ""
    return (f"{rec.id:>4}  {rec.fit_date}  {rec.rider}{label}  "
            f"Hx {f.hx:g}  Hy {f.hy:g}  Sx {f.sx:g}  Sy {f.sy:g}")


def main(argv=None):
    ap = argparse.ArgumentParser(description="Save and list riders' fits.")
    sub = ap.add_subparsers(dest="cmd", required=True)

    a = sub.add_parser("add", help="save a fit")
    a.add_argument("--rider", required=True, help="the rider's name (created if new)")
    a.add_argument("--date", required=True, help="date of the fit, YYYY-MM-DD")
    for k in ("hx", "hy", "sx", "sy"):
        a.add_argument(f"--{k}", type=float, required=True, help=f"fitted {k.capitalize()} (mm)")
    a.add_argument("--email", help="the rider's email, optional")
    a.add_argument("--label", help="short label for the fit")
    a.add_argument("--note", help="free text")
    a.add_argument("--detail", action="append", metavar="KEY=VALUE",
                   help="any other number or text from the report; repeat as needed")

    e = sub.add_parser("set-email", help="set or clear a rider's email")
    e.add_argument("--rider", required=True)
    e.add_argument("email")

    l = sub.add_parser("list", help="list saved fits, newest first")
    l.add_argument("--rider")
    l.add_argument("--archived", action="store_true", help="list the archived fits instead")

    for name, text in (("archive", "archive a fit: kept, but no longer listed or loaded"), ("restore", "bring an archived fit back")):
        a = sub.add_parser(name, help=text)
        a.add_argument("id", type=int)

    s = sub.add_parser("show", help="show one fit with its details")
    s.add_argument("id", type=int)

    sub.add_parser("setup", help="create the riders and fits tables if missing")
    args = ap.parse_args(argv)

    from bikefit.db import get_connection
    with get_connection() as conn:
        ensure_tables(conn)
        if args.cmd == "setup":
            print("Tables riders and fits are ready.")
        elif args.cmd == "add":
            try:
                d = date.fromisoformat(args.date)
            except ValueError:
                sys.exit("--date must look like 2026-01-31")
            fid = add_fit(conn, args.rider, d, Fitted(args.hx, args.hy, args.sx, args.sy),
                          label=args.label, notes=args.note,
                          details=parse_details(args.detail), rider_email=args.email)
            print(f"Saved fit {fid}. Use it with: python scripts/fit_match.py --fit {fid}")
        elif args.cmd == "set-email":
            if not set_rider_email(conn, args.rider, args.email):
                sys.exit(f"No rider called '{args.rider}'.")
            print("Email saved." if args.email.strip() else "Email cleared.")
        elif args.cmd == "list":
            recs = list_fits(conn, args.rider, archived=args.archived)
            if not recs:
                print("No fits saved yet.")
            for r in recs:
                print(fmt(r))
        elif args.cmd in ("archive", "restore"):
            if not set_archived(conn, args.id, args.cmd == "archive"):
                sys.exit(f"No fit with id {args.id}.")
            print(("Archived" if args.cmd == "archive" else "Restored") + f" fit {args.id}.")
        elif args.cmd == "show":
            r = get_fit(conn, args.id)
            if r is None:
                sys.exit(f"No fit with id {args.id}.")
            print(fmt(r) + ("  [archived]" if r.archived_at else ""))
            print(f"      source {r.source}")
            if r.notes:
                print(f"      note: {r.notes}")
            for k, v in sorted(r.details.items()):
                print(f"      {k}: {v}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
