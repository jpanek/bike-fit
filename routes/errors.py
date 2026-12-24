# File: routes/errors.py
# Purpose: A short plain message instead of a traceback when the database is down.

import psycopg
from flask import render_template

from bikefit.db import DB_DOWN_MESSAGE


def register_errors(app):
    @app.errorhandler(psycopg.OperationalError)
    def database_down(_error):
        return render_template("error.html", message=DB_DOWN_MESSAGE), 503
