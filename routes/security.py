# File: routes/security.py
# Purpose: Protection for the pages that change data (the app has no login and is reachable on
#          the Wi-Fi): a secret key for the session cookie, a token every form carries, and a
#          check that the request comes from this site.

import hmac
import os
import secrets
from pathlib import Path
from urllib.parse import urlparse

from flask import abort, request, session

KEY_FILE = Path(__file__).resolve().parents[1] / "private" / "secret_key"      # private/ is git-ignored


def secret_key():
    """From SECRET_KEY in .env, else a random key kept in private/ so cookies survive restarts."""
    env = os.getenv("SECRET_KEY")
    if env:
        return env
    try:
        if KEY_FILE.exists():
            return KEY_FILE.read_text().strip()
        KEY_FILE.parent.mkdir(exist_ok=True)
        key = secrets.token_hex(32)
        KEY_FILE.write_text(key)
        KEY_FILE.chmod(0o600)
        return key
    except OSError:
        return secrets.token_hex(32)              # cookies then last until the next restart


def token():
    if "csrf" not in session:
        session["csrf"] = secrets.token_hex(16)
    return session["csrf"]


def check():
    """Abort with 403 unless this POST came from a page of this site that carries our token."""
    origin = request.headers.get("Origin")
    if origin and urlparse(origin).netloc != request.host:
        abort(403)
    if request.headers.get("Sec-Fetch-Site") == "cross-site":
        abort(403)
    sent = request.form.get("csrf") or request.headers.get("X-CSRF-Token") or ""
    have = session.get("csrf", "")
    if not have or not hmac.compare_digest(sent, have):
        abort(403)
