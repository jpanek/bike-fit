# File: routes/geometry.py
# Purpose: The Geometry page: pick bikes (a frame in one size each) and see them over each other as
#          they ship, with their geometry side by side. No fit is needed. The drawing and the table
#          are made in the browser from the JSON of bikefit/plot.py (compare_data).

from flask import Blueprint, render_template

from bikefit.data import load_settings, load_sizes
from bikefit.db import get_connection
from bikefit.plot import brand_and_model, compare_data

bp = Blueprint("geometry", __name__)


@bp.get("/geometry")
def page():
    with get_connection() as conn:
        sizes = load_sizes(conn)
        settings = load_settings(conn)
    models = []                                    # one entry per frame, its sizes in order; n is the setup's id
    for n, s in enumerate(sizes, start=1):
        if not models or models[-1]["frame"] != s.frame:
            brand, name = brand_and_model(s)
            models.append({"frame": s.frame, "brand": brand, "name": name, "sizes": []})
        models[-1]["sizes"].append({"n": n, "size": s.size})
    brands = list(dict.fromkeys(m["brand"] for m in models))
    return render_template("geometry.html", models=models, brands=brands, data=compare_data(sizes, settings))
