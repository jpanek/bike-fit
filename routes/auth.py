# File: routes/auth.py
# Purpose: One shared password for the whole app. The scrambled (hashed) password is APP_PASSWORD_HASH
#          in .env. Without it the app has no login (the Mac setup). With it, one check in
#          before_request guards every page, so a new page can't be forgotten.

import os
import time
from urllib.parse import urlparse

from dotenv import load_dotenv
from flask import (Blueprint, abort, current_app, redirect, render_template, request, session,
                   url_for)
from werkzeug.security import check_password_hash

from routes import security

load_dotenv()

bp = Blueprint("auth", __name__)

OPEN_ENDPOINTS = {"auth.login", "static"}       # the only things a visitor may open without logging in
MAX_FAILS = 5                                    # wrong passwords from one address ...
WINDOW = 15 * 60                                 # ... within this many seconds lock that address out for as long
STAY_LOGGED_IN = 30 * 24 * 3600                  # seconds the browser stays logged in

_fails = {}                                      # address -> times of wrong passwords (per worker process)


def enabled():
    return bool(os.getenv("APP_PASSWORD_HASH"))


def client_ip():
    return request.remote_addr or "unknown"       # the real visitor behind Nginx once ProxyFix is on


def _recent_fails(ip):
    now = time.time()
    times = [t for t in _fails.get(ip, []) if now - t < WINDOW]
    if times:
        _fails[ip] = times
    else:
        _fails.pop(ip, None)
    return times


def locked_out(ip):
    return len(_recent_fails(ip)) >= MAX_FAILS


def _safe_next(target):
    """Only a path on this site (no other host), else the home page."""
    if target and target.startswith("/") and not target.startswith("//") and "\\" not in target:
        if not urlparse(target).netloc:
            return target
    return url_for("pages.home")


def require_login():
    """Runs before every request. Everything except the login page and static files needs the login."""
    if not enabled() or request.endpoint in OPEN_ENDPOINTS or session.get("auth"):
        return None
    login = url_for("auth.login")
    if request.headers.get("HX-Request"):           # a page fragment: send the whole browser to the login
        return "", 401, {"HX-Redirect": login}
    target = request.full_path.rstrip("?") if request.method == "GET" else ""
    return redirect(url_for("auth.login", next=target) if target and target != "/" else login)


@bp.route("/login", methods=["GET", "POST"])
def login():
    if not enabled() or session.get("auth"):
        return redirect(_safe_next(request.args.get("next")))
    error = None
    status = 200
    if request.method == "POST":
        security.check()
        ip = client_ip()
        if locked_out(ip):
            error, status = "Too many wrong passwords. Try again in a few minutes.", 429
        elif check_password_hash(os.environ["APP_PASSWORD_HASH"], request.form.get("password", "")):
            _fails.pop(ip, None)
            session.clear()                           # a fresh session (and token) after logging in
            session["auth"] = True
            session.permanent = True
            return redirect(_safe_next(request.form.get("next")))
        else:
            _fails.setdefault(ip, []).append(time.time())
            error, status = "Wrong password.", 401
    return render_template("login.html", error=error, csrf=security.token(),
                           next=request.values.get("next", "")), status


@bp.post("/logout")
def logout():
    security.check()
    session.clear()
    return redirect(url_for("auth.login"))


def init_app(app):
    app.config.update(PERMANENT_SESSION_LIFETIME=STAY_LOGGED_IN)
    hops = int(os.getenv("PROXY_HOPS", "0") or 0)
    if hops:                                          # behind Nginx: trust exactly this many proxies, no more
        from werkzeug.middleware.proxy_fix import ProxyFix
        app.wsgi_app = ProxyFix(app.wsgi_app, x_for=hops, x_proto=hops, x_host=0, x_prefix=0)
    # The cookie is https-only whenever the app sits behind the https proxy.
    app.config["SESSION_COOKIE_SECURE"] = os.getenv("COOKIE_SECURE", "1" if hops else "0") == "1"
    app.register_blueprint(bp)
    app.before_request(require_login)

    @app.context_processor
    def login_state():
        return {"auth_on": enabled(), "logout_csrf": security.token() if enabled() else ""}
