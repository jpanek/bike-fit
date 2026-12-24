# File: seed/run_sql.py
# Purpose: Execute any SQL file against the bike-fit database.

import argparse
import sys
from pathlib import Path

# Add project root so we can import bikefit/db.py
PROJECT_DIR = Path(__file__).resolve().parents[1]
SEED_DIR = Path(__file__).resolve().parent

sys.path.insert(0, str(PROJECT_DIR))

from bikefit.db import get_connection


def main():
    parser = argparse.ArgumentParser(description="Execute a SQL file.")
    parser.add_argument("sql_file", help="SQL file to execute")
    args = parser.parse_args()

    file_path = Path(args.sql_file).expanduser()

    # Try the supplied path first, then the seed directory.
    if not file_path.is_absolute() and not file_path.exists():
        file_path = SEED_DIR / file_path

    if not file_path.is_file():
        parser.error(f"SQL file not found: {file_path}")

    sql = file_path.read_text()

    with get_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(sql)

    print(f"Successfully executed: {file_path.name}")


if __name__ == "__main__":
    main()