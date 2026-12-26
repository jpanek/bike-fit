---
name: load-brand
description: How to load a new bike brand (frames, cockpits, stems, seatposts, compatibility) into the BikeFit database. Use whenever a brand, a frame or a component range is to be added.
---

# Loading a brand into the BikeFit database

Follow these four steps for every brand. Published numbers go in as facts; unpublished numbers stay empty so the default rules
(Assumptions page) apply; nothing is guessed. Record the source URL of every part and frame.

1. **Check the brand's lineup.** Open the brand's own pages (not shops or reviews, unless the brand has no page, and then say so)
   for every road model: the model page, then each trim page. Some sites need the built-in browser (Specialized returns 403 to plain
   fetches; Cervélo and Merida render with scripts). Geometry may be an HTML table, a JSON-LD block or an image: read the image at its
   natural size and check values in crops.
2. **Find which frames have unique geometry and compatibility.** Compare the geometry table of every trim; trims with identical
   tables are one frame, loaded once. A different table is a different frame (alloy vs carbon, rim vs disc, older generation).
   Note which cockpit, stem and seatpost each trim ships with.
3. **Load every version of the components the brand sells for those frames:** each separate stem length, each one-piece cockpit
   (`cockpits` table) with all lengths, bars if they matter, and each seatpost version (length, offset, shape) per frame.
   Keep apart what ships with a size (factory configuration, per size) and what is only sold separately.
   One row per length; unpublished angle/height stay empty.
4. **Keep the compatibility table up to date** (`frame_component_fitments`): `stock` = ships with it, `compatible` = the brand's page
   or spec says it fits, `incompatible` = the brand says it does not (or its steerer/seatpost shape rules it out), nothing = not known.
   Every row has a source URL and a note. The matching only uses parts that ship with a frame or fit it, so a cockpit from one
   bike never turns up on another. Never downgrade a `stock` row.

## Mechanics
- Seeds are rerunnable SQL files in `seed/` (`seed_<brand>_<model>_<year>.sql`), loaded with `venv/bin/python seed/run_sql.py seed/<file>.sql`.
  Parts are added only if missing; a value changed on the Assumptions page (`manufacturer_specs->'user_values'`) is never overwritten.
- Back the database up first: `docker exec bike-fit-db pg_dump -U "$DB_USER" -Fc "$DB_NAME" > private/bike_fit-before-<tag>-$(date +%Y%m%d-%H%M%S).dump` (the `private/` folder is git-ignored).
- A frame size that cannot be compared honestly (a front end the numbers don't describe, a missing seat tube length, a table value that
  looks like a misprint) gets `manufacturer_specs->>'not_calculated'` set to the reason: it stays out of the matches and the reason is shown.
- After loading, check each new frame with `load_sizes` + `evaluate` using made-up fit numbers (never a rider's real numbers), and run the tests:
  `DB_NAME=bike_fit_test venv/bin/python -m unittest discover -s tests -t .`
- Real rider names and fit numbers never go into files, tests, examples or commit messages. Commit only the seed files and code you changed.
