# File: bikefit/store.py
# Purpose: Save, list and read riders and their fits (fitted H, S) in the
#          database. Plain functions that take an open psycopg connection and
#          return plain objects, so a web app can use them as they are.
#          The caller commits (psycopg's `with connection` does).

import json
from dataclasses import dataclass
from datetime import date, datetime
from pathlib import Path
from typing import Optional

from bikefit.calc import Fitted

SCHEMA_FILE = Path(__file__).resolve().parents[1] / "sql" / "schema_fits.sql"


@dataclass(frozen=True)
class FitRecord:
    id: int
    rider: str
    fit_date: date
    label: Optional[str]
    source: str
    fitted: Fitted
    notes: Optional[str]
    details: dict
    archived_at: Optional[datetime] = None


@dataclass(frozen=True)
class RiderRecord:
    id: int
    name: str
    notes: Optional[str]
    details: dict
    n_fits: int
    email: Optional[str] = None


def ensure_tables(conn):
    """Create the riders and fits tables if they are missing. Changes nothing
    that exists, so it is safe on a database that already has data."""
    with conn.cursor() as cur:
        cur.execute(SCHEMA_FILE.read_text())


def add_rider(conn, name, notes=None, details=None, email=None):
    """Id of the rider with this name, created if new. An email given for an
    existing rider is saved only if they have none yet."""
    name = (name or "").strip()
    if not name:
        raise ValueError("a rider needs a name")
    with conn.cursor() as cur:
        cur.execute("SELECT id FROM riders WHERE name = %s", (name,))
        row = cur.fetchone()
        if row:
            if email and email.strip():
                cur.execute("UPDATE riders SET email = %s WHERE id = %s AND email IS NULL",
                            (email.strip(), row[0]))
            return row[0]
        cur.execute(
            "INSERT INTO riders (name, notes, details, email) VALUES (%s, %s, %s, %s) RETURNING id",
            (name, notes, json.dumps(details or {}), (email or "").strip() or None))
        return cur.fetchone()[0]


def list_riders(conn):
    """All riders by name, each with how many fits they have."""
    with conn.cursor() as cur:
        cur.execute("""SELECT r.id, r.name, r.notes, r.details, COUNT(f.id), r.email
                       FROM riders r LEFT JOIN fits f ON f.rider_id = r.id AND f.archived_at IS NULL
                       GROUP BY r.id ORDER BY r.name""")
        return [RiderRecord(*row) for row in cur.fetchall()]


def set_rider_email(conn, rider_name, email):
    """Set (or with an empty value, clear) a rider's email. False if no such rider."""
    with conn.cursor() as cur:
        cur.execute("UPDATE riders SET email = %s WHERE name = %s",
                    ((email or "").strip() or None, (rider_name or "").strip()))
        return cur.rowcount == 1


def add_fit(conn, rider_name, fit_date, fitted, label=None, notes=None,
            details=None, source="Guru", rider_email=None):
    """Save a fit for a rider (created if new). Returns the fit id."""
    if not isinstance(fit_date, date):
        raise ValueError("fit_date must be a date")
    rider_id = add_rider(conn, rider_name, email=rider_email)
    with conn.cursor() as cur:
        cur.execute(
            """INSERT INTO fits (rider_id, fit_date, label, source,
                                 hx_mm, hy_mm, sx_mm, sy_mm, notes, details)
               VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s) RETURNING id""",
            (rider_id, fit_date, label, source, fitted.hx, fitted.hy,
             fitted.sx, fitted.sy, notes, json.dumps(details or {})))
        return cur.fetchone()[0]


def update_fit_numbers(conn, fit_id, fitted):
    """Replace the four fit numbers of a saved fit. False if there is no such fit."""
    with conn.cursor() as cur:
        cur.execute("UPDATE fits SET hx_mm = %s, hy_mm = %s, sx_mm = %s, sy_mm = %s WHERE id = %s",
                    (fitted.hx, fitted.hy, fitted.sx, fitted.sy, fit_id))
        return cur.rowcount == 1


_SELECT = """
    SELECT f.id, r.name, f.fit_date, f.label, f.source,
           f.hx_mm, f.hy_mm, f.sx_mm, f.sy_mm, f.notes, f.details, f.archived_at
    FROM fits f JOIN riders r ON r.id = f.rider_id
"""


def _record(row):
    return FitRecord(row[0], row[1], row[2], row[3], row[4],
                     Fitted(row[5], row[6], row[7], row[8]), row[9], row[10], row[11])


def list_fits(conn, rider_name=None, archived=False):
    """Fits, newest first, optionally only one rider's. Archived ones only when asked for."""
    where, args = ["f.archived_at IS NOT NULL" if archived else "f.archived_at IS NULL"], []
    if rider_name:
        where.append("r.name = %s")
        args.append(rider_name.strip())
    with conn.cursor() as cur:
        cur.execute(_SELECT + " WHERE " + " AND ".join(where) + " ORDER BY f.fit_date DESC, f.id DESC", args)
        return [_record(r) for r in cur.fetchall()]


def count_archived(conn):
    with conn.cursor() as cur:
        cur.execute("SELECT COUNT(*) FROM fits WHERE archived_at IS NOT NULL")
        return cur.fetchone()[0]


def set_archived(conn, fit_id, archived=True):
    """Archive a fit (kept in the database, not loaded on the fit pages) or restore it. False if there is no such fit."""
    with conn.cursor() as cur:
        cur.execute("UPDATE fits SET archived_at = " + ("COALESCE(archived_at, NOW())" if archived else "NULL")
                    + " WHERE id = %s", (fit_id,))
        return cur.rowcount == 1


def get_fit(conn, fit_id):
    """One fit as a FitRecord (archived ones too; see its archived_at), or None."""
    with conn.cursor() as cur:
        cur.execute(_SELECT + " WHERE f.id = %s", (fit_id,))
        row = cur.fetchone()
        return _record(row) if row else None
