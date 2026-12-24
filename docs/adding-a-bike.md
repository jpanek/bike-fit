# Adding a bike

What it takes to load a new bike, which numbers the calculations cannot do without, and which can be estimated when they are missing. Terms are in the [glossary](glossary.md); formulas in [calculations.md](calculations.md) and [fit-methods.md](fit-methods.md).

## Steps

1. Copy the seed file closest to the new bike: `seed_canyon_endurace_cf_2026.sql` for a separate stem and handlebar, or `seed_canyon_aeroad_cfr_2026.sql` for an integrated cockpit.
2. Replace the model, year, geometry, parts and source links throughout the file, including the filters near the end. Only put manufacturer data there. Leave unknown values empty.
2a. Set the model family in the frame insert (`family`, and again in the `DO UPDATE SET` list): Aeroad, Endurace, Ultimate. Families are what the brand and model filter on the results page lists, so one family covers all versions and years of a model line. Do not leave it out; a frame without one is filtered under its full model name.
3. Load it with `python seed/run_sql.py <file>`, and again, to check that it can be rerun safely.
4. If the stem or cockpit angle and height are not published, estimate them (below) and add them to `seed/seed_estimated_cockpit_geometry.sql` (or a similar file) marked as estimates. Run that file after the bike files.

## Must have, per frame size

