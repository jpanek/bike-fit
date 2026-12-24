# File: fit_store.py
# Purpose: Save, list and read riders and their fits (fitted H, S) in the
#          database. Plain functions that take an open psycopg connection and
#          return plain objects, so a web app can use them as they are.
#          The caller commits (psycopg's `with connection` does).

import json
from dataclasses import dataclass
from datetime import date
from pathlib import Path
from typing import Optional

from fit_calc import Fitted

SCHEMA_FILE = Path(__file__).with_name("schema_fits.sql")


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


@dataclass(frozen=True)
class RiderRecord:
    id: int
    name: str
    notes: Optional[str]
    details: dict
    n_fits: int


def ensure_tables(conn):
    """Create the riders and fits tables if they are missing. Changes nothing
    that exists, so it is safe on a database that already has data."""
    with conn.cursor() as cur:
        cur.execute(SCHEMA_FILE.read_text())


def add_rider(conn, name, notes=None, details=None):
    """Id of the rider with this name, created if new."""
    name = (name or "").strip()
    if not name:
        raise ValueError("a rider needs a name")
    with conn.cursor() as cur:
        cur.execute("SELECT id FROM riders WHERE name = %s", (name,))
        row = cur.fetchone()
        if row:
            return row[0]
        cur.execute(
            "INSERT INTO riders (name, notes, details) VALUES (%s, %s, %s) RETURNING id",
            (name, notes, json.dumps(details or {})))
        return cur.fetchone()[0]


def list_riders(conn):
    """All riders by name, each with how many fits they have."""
    with conn.cursor() as cur:
        cur.execute("""SELECT r.id, r.name, r.notes, r.details, COUNT(f.id)
                       FROM riders r LEFT JOIN fits f ON f.rider_id = r.id
                       GROUP BY r.id ORDER BY r.name""")
        return [RiderRecord(*row) for row in cur.fetchall()]


def add_fit(conn, rider_name, fit_date, fitted, label=None, notes=None,
            details=None, source="Guru"):
    """Save a fit for a rider (created if new). Returns the fit id."""
    if not isinstance(fit_date, date):
        raise ValueError("fit_date must be a date")
    rider_id = add_rider(conn, rider_name)
    with conn.cursor() as cur:
        cur.execute(
            """INSERT INTO fits (rider_id, fit_date, label, source,
                                 hx_mm, hy_mm, sx_mm, sy_mm, notes, details)
               VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s) RETURNING id""",
            (rider_id, fit_date, label, source, fitted.hx, fitted.hy,
             fitted.sx, fitted.sy, notes, json.dumps(details or {})))
        return cur.fetchone()[0]


_SELECT = """
    SELECT f.id, r.name, f.fit_date, f.label, f.source,
           f.hx_mm, f.hy_mm, f.sx_mm, f.sy_mm, f.notes, f.details
    FROM fits f JOIN riders r ON r.id = f.rider_id
"""


def _record(row):
    return FitRecord(row[0], row[1], row[2], row[3], row[4],
                     Fitted(row[5], row[6], row[7], row[8]), row[9], row[10])


def list_fits(conn, rider_name=None):
    """All fits, newest first, optionally only one rider's."""
    with conn.cursor() as cur:
        if rider_name:
            cur.execute(_SELECT + " WHERE r.name = %s ORDER BY f.fit_date DESC, f.id DESC",
                        (rider_name.strip(),))
        else:
            cur.execute(_SELECT + " ORDER BY f.fit_date DESC, f.id DESC")
        return [_record(r) for r in cur.fetchall()]


def get_fit(conn, fit_id):
    """One fit as a FitRecord, or None."""
    with conn.cursor() as cur:
        cur.execute(_SELECT + " WHERE f.id = %s", (fit_id,))
        row = cur.fetchone()
        return _record(row) if row else None
