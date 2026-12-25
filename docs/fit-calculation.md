# Running the fit calculation

`scripts/fit_match.py` is the first version of the calculation: a terminal program, no web page. You give it the fitted H, S from a bike fit. It says which bike models and sizes in the database **match** and which are **out of match**, and for each match the cockpit or stem length, spacers, seatpost insertion and saddle move. It only reads the database. It does not rank the matches.

Terms are in the [glossary](glossary.md), the formula in [fit-methods.md](fit-methods.md), the rules in [calculations.md](calculations.md).

## Run it

From the project folder, with the database running and the bikes loaded (README, step 3, including `seed_estimated_cockpit_geometry.sql`):

```sh
source venv/bin/activate
python scripts/fits.py setup                     # once: creates the riders and fits tables if missing
python scripts/fits.py add --rider "NAME" --date 2030-01-31 --hx 500 --hy 640 --sx 230 --sy 720   # made-up numbers
python scripts/fits.py list
python scripts/fit_match.py --fit 1              # use a saved fit
python scripts/fit_match.py --hx 500 --hy 640 --sx 230 --sy 720   # or give the numbers directly
python scripts/fit_match.py --check-stock        # effective-stack check, no fit needed
python -m unittest discover -s tests -t .
```

`--hx --hy --sx --sy` are the HX, HY, SX and SY of the Guru report (Sx positive behind the bottom bracket). Real fits are saved in the database, never in files: see [saved-fits.md](saved-fits.md). The numbers in these examples are made up.

## What it does for each frame size

1. **Allowed parts.** Every length of the same cockpit or stem model that the frame is sold with (the Aeroad CFR: CP0048 70 to 140 mm; the Ultimate CFR: CP0018 80 to 120 mm), plus parts listed as optional or compatible in `frame_component_fitments`, minus any marked incompatible. Only lengths between the stem limits are used.
2. **Every setup.** Each allowed length with each spacer height, counting down from the frame size's maximum in 5 mm steps and never above it (20, 15, 10, 5, 0; for the Endurace CF 18, 13, 8, 3). The default rule gives 30 mm if the frame size has none ([assumptions.md](assumptions.md)).
3. **Bicycle H** for each setup, from stack, reach, head tube angle, spacers, length and the saved cockpit angle and height. Gap = bicycle minus fitted.
4. **Handlebar match** if at least one setup has both |gap Hx| and |gap Hy| within the tolerance. The setup shown is the one closest to the fit. Which setups are "closest" is not a ranking of bikes.
5. **Saddle check.** Sy sets how much seatpost shows: `extension = Sy / sin(seat tube angle) - seat tube length`, and the seatpost insertion (`post length - extension`) must stay within the post's limits. Sx is then `Sy / tan(angle) + setback * sin(angle)`; the saddle can move on its rails by the rail range to make up the difference.
6. A size is a **match** only if both the handlebar and the saddle check pass. A size is "?" when it can't be calculated, for example the ST0035 stem with no angle or height saved. Missing seatpost data is reported as a note, not as a failure.

## Adjustments from the bike as it ships

For each match the result lists what to change, compared with the stock setup: the factory cockpit or stem length, the maximum spacers, the saddle in the middle of its rails and the seatpost it ships with. Each item is data (`kind`, `action`, `from_value`, `to_value`, `amount_mm`) and plain text:

- `remove 10 mm of spacers (from 20 to 10 mm)`
- `change the cockpit from 110 to 130 mm` (or `stem`)
- `move the saddle 12 mm back on its rails (from the middle)`
- `replace the seatpost with the SP... (setback 25 mm)`
- `no change from the bike as it ships`, when nothing needs changing
- `set the saddle height: seatpost inserted N mm (M mm showing)`, always shown; it is set to the fit and is not counted as a change to the bike

The setup shown is the one closest to the fit, so it can differ from the stock bike by a little more than the tolerance needs.

### When the rails are not enough

If the saddle gap is more than the rails allow, the other seatposts that the database lists as fitting the frame (`frame_component_fitments`) are tried. One whose setback and insertion limits work makes the size a match, with a seatpost replacement in the adjustments. If none works, the size stays out of match and the reason says what setback would work, for example `a seatpost with a setback of about 17 mm (2 to 33 mm would do) is needed, and the database has no seatpost with that setback that fits this frame`. The rail range and the other limits are not loosened.

An out-of-match size says why: bar too low or too high, reach too short or too long, saddle too high, seat tube too long, or saddle too far back or forward on the rails (with the seatpost setback that would fix it).

## Settings

All limits are in `bikefit/settings.py` and nowhere else: tolerance (10 mm per axis), stem range (70 to 140 mm), spacer step (5 mm), default rules for missing data (spacers 30 mm, stem angle -6 degrees, stem clamp 40 mm, headset cover 10 mm; the values in use are in the database and edited on the Assumptions page), saddle rail range (15 mm), the effective-stack offset (15.9 mm) and the models the check doesn't apply to. A flag overrides one for a single run, for example `--tolerance 15`.

## Estimates

