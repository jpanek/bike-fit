# File: scripts/set_password.py
# Purpose: Set the app's login password. It asks for the password without showing it and writes
#          only the scrambled hash to .env as APP_PASSWORD_HASH (never the password itself).
#
#   python scripts/set_password.py                 # on the server, in the app folder
#   python scripts/set_password.py --secret-key    # also adds SECRET_KEY if .env has none

import getpass
import os
import secrets
import sys
from pathlib import Path

from werkzeug.security import generate_password_hash

ENV = Path(__file__).resolve().parents[1] / ".env"
MIN_LENGTH = 12


def set_line(lines, name, value):
    """Replace the NAME=... line, or add one at the end. Other lines stay as they are."""
    new = f"{name}='{value}'"                  # single quotes: Docker Compose must not read the $ signs
    for i, line in enumerate(lines):
        if line.split("=", 1)[0].strip() == name:
            lines[i] = new
            return
    lines.append(new)


def has_line(lines, name):
    return any(l.split("=", 1)[0].strip() == name and l.split("=", 1)[1].strip().strip("'\"") for l in lines if "=" in l)


def main():
    first = getpass.getpass(f"New password (at least {MIN_LENGTH} characters, not shown): ")
    if len(first) < MIN_LENGTH:
        sys.exit(f"Too short: use at least {MIN_LENGTH} characters. Nothing was changed.")
    if getpass.getpass("Same password again: ") != first:
        sys.exit("The two passwords differ. Nothing was changed.")
    lines = ENV.read_text().splitlines() if ENV.exists() else []
    set_line(lines, "APP_PASSWORD_HASH", generate_password_hash(first, method="scrypt"))
    if "--secret-key" in sys.argv and not has_line(lines, "SECRET_KEY"):
        set_line(lines, "SECRET_KEY", secrets.token_hex(32))
        print("Added a new SECRET_KEY.")
    tmp = ENV.with_suffix(".tmp")
    tmp.write_text("\n".join(lines) + "\n")
    os.chmod(tmp, 0o600)
    tmp.replace(ENV)
    print(f"Saved the password hash in {ENV}. Restart the app to use it.")


if __name__ == "__main__":
    main()
