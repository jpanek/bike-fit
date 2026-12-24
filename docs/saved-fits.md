# Saved fits and riders

**Real rider data lives only in the database.** Names and measurements are never put in files, tests, docs, examples or the repository. Every number and name in the docs, tests and examples is made up.

## Tables

`sql/schema_fits.sql` creates two tables. It only creates what is missing, so it is safe on a database that already has data: `python scripts/fits.py setup` (or any other `scripts/fits.py` command) adds them to an existing database without a reset. `scripts/init_db.py` creates them on a new one.

| Table | One row is | Required |
| --- | --- | --- |
| `riders` | A person | `name` (unique). Optional `email`, `notes` and a `details` JSON for more |
| `fits` | One bike fit of a rider | rider, `fit_date`, fitted `hx_mm`, `hy_mm`, `sx_mm`, `sy_mm` |

A fit also has an optional `label`, `source` (default `Guru`), `notes` and a `details` JSON for anything else from the report. Sx is positive behind the bottom bracket, as the report prints it. Deleting a rider with fits is blocked.

## Commands

```sh
python scripts/fits.py add --rider "NAME" --date 2030-01-31 --hx 500 --hy 640 --sx 230 --sy 720 \
    --label "first fit" --note "free text" --detail crank_length=170 --detail saddle_model=Foo
python scripts/fits.py list                    # newest first, all riders
python scripts/fits.py list --rider "NAME"
python scripts/fits.py show 1                  # one fit with its details
python scripts/fit_match.py --fit 1            # find bikes for a saved fit
```

`--email` on `add` stores a new rider's email; `python scripts/fits.py set-email --rider "NAME" ADDRESS` sets or changes it later (an empty address clears it). `setup` adds the `email` column to a riders table made before it existed. The address is stored only in the database.

A new name creates the rider. The same name later reuses it. The numbers above are made up.

## For a web app

`bikefit/store.py` has plain functions on an open connection: `ensure_tables`, `add_rider`, `add_fit`, `list_fits`, `get_fit`. They return `FitRecord` objects whose `fitted` field goes straight into `evaluate_all`. The caller commits.

## What else from the Guru report is worth storing

The first version keeps only what the calculation needs: the four coordinates and the date. The rest can go in `details` now (`--detail KEY=VALUE`) and move to real columns once something uses it.

| Field | Why it is worth keeping |
| --- | --- |
| Saddle height, setback, reach and drop | Cross-checks on the coordinates (see [guru-report.md](guru-report.md)), and the "adjust an existing bike" job compares them with the current bike |
| Saddle thickness and clamp to nose | Needed to turn Sy and Sx back into saddle height and setback |
| Saddle and handlebar model, bar width | A new bike should match the bar width; models say what the fit was done on |
| Crank length | Changes the saddle height that feels the same |
| Operator and store | Which fitter, in case fits differ by who did them |
| Free notes | They sometimes carry saddle or comfort remarks |
| Recommended bike pages | Guru's own suggestions, to compare with this app's matches |

For riders, height and inseam are the likely next fields.
