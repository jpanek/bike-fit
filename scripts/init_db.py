# File: scripts/init_db.py
# Purpose: Create the database tables from sql/schema.sql and sql/schema_fits.sql.
#
#   python scripts/init_db.py          Create the tables. Stops if any already exist.
#   python scripts/init_db.py --reset  Delete ALL tables and data, then recreate them.
#                              Asks you to type the database name first.

import argparse
import sys
from pathlib import Path

# Make the project root importable, so "bikefit" is found when this file is run directly.
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from bikefit.db import get_connection

SCHEMA_FILE = Path(__file__).resolve().parents[1] / "sql" / "schema.sql"
FITS_SCHEMA_FILE = Path(__file__).resolve().parents[1] / "sql" / "schema_fits.sql"   # riders and fits


def main():
    parser = argparse.ArgumentParser(description="Create the database tables.")
    parser.add_argument(
        "--reset",
        action="store_true",
        help="delete ALL existing tables and data first (asks for confirmation)",
    )
    args = parser.parse_args()

    # Everything runs in one transaction, so a failure leaves the database as it was.
    with get_connection() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT tablename FROM pg_tables WHERE schemaname = 'public' ORDER BY 1"
        )
        tables = [row[0] for row in cur.fetchall()]

        if tables and not args.reset:
            sys.exit(
                f"Nothing changed: the database already has tables ({', '.join(tables)}).\n"
                "To delete everything and start again, run: python scripts/init_db.py --reset"
            )

        if tables:
            name = conn.info.dbname
            print(f"This deletes ALL data in '{name}' on {conn.info.host}:{conn.info.port}.")
            try:
                answer = input(f"Type {name} to continue: ")
            except EOFError:
                answer = ""
            if answer.strip() != name:
                sys.exit("Nothing changed: reset cancelled.")
            cur.execute("DROP SCHEMA public CASCADE")
            cur.execute("CREATE SCHEMA public")

        cur.execute(SCHEMA_FILE.read_text())
        cur.execute(FITS_SCHEMA_FILE.read_text())

    print("Database schema created successfully.")


if __name__ == "__main__":
    main()
