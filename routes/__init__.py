# File: routes/__init__.py
# Purpose: Build the Flask app: register the pages and the template filters.

from pathlib import Path

from flask import Flask

HOST = "127.0.0.1"
PORT = 5050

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
