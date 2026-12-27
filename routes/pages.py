# File: routes/pages.py
# Purpose: The pages: the list of fits, the form for a new fit, and the matching
#          frames for a saved fit. The calculation is in bikefit/.

from flask import Blueprint, abort, flash, redirect, render_template, request, url_for

from bikefit.calc import evaluate_all
from bikefit.data import load_settings, load_sizes
from bikefit.db import get_connection
from bikefit.drawing import schematic_svg
from bikefit.store import (add_fit, count_archived, get_fit, list_fits, list_riders, set_archived,
                           update_fit_numbers)
from bikefit.plot import plot_data
from routes import security
from routes.forms import FIELDS, blank_form, parse_form, parse_numbers
from routes.presenters import misses, tiles

pages = Blueprint("pages", __name__)


def render_new(form, errors=None, status=200):
    with get_connection() as conn:
        riders = list_riders(conn)
    return render_template("new.html", form=form, errors=errors or [], riders=riders,
                           schematic=schematic_svg()), status


@pages.get("/")
def home():
    with get_connection() as conn:
        fits = list_fits(conn)
        n_archived = count_archived(conn)
    return render_template("fits.html", fits=fits, n_archived=n_archived)


@pages.get("/fits/archived")
def archived_fits():
    with get_connection() as conn:
        fits = list_fits(conn, archived=True)
    return render_template("archived.html", fits=fits, csrf=security.token())


@pages.get("/fits/new")
def new_fit():
    return render_new(blank_form())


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
        if fit.archived_at:
            return redirect(url_for("pages.home"))
        # Numbers in the address are tried out, not saved: the page follows them until Save.
        fitted, edited, problems = fit.fitted, False, []
        if any(k in request.args for k in FIELDS):
            tried, problems = parse_numbers({k: request.args.get(k) or f"{getattr(fit.fitted, k):g}" for k in FIELDS})
            if tried is not None:
                fitted, edited = tried, tried != fit.fitted
        settings = load_settings(conn)
        results = evaluate_all(load_sizes(conn), fitted, settings)
    return render_template("results.html", fit=fit, fitted=fitted, edited=edited, problems=problems,
                           csrf=security.token(), tiles=tiles(results),
                           misses=misses(results, fitted, settings),
                           plot=plot_data(results, fitted, settings))


@pages.post("/fits/<int:fit_id>/numbers")
def save_numbers(fit_id):
    """Keep the numbers that were being tried out."""
    security.check()
    fitted, problems = parse_numbers(request.form)
    if fitted is None:
        flash(" ".join(problems))
        return redirect(url_for("pages.show_fit", fit_id=fit_id))
    with get_connection() as conn:
        fit = get_fit(conn, fit_id)
        if fit is None or fit.archived_at:
            abort(404)
        if not update_fit_numbers(conn, fit_id, fitted):
            abort(404)
    flash("Saved the new numbers.")
    return redirect(url_for("pages.show_fit", fit_id=fit_id))


@pages.post("/fits/<int:fit_id>/archive")
def archive_fit(fit_id):
    security.check()
    with get_connection() as conn:
        if not set_archived(conn, fit_id):
            abort(404)
    flash("Archived. It can be restored from the Archived link.")
    return redirect(url_for("pages.home"))


@pages.post("/fits/<int:fit_id>/restore")
def restore_fit(fit_id):
    security.check()
    with get_connection() as conn:
        if not set_archived(conn, fit_id, False):
            abort(404)
    return redirect(url_for("pages.show_fit", fit_id=fit_id))
