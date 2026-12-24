# File: routes/forms.py
# Purpose: Read and check the fit form.

from datetime import date

from bikefit.calc import Fitted

FIELDS = ("hx", "hy", "sx", "sy")
TEXT = ("rider", "email", "fit_date", "label", "notes")


def blank_form():
    return {**{k: "" for k in (*TEXT, *FIELDS)}, "fit_date": date.today().isoformat()}


def parse_form(form):
    """Returns (values as typed, errors, (fit date, Fitted) or None)."""
    values = {k: (form.get(k) or "").strip() for k in (*TEXT, *FIELDS)}
    errors = []
    if not values["rider"]:
        errors.append("Give the rider's name.")
    try:
        fit_date = date.fromisoformat(values["fit_date"])
    except ValueError:
        fit_date = None
        errors.append("The fit date must look like 2026-01-31.")
    nums = {}
    for k in FIELDS:
        try:
            nums[k] = float(values[k].replace(",", "."))
        except ValueError:
            errors.append(f"{k.capitalize()} must be a number in mm.")
    for k in ("hx", "hy", "sy"):
        if k in nums and nums[k] <= 0:
            errors.append(f"{k.capitalize()} must be above 0.")
    if errors:
        return values, errors, None
    return values, [], (fit_date, Fitted(nums["hx"], nums["hy"], nums["sx"], nums["sy"]))


def form_from_fit(fit, email):
    f = fit.fitted
    return {"rider": fit.rider, "email": email or "", "fit_date": fit.fit_date.isoformat(),
            "label": fit.label or "", "notes": fit.notes or "",
            "hx": f"{f.hx:g}", "hy": f"{f.hy:g}", "sx": f"{f.sx:g}", "sy": f"{f.sy:g}"}