The bicycle H, S can't be calculated without these. Where to look: the manufacturer's geometry table, usually a PDF or a table on the product page. Check units and the definition of each (Canyon's stack and reach are to the head tube top; some makers use other points).

| Number | Column | Used for | If missing |
| --- | --- | --- | --- |
| Stack | `frame_sizes.stack_mm` | Hy | Can't calculate Hy. Don't estimate: get the geometry table. |
| Reach | `reach_mm` | Hx | Can't calculate Hx. Same. |
| Head tube angle | `head_tube_angle_deg` | Hx and Hy through the spacer and stem direction | Can't calculate. Some makers list it only per size, so read every size. |
| Seat tube angle | `seat_tube_angle_deg` | Sx | Can't place the saddle. |
| Seat tube length | `seat_tube_length_mm` | Saddle extension | Can't check the saddle height is reachable. Takes the check off, which means saddle-height results are unchecked. |
| Maximum spacer height | `max_spacer_height_mm` | How many spacers can be used | Leave it empty. The default rule applies (30 mm, editable on the Assumptions page), and the bike is listed there under that default. |
| Stock stem or cockpit length | cockpit or stem linked in `factory_configurations` | Stock setup, and the check against effective stack | Can't show the stock bike. Ask the maker or read it off the spec sheet. |

Not used by the formulas, but cheap to keep: head tube length, wheelbase, chainstay, bottom bracket offset.

## Must have, per frame model

| Number | Column | Used for | If missing |
| --- | --- | --- | --- |
| Stem or cockpit lengths that fit | rows in `stems` or `cockpits`, linked in `frame_component_fitments` | What can be recommended (70 to 140 mm for road bikes) | The app can only use the stock length. Use the maker's list of lengths. |
| Seatpost length, offset (setback), minimum and maximum insertion | `seatposts` | Saddle position and the extension check | Without insertion limits the saddle check can't run. Without the offset the Sx formula can't be used. |

## Can be estimated: stem or cockpit angle and height

The makers who sell an integrated cockpit (Canyon) don't publish these. They matter: **Hy depends on them (14 to 26 mm across the plausible range), Hx hardly (4 to 6 mm)**.

- **Angle:** against the line square to the steerer. Negative points down. Usual stems are -6 or -17.
- **Height:** head tube top to the cockpit's centreline at the steerer, spacers not included (headset cover plus the lower part of the clamp). About 43 mm for the Canyon cockpits.

Order of preference:

1. **The maker publishes them.** Use that and store it as manufacturer data. This is common for separate stems (length and angle are on the part), but not the clamp height.
2. **Estimate from effective stack and reach** with the same stem or cockpit on several sizes. This is the method in [cockpit-estimates.md](cockpit-estimates.md), done by `tools/estimate_cockpit_geometry.py`. It needs at least three sizes with **different** stem or cockpit lengths, and the effective values on each. Mark the result as an estimate.
3. **No effective values, or every size has the same stem length** (the angle can't be fitted):
   - Several models with the same cockpit can be fitted together. Fitting is only possible if their lengths differ.
   - Measure one bike: the angle with a level app on the stem, and the height with a ruler from the top of the head tube to the middle of the clamp. One measured bike settles the part for the whole range.
   - Otherwise take the nearest estimated part (for Canyon: -13 degrees and 43 mm for the CP0048, -10 and 49 for the ST0035) or the spreadsheet's 40 mm, **and mark it as a guess** with its source. Treat Hy results from it as uncertain to 15 mm or more.

Always say in the data that a number is an estimate, and where it came from (`manufacturer_specs->'estimated_fields'`, as in the existing estimates file).

## Useful, for estimating and checking

| Number | Column | Why |
| --- | --- | --- |
| Effective stack and reach | `effective_stack_mm`, `effective_reach_mm` | Give the angle and height estimate, and the check on Hy (`effective stack - 15.9`). Reach goes to the hoods and is never compared with H. |
| What they are measured to | `manufacturer_specs` | Canyon doesn't define them. Other makers may. The check assumes the stack ends at the bar top. If a maker measures to the clamp centre, the offset is 0, not 15.9. |
| Stock spacer height behind the effective values | `manufacturer_specs` | The estimate assumes all spacers fitted. If the maker states otherwise, change the calculation. |
| Handlebar width and drop | `handlebars` | Not used by the calculations yet. |

If the effective values are published for some sizes only, the fit uses those sizes. If they are not published at all, the check can't be run and the angle and height rest on option 3 above.

## Before relying on a new bike

- Run the load twice. The result should be the same.
- Run `tools/estimate_cockpit_geometry.py` and read the largest error. Over 2 mm means a data error or a wrong assumption. Look for one size that is out, as with the Endurace CF SLX 2XL.
- Compare bicycle Hy of the stock setup with the effective-stack check. Within a few millimetres from the mid sizes up is expected.

## Databases made before the family column

`frames.family` was added later. On an existing database run `python seed/run_sql.py sql/migrate_frame_family.sql` once (it only adds the column and fills the Canyon models already loaded, and is safe to rerun). New databases get the column from `sql/schema.sql`. Back the database up first.

## Bikes with a seat mast (Trek Madone)

Where the saddle is set by a mast cap, not a seatpost, put one row per cap and size in `seat_masts`: the saddle rail height range the maker publishes, the offset, and `is_stock` for the cap that ships. The app compares Sy / sin(seat tube angle) with that range and, if the stock cap does not reach, tries the other caps. Run `sql/migrate_seat_masts.sql` on an older database first.

`frame_sizes.max_spacer_height_mm` is the most spacers allowed; `stock_spacer_mm` is how many the bike ships with, if that is not the same. Leave it empty to mean the maximum.

If a number is missing, leave the database field empty. The default rules fill in spacers (30 mm), stem or cockpit angle (-6 degrees) and, for a separate stem only, its height (40 mm clamp, 10 mm cover); a one-piece cockpit without a height stays out of the matches until measured. Seatpost setback missing: 15 mm for a normal round post, 0 mm for the brand's own aero post (record which in `manufacturer_specs` as `"shape": "round"` or `"aero"`; it is never guessed from the name); minimum insertion missing: 80 mm, round posts only; any other post or a seat mast with that missing is marked `"needs_measuring"` and keeps the bike out of the matches. See [assumptions.md](assumptions.md).

Any number you had to assume goes in `manufacturer_specs->'estimated_fields'` so it shows on the Assumptions page; see [assumptions.md](assumptions.md).
