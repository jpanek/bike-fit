# File: routes/__init__.py
# Purpose: Build the Flask app: register the pages and the template filters.

from pathlib import Path

from flask import Flask

# 0.0.0.0: other devices on the same Wi-Fi can open the page. There is no login.
HOST = "0.0.0.0"
PORT = 8050

ROOT = Path(__file__).resolve().parents[1]


def create_app():
    from routes.errors import register_errors
    from routes.filters import register_filters
    from routes.pages import pages

    app = Flask(__name__, template_folder=str(ROOT / "templates"),
                static_folder=str(ROOT / "static"))
    app.register_blueprint(pages)
    register_filters(app)
    register_errors(app)
    return app
