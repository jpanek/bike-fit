# Bike Fit

An assistant for bike fitting. You give it the position measured in a bike fit, and it tells you which road bikes, in which sizes, can reproduce that position and what has to be adjusted on each one.

**Status: early.** The bike database works and a terminal fit calculation exists (`python scripts/fit_match.py`). The Gurufit web page runs locally with `python app.py` (see below).

- [Purpose and scope](docs/purpose-and-scope.md): what the app is for, what the first version does, and what waits.
- [Calculations](docs/calculations.md): the formulas, reference points, adjustment limits, and what isn't settled.
- [Glossary](docs/glossary.md): fitted H, S and bicycle H, S, and the other terms.
- [Saved fits and riders](docs/saved-fits.md): where the rider's fits live (in the database only) and how to save and use them.
- [Running the fit calculation](docs/fit-calculation.md): how to run it, what it checks, and how to reuse it in a web app.
- [How the bicycle H is calculated](docs/fit-methods.md): one method from the components, with Canyon's effective stack as a check.
- [Adding a bike](.claude/skills/load-brand/SKILL.md): the checklist for loading a bike, brand or part, with the required numbers, defaults and sources.
- [Estimating a cockpit's angle and height](docs/cockpit-estimates.md): how the saved angles and heights were found, and how to repeat it.
- [Guru fit report](docs/guru-report.md): every field in the fitting machine's PDF, so it needn't be opened again.
- [Data](docs/data.md): how the database is organised, the data rules, how to add a bike, and known gaps.

## Setup

You need Docker and Python 3. Run everything from the project folder.

1. Create `.env` with the connection settings. See `.env.example`. `docker-compose.yml` reads `DB_PASSWORD` from the same file:

   ```
   DB_HOST=localhost
   DB_PORT=5433
   DB_NAME=bike_fit
   DB_USER=bike_fit
   DB_PASSWORD=<any password you choose; the database container is created with it>
   ```

2. Start the database and install the Python packages:

   ```sh
   docker compose up -d
   python3 -m venv venv
   source venv/bin/activate
   pip install -r requirements.txt
   ```

3. Create the tables and load the bikes:

   ```sh
   python scripts/init_db.py
   python scripts/load_seeds.py
   ```

   `load_seeds.py` runs every seed in `seed/` in a fixed order (the list is in the script; it stops if a seed file is not listed). The estimated cockpit angle and height (see [cockpit-estimates](docs/cockpit-estimates.md)) and the part-field fixes load last.

The bike files can be loaded again at any time. They update what is there instead of duplicating it.

## Starting over

`python scripts/init_db.py` only creates tables. If tables already exist, it stops and changes nothing.

`python scripts/init_db.py --reset` **deletes all tables and data, including every saved rider and fit**, then recreates the tables. It asks you to type the database name first. Load the bikes again afterwards. Anything you added by hand and didn't put in a seed file is lost.

If your database already has tables, add the rider and fit tables with `python scripts/fits.py setup`. It changes nothing that exists.

A database created before `width_min_mm`, `width_max_mm` and `max_insertion_mm` were added to `sql/schema.sql` may lack those columns. If loading a bike fails with "column does not exist", reset the database or add the columns by hand.

## Run the web app

With the database running (`docker compose up -d`) and the venv active:

```sh
python app.py
```

Then open <http://127.0.0.1:8050> on this Mac, or the Wi-Fi address it prints from another device on the same network. There is no login, so anyone on that network can open the page and see the riders; use it only on a network you trust. Debug mode is off on purpose, because Flask's debugger would let anyone on the network run code on this Mac. The database port is published on this Mac only (`127.0.0.1:5433` in `docker-compose.yml`). To change the app's port, edit `PORT` in `routes/__init__.py`. Enter a rider and the fitted H, S from the Guru report, save, and the page lists the matching frames and sizes with the adjustments from the stock bike. If the database isn't running it says so and tells you how to start it.

The page uses Bootstrap 5, the Inter and Outfit fonts (both open source, SIL OFL) and htmx, all local copies in `static/vendor/` so it works offline. Styling is in two files: `static/css/theme.css` (colours and the page width) and `static/css/app.css` (the components). The plots on the results page are drawn by `static/js/dashboard.js`; every point and difference it draws is calculated in `bikefit/plot.py`, so there is one formula, in Python. To use the real logo, save it in `static/img/` and swap it in for the text logo in `templates/base.html`.

**Page width.** One variable sets the width of the whole page (the grey shell, padding included): `--page-max` at the top of `static/css/theme.css`, now `1440px`. Everything inside adapts to it (the plots redraw, the tiles reflow), so change that number and nothing else.

## Where things are

```
app.py        starts the web app, nothing else
routes/       the web pages and form handling
templates/    the HTML
static/       Bootstrap, htmx, the two small css files
bikefit/      the calculation and database code, shared by the web app and the scripts
scripts/      terminal commands: fit_match.py, fits.py, init_db.py
sql/          table definitions
seed/         bike data and the loader
tools/        one-off analysis
docs/ tests/
```

## Files

| File | What it does |
| --- | --- |
| `app.py`, `routes/`, `templates/`, `static/` | The Gurufit web app |
| `docker-compose.yml` | Runs PostgreSQL 17 on port 5433 |
| `bikefit/db.py` | Opens the database connection using `.env` |
| `sql/schema.sql` | Defines the tables |
| `sql/migrate_defaults.sql` | Adds the default rules for missing data (`rule_defaults`) to an existing database (safe to rerun) |
| `sql/migrate_seat_masts.sql` | Adds seat mast caps and the stock spacer amount to an existing database (safe to rerun) |
| `sql/migrate_frame_family.sql` | Adds `frames.family` to an existing database (safe to rerun) |
| `scripts/init_db.py` | Creates the tables, or resets the database with `--reset` |
| `scripts/load_seeds.py` | Loads all seed files in the right order |
| `sql/migrate_parts_structure.sql` | Moves an older database to the current parts structure (stock only in builds, fits with a basis; safe to rerun) |
| `bikefit/allowed.py` | The one place that decides which parts may go on a frame size (stock, fits, doesn't fit, not known) |
| `seed/run_sql.py` | Runs one SQL file against the database |
| `seed/seed_canyon_*.sql` | One file per bike model (manufacturer data) |
| `seed/seed_trek_madone_sl_gen8_2025.sql` | Trek Madone SL Gen 8 (2025), stems and seat mast caps |
| `bikefit/components.py`, `templates/components.html` | The Components page (`/components`): every unique cockpit, stem and seatpost; facts read-only, estimated or missing values editable |
| `bikefit/catalog.py`, `routes/bikes.py`, `templates/bikes.html` | The Bikes page (`/bikes`): every bike in the database by brand and model, read-only, with the brand and model filter; assumed numbers link to the Assumptions page |
| `seed/seed_van_rysel_rcr_f_pro_2025.sql` | Van Rysel RCR-F Pro (2025): one-piece Deda cockpit and aero seatpost; cockpit height and post minimum insertion left empty (needs measuring) |
| `seed/seed_van_rysel_edr_cf_2026.sql` | Van Rysel EDR CF (2026), stems and carbon seatposts; seatpost offset and insertion left empty (defaults apply) |
| `seed/seed_assumption_marks.sql` | Marks the assumed and doubted Canyon numbers. Run after the bike files |
| `seed/seed_estimated_cockpit_geometry.sql` | Estimated cockpit angle and height, marked as estimates. Run after the bike files |
| `scripts/fit_match.py` | Terminal program: which bikes and sizes match a fit |
| `bikefit/calc.py`, `bikefit/data.py`, `bikefit/settings.py` | The calculation, reading the bikes, and the tolerance and limits |
| `scripts/fits.py`, `bikefit/store.py`, `sql/schema_fits.sql` | Save and list riders and their fits in the database |
| `tools/estimate_cockpit_geometry.py` | Fits the cockpit angle and height from the database. Read-only |

## Assumptions

The default values for missing data are on the **Assumptions** page. Every cockpit, stem and seatpost, with the numbers we estimated or are missing, is on the **Components** page, where they can be corrected against a real bike. How it works: [docs/assumptions.md](docs/assumptions.md).


## Login (for a server)

Without `APP_PASSWORD_HASH` in `.env` the app has no login (fine on your own Mac). On a server, run `python scripts/set_password.py --secret-key` to set one shared password, then start with `gunicorn wsgi:app`; `wsgi.py` refuses to start without the password hash, `SECRET_KEY` and `DB_PASSWORD`. Behind Nginx set `PROXY_HOPS=1` in `.env`.
