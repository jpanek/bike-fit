# File: routes/bikes.py
# Purpose: The Bikes page: every bike in the database, grouped by brand, read-only.

from flask import Blueprint, render_template

from bikefit.catalog import load_catalog
from bikefit.db import get_connection

bp = Blueprint("bikes", __name__)


@bp.get("/bikes")
def page():
    with get_connection() as conn:
        models = load_catalog(conn)
    brands = {}
    for m in models:
        brands.setdefault(m.brand, []).append(m)
    return render_template("bikes.html", brands=brands, count=len(models))
