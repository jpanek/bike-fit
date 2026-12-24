# File: routes/pages.py
# Purpose: The pages: the list of fits, the form for a new fit, and the matching
#          frames for a saved fit. The calculation is in bikefit/.

from flask import Blueprint, abort, redirect, render_template, request, url_for

from bikefit.calc import evaluate_all
from bikefit.data import load_sizes
from bikefit.db import get_connection
from bikefit.drawing import schematic_svg
from bikefit.settings import DEFAULTS
from bikefit.store import add_fit, get_fit, list_fits, list_riders
from bikefit.plot import plot_data
from routes.forms import blank_form, form_from_fit, parse_form
from routes.presenters import tiles

pages = Blueprint("pages", __name__)


def rider_email(conn, fit):
    return next((r.email for r in list_riders(conn) if r.name == fit.rider), None)


def render_new(form, errors=None, status=200):
    with get_connection() as conn:
        riders = list_riders(conn)
    return render_template("new.html", form=form, errors=errors or [], riders=riders,
                           schematic=schematic_svg()), status


@pages.get("/")
def home():
    with get_connection() as conn:
        fits = list_fits(conn)
    return render_template("fits.html", fits=fits)


@pages.get("/fits/new")
def new_fit():
    form = blank_form()
    source = request.args.get("source", type=int)
    if source is not None:
        with get_connection() as conn:
            fit = get_fit(conn, source)
            if fit is not None:
                form = form_from_fit(fit, rider_email(conn, fit))
                form["fit_date"] = blank_form()["fit_date"]
    return render_new(form)


@pages.post("/fits")
def save_fit():
    form, errors, parsed = parse_form(request.form)
    if errors:
        return render_new(form, errors, 400)
    fit_date, fitted = parsed
    with get_connection() as conn:
        fit_id = add_fit(conn, form["rider"], fit_date, fitted,
                         label=form["label"] or None, notes=form["notes"] or None,
                         rider_email=form["email"] or None)
    return redirect(url_for("pages.show_fit", fit_id=fit_id))


@pages.get("/fits/<int:fit_id>")
def show_fit(fit_id):
    with get_connection() as conn:
        fit = get_fit(conn, fit_id)
        if fit is None:
            abort(404)
        results = evaluate_all(load_sizes(conn), fit.fitted, DEFAULTS)
    return render_template("results.html", fit=fit, tiles=tiles(results),
                           plot=plot_data(results, fit.fitted, DEFAULTS))
