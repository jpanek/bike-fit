# File: routes/pages.py
# Purpose: The pages: the fit form with saved fits, saving a fit, and the
#          matching frames for a saved fit. The calculation is in bikefit/.

from flask import Blueprint, abort, redirect, render_template, request, url_for

from bikefit.calc import evaluate_all
from bikefit.data import load_sizes
from bikefit.db import get_connection
from bikefit.settings import DEFAULTS
from bikefit.store import add_fit, get_fit, list_fits, list_riders
from routes.forms import blank_form, form_from_fit, parse_form

pages = Blueprint("pages", __name__)


def group_by_frame(results):
    """[(frame name, matching results, other results)], in database order."""
    groups = {}
    for r in results:
        groups.setdefault(r.size.frame, ([], []))[0 if r.match else 1].append(r)
    return [(frame, m, o) for frame, (m, o) in groups.items()]


def render_page(form, errors=None, fit=None, status=200):
    with get_connection() as conn:
        riders = list_riders(conn)
        fits = list_fits(conn)
        groups, n_match, estimated = None, 0, False
        if fit is not None:
            results = evaluate_all(load_sizes(conn), fit.fitted, DEFAULTS)
            groups = group_by_frame(results)
            n_match = sum(1 for r in results if r.match)
            estimated = any(r.match and r.handlebar.best.part.estimated for r in results)
    return render_template("index.html", form=form, errors=errors or [], riders=riders,
                           fits=fits, fit=fit, groups=groups, n_match=n_match,
                           estimated=estimated, settings=DEFAULTS), status


@pages.get("/")
def home():
    return render_page(blank_form())


@pages.post("/fits")
def save_fit():
    form, errors, parsed = parse_form(request.form)
    if errors:
        return render_page(form, errors, status=400)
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
        email = next((r.email for r in list_riders(conn) if r.name == fit.rider), None)
    return render_page(form_from_fit(fit, email), fit=fit)
