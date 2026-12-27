# Data

`sql/schema.sql` is the reference for every column. This page explains the ideas behind it.

## How it is organised

| Table | One row is |
| --- | --- |
| `brands` | A manufacturer |
| `frames` | A frame model in a model year |
| `frame_sizes` | One size of a frame, with its geometry |
| `stems`, `handlebars` | One variant of a part, such as a 100 mm stem |
| `cockpits` | One variant of a one-piece or integrated bar and stem |
| `seatposts` | One variant of a seatpost |
| `factory_configurations` | The parts a frame size is sold with |
| `frame_component_fitments` | Whether a part can be fitted to a frame or to one size |
| `riders`, `fits` | A person, and their bike fits (fitted H, S). Real rider data lives only here: see [saved-fits.md](saved-fits.md) |

What a bike **ships with** and what **can be fitted** are kept apart on purpose. The first describes the bike as sold, and the second describes the possible adjustments.

A factory configuration has either a cockpit or a separate stem and handlebar, never both.

## Rules

- **Use manufacturer data.** Record the page it came from in `source_url`.
- **Leave unknown values empty.** Don't guess. An empty value means "not published" or "not entered yet".
- **Copy published values as they are,** even when they look wrong, and add a note.
- **Keep the original specification** in `manufacturer_specs`, next to the normal columns.
- **Don't store calculated results.** Fit coordinates and gaps are worked out by the app.
- **Use millimetres and degrees,** as the column names say.

## Bikes loaded

| Model | Year | Type | Sizes | Maximum spacers |
| --- | --- | --- | --- | --- |
| Canyon Aeroad CFR | 2026 | aero | 7 | 20 mm |
| Canyon Endurace CF | 2026 | endurance | 7 | 18 mm |
| Canyon Endurace CF SLX | 2026 | endurance | 7 | 20 mm |
| Canyon Endurace CFR | 2026 | endurance | 6 | 20 mm |
| Canyon Ultimate CFR | 2023 | race | 7 | 15 mm |
| Canyon Ultimate CFR | 2026 | race | 7 | 20 mm (see below) |

## Adding a bike

See the loading checklist [load-brand skill](../.claude/skills/load-brand/SKILL.md) (via [adding-a-bike.md](adding-a-bike.md)): the steps, the numbers that must be there, the defaults for the missing ones.

## Known gaps

- **Stem and cockpit angle and height are estimates, not manufacturer data.** Canyon doesn't publish them. The CP0048 (-13 degrees, 43 mm), CP0018 (-9, 43) and ST0035 stem (-10, 49) rows get their values from `seed/seed_estimated_cockpit_geometry.sql` (run it after the bike files). Every such row carries `manufacturer_specs->'estimated_fields'`, which says it is an estimate and points to [cockpit-estimates.md](cockpit-estimates.md) for how it was made. Anything that is not an estimate of this kind stays empty.
- **Handlebar reach and drop are empty** too. The current calculations don't need them, because H is the centre of the bar.
- **Stock versus fits.** Stock parts live only in `factory_configurations` (per size and build). Other parts are "fits" (`compatible`) or "doesn't fit" (`incompatible`) rows in `frame_component_fitments`, each with a `basis` (`brand_page`, `brand_spec`, `spare_parts_list`, `shop`, `person`); no row means not known. Besides product and build pages, a brand's FAQ and support pages are a source (e.g. Trek's Madone Gen 8 and Domane Gen 5 FAQs); `scripts/check_parts.py` checks basis, source, builds and gaps. `bikefit/allowed.py` combines them, and the Compatibility page and pop-up show stems, cockpits, seatposts and handlebars. See [parts-review-draft.md](parts-review-draft.md) for what was read, changed and cannot be known per brand.
- **Endurace CF SLX size 2XL has a stack of 622 mm that looks wrong.** Its effective stack is 20 mm above size XL, like the other sizes, but its stack is 11 mm below. Every other size has about the same gap between the two. That implies a stack near 653 mm. The seed file keeps it as Canyon published it. Check it before trusting a 2XL recommendation.
- **Bottom bracket drop and effective top tube columns are empty.** Canyon's "Bottom Bracket Offset" and "Top Tube Length" values are kept in `manufacturer_specs`.

## Checked against Canyon's site (24 December 2026)

The geometry pages for the Ultimate CFR, Endurace CF, CF SLX and CFR, and the effective stack and reach for the Aeroad CFR, were read again and compared with the database. **Stack, reach, effective stack, effective reach, head tube angle and (where read) seat tube length match for every size.** The pages were read through a summarising tool, so a one-off misreading is possible. Juraj's spreadsheet has a 549 mm effective reach for Aeroad size S, where Canyon and the database have 548.

What Canyon publishes on the open points:

- **Cockpit angle and height:** not published. The CP0048 page lists lengths of 70 to 140 mm, a maximum spacer height of 20 mm, and compatible forks. It has no angle, rise or height.
- **Fitment:** the CP0048 page lists compatible forks, not frames or lengths per size: FK0137-02 (Aeroad), FK0146-01 (Ultimate) and FK0149-01 (Endurace), and says it can't replace the CP0018. All lengths from 70 to 140 mm are offered, so the app can use that range for frames that take the CP0048. Which frame uses which fork isn't checked. The 140 mm length is now in the seed files, so the CP0048 has 70 to 140 mm in the database.
- **Spacers behind the effective values:** Canyon doesn't say. The "Spacer" row in each geometry table is 20 mm (15 mm for the Ultimate, 18 mm for the Endurace CF), which Juraj reads as the **maximum**: it can be reduced in 5 mm steps but not exceeded. The working assumption is that the effective values include that maximum.
- **SP0093 seatpost offset:** Canyon's spare part page for the SP093-01 says "10 mm setback". Now in the seed files (the page names the SP093-01, which is assumed to be the same part as the SP0093). The same page says the SP093, SP106 and SP105 share one shape and can be swapped. The SP0105 setback is also 10 mm.
- **Endurace CF SLX 2XL stack:** Canyon's live page also says 622 mm, so the database matches its source. A third-party site, [BikeInsights](https://bikeinsights.com/bike-geometries/6a03e3e8e02a09001ac8e839-2026-canyon-bicycles-endurace-cf-slx-base-2xl), lists 652 mm and 415 mm reach, which fits the effective stack. Treat 652 as likely but not from Canyon. The seed file keeps 622 mm and says so in its header.
- **Ultimate CFR 2026 (product 4069):** a separate bike from the 2023 one, with the CP0048 cockpit and the SP095 seatpost (setback 15 mm, length 349, insertion 90 to 190). The page doesn't state a maximum spacer height or a model year. 20 mm is taken from the CP0048's 20 mm height adjustment, and 2026 from the image file names and the footer. Its sheet lists effective stack and reach in the same sense as the Aeroad, so the effective-stack check applies and agrees within about 1 mm from size S up. Whether the SP095 also fits the 2023 frame is unknown, so it is linked to the 2026 frame only.
- **Mixed columns:** the database stores the 2023 Ultimate's Stack+ and Reach+ in the same `effective_stack_mm` and `effective_reach_mm` columns as the other models' hood-based effective values. They are not the same measure. Don't compare them across models.