The CP0048 and CP0018 cockpit angle (-13 degrees) and height (43 mm) are estimates. Any result that uses them says so. See [cockpit-estimates.md](cockpit-estimates.md).

## Juraj's Hy rule

The rule "Hy more than 70 mm above the stack is out, or below stack plus stem height" is not used as a fixed limit. Trying every allowed setup finds the same cases and the ones the fixed rule gets wrong (see calculations.md). A bike is out when no allowed setup gets both axes within tolerance, and the reason is printed.

## Files

| File | What it does |
| --- | --- |
| `scripts/fit_match.py` | The terminal program: flags, printing. Nothing else |
| `bikefit/data.py` | Reads the bikes from the database into plain objects (`load_sizes(conn)`) |
| `bikefit/calc.py` | The calculation. No database, no printing |
| `bikefit/settings.py` | Tolerance and limits |
| `bikefit/store.py` | Saves and reads riders and fits (`add_fit`, `list_fits`, `get_fit`); reusable by a web app |
| `scripts/fits.py` | Terminal tool on top of `bikefit/store.py`: `add`, `list`, `show`, `setup` |
| `sql/schema_fits.sql` | The `riders` and `fits` tables. Safe to run on a database that already has tables |
| `tests/` | Tests: `test_fit_calc.py` needs no database, `test_fit_match_db.py` needs a loaded one (read-only) |

## Functions for the web app (the agreed interface)

The web app imports these and nothing from the terminal files (`scripts/fit_match.py`, `scripts/fits.py`). Every function takes plain values and returns the plain objects shown. Functions that use the database take an open psycopg connection first and never commit; the caller does (`with get_connection() as conn:`).

| Job | Function | Returns |
| --- | --- | --- |
| Create the rider and fit tables if missing | `fit_store.ensure_tables(conn)` | nothing |
| List riders | `fit_store.list_riders(conn)` | `[RiderRecord(id, name, notes, details, n_fits)]` |
| Add a rider (or find by name) | `fit_store.add_rider(conn, name)` | rider id |
| Save a fit | `fit_store.add_fit(conn, rider_name, fit_date, Fitted(hx, hy, sx, sy), label=None, notes=None, details=None)` | fit id |
| List fits, newest first | `fit_store.list_fits(conn, rider_name=None)` | `[FitRecord(id, rider, fit_date, label, source, fitted, notes, details)]` |
| Load one fit | `fit_store.get_fit(conn, fit_id)` | `FitRecord` or `None` |
| Load the bikes | `fit_data.load_sizes(conn)` | `[SizeData]` |
| Evaluate all sizes | `fit_calc.evaluate_all(sizes, fitted, settings)` | `[SizeResult]` (match or not, reasons, handlebar and saddle results, `adjustments`) |
| Make it JSON | `fit_calc.result_to_dict(result)` | dict with `frame`, `size`, `match`, `cannot_calculate`, `handlebar`, `saddle`, `adjustments` |
| Settings | `fit_settings.DEFAULTS`, or `dataclasses.replace(DEFAULTS, tolerance_mm=15)` | `Settings` |

`adjustments` is a list of `{kind, action, from_value, to_value, amount_mm, text}`; the kinds and actions are in `fit_calc.Adjustment`. `FitRecord.fitted` is a `Fitted` and goes straight into `evaluate_all`. Dates are `datetime.date`, so convert them for JSON.

## Reusing it in a web app

The web app in `routes/` does exactly this.

The calculation is kept apart from the terminal on purpose. A Flask route needs only:

```python
from database import get_connection
from fit_data import load_sizes
from fit_store import get_fit
from fit_calc import Fitted, evaluate_all, result_to_dict
from fit_settings import DEFAULTS     # or dataclasses.replace(DEFAULTS, tolerance_mm=15)

with get_connection() as conn:
    sizes = load_sizes(conn)
    fitted = get_fit(conn, fit_id).fitted        # a saved fit, or Fitted(hx, hy, sx, sy)
results = evaluate_all(sizes, fitted, DEFAULTS)
payload = [result_to_dict(r) for r in results]     # plain dicts, ready for jsonify
```

`bikefit/calc.py` takes plain values and returns plain dataclasses; `result_to_dict` turns them into JSON-friendly dicts. Only `scripts/fit_match.py` prints.

## On the fit page

- **Fit limits** (Assumptions page, stored in the database table `rule_defaults`): handlebar height and reach, saddle offset and saddle height tolerances (one number each, counts both ways), shortest and longest stem and the spacer step. The calculation and the plots read them from there.
- **Edit numbers** makes Sy, Sx, Hy and Hx fields. A changed number reloads the page with the numbers in the address, so the matches, plots and non-matching list follow it; nothing is saved until **Save these numbers**, and **Reset to saved** drops them.
- **Bikes that don't match** (folded) lists each size with what stops it, in a few words (`Bar 79 mm low`, `Reach 32 mm short`, `Seatpost 38 mm short`, with the longer reason as hover text). Each can be ticked onto the plots like a match (hollow marks, numbered after the matches). The small plots show the ticked points, the fitted point and the tolerance box with a small margin, at the same scale on both axes.
