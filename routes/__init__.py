# File: routes/__init__.py
# Purpose: Build the Flask app: register the pages and the template filters.

from pathlib import Path

from flask import Flask

# 0.0.0.0: other devices on the same Wi-Fi can open the page. There is no login unless
# APP_PASSWORD_HASH is set in .env (see scripts/set_password.py).
HOST = "0.0.0.0"
PORT = 8050

ROOT = Path(__file__).resolve().parents[1]


def create_app():
    from routes.errors import register_errors
    from routes.filters import register_filters, register_static_version
    from routes.assumptions import bp as assumptions
    from routes.bikes import bp as bikes
    from routes.geometry import bp as geometry
    from routes.parts import bp as parts
    from routes.pages import pages
    from routes import security

    app = Flask(__name__, template_folder=str(ROOT / "templates"),
                static_folder=str(ROOT / "static"))
    app.config["TEMPLATES_AUTO_RELOAD"] = True      # edited templates show up without a restart
    app.secret_key = security.secret_key()
    app.config.update(SESSION_COOKIE_SAMESITE="Lax", SESSION_COOKIE_HTTPONLY=True)
    app.register_blueprint(pages)
    app.register_blueprint(assumptions)
    app.register_blueprint(bikes)
    app.register_blueprint(geometry)
    app.register_blueprint(parts)
    register_filters(app)
    register_static_version(app)
    register_errors(app)
    from routes import auth
    auth.init_app(app)
    return app
