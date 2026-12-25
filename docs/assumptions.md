# Assumptions

Some numbers the app uses are not published by the maker. They live on three pages in the top menu:

- **Assumptions** (`/assumptions`), tab **Default values**: what the app assumes where a bike's own number isn't known. Small tiles in two groups, Handlebar (spacers, stem clamp height, stem angle, headset cover) and Seatpost (offset, minimum insertion). Each tile has the number, a Save button and an "About" fold with the basis, how far off it could be and how to measure it.
- **Brand parameters** (`/brands`, the other tab): the estimated height and angle of a brand's own stems and cockpits (Canyon ST0035, CP0018 and CP0048, the Trek RCS Pro Blendr), a small tile for each part, by brand.
- **Inputs** (`/inputs`, titled Manual inputs): values to type in for one bike or cockpit, mostly what still needs measuring (a one-piece cockpit's height, an aero seatpost's minimum insertion).

Links from the Bikes page land on the right page at the entry. A corrected value counts at once for every fit.

Maker facts are not assumptions and are not listed: the most spacers a frame allows, and published stack figures, even where two sources disagree (the Endurace CF SLX 2XL). They stay in the database with their notes.

## Default values

Juraj's rules, 24 December 2026. They only apply where a bike has no number of its own; a published, measured or separately estimated value always wins, and changing a default only affects the bikes still using it.

| Default | Value | Applies to |
|---|---|---|
| Spacers | 30 mm | The most spacers allowed and the amount the bike ships with, whichever is missing. If only one is missing only that one is filled, and the shipped amount never goes above the maximum. |
| Stem clamp height | 40 mm (20 mm to the middle) | **Separate stems only** |
| Stem angle | -6 degrees | Any stem or one-piece cockpit |
| Headset cover | 10 mm | **Separate stems only** |
| Seatpost offset | 15 mm | Any seatpost, round or aero. Usually 15 to 20 mm on a classic round post, 0 to 25 mm in all (BikeRadar). Cannondale 15 mm, Specialized 20 mm, Bontrager (Trek) 20 mm, Van Rysel RCR 15 mm. It replaced separate round (15) and aero (0) defaults on 25 December 2026; no bike changed: only the round EDR CF posts lacked an offset. |
| Seatpost minimum insertion | 80 mm; the most is then 100 mm more, as on the Canyon posts | **Normal round seatposts only.** Based on the Canyon posts in the database and typical carbon posts. |

The clamp and the cover together give 30 mm from the top of the frame to the middle of the stem. Sources for them: ENVE stems are 39 to 44 mm tall across eight stems, with their road stem at 41, and the Zipp Service Course is 41 mm, so a 40 mm clamp is right within a millimetre or two. Headset covers vary more: low ones are about 5 to 9 mm, and FSA also sells 10 and 15 mm ones. That was a quick look at a few brands, not a survey, so the 30 mm is usually within about 5 to 8 mm of the real bike.

A **one-piece cockpit with no known height gets no default.** Bikes with it stay out of the matches, and the cockpit shows on the page under "Needs measuring" until a value is entered. In the database the field is left empty for such bikes, and the defaults are applied in `bikefit/` (`spacer_limits` and `resolve_part` in `calc.py`, `load_sizes` in `data.py`), so a real value added later replaces the default by itself. The values in use are in the `rule_defaults` table (`sql/migrate_defaults.sql`).

**The shape of a seatpost is recorded in its data** (`"shape": "round"` or `"aero"` in the seatpost's `manufacturer_specs`), never guessed from the model name. It only matters for the insertion: **an aero post, a post with no shape, or a seat mast gets no insertion default.** If its minimum insertion is not published, bikes with it stay out of the matches (the saddle check says "needs measuring") and the seatpost is listed under "Needs measuring" on the page (mark it in its seed with `"needs_measuring": ["offset_mm", "min_insertion_mm"]` and leave out `"shape": "round"`). Once entered, the most insertion is taken as the minimum plus 100 mm. The Van Rysel EDR CF 2026 is the example of a bike that uses the defaults: its VR carbon seatpost is a normal round 27.2 mm post, so it takes the offset and insertion defaults.

Bikes already in the database keep their own values, for example the Madone's 20 mm (clamp 40 mm and cover 0 mm, Juraj's assumption).

## What is listed

- **Stem and cockpit angle and height** where Canyon or Trek publish none (the method for Canyon's is in [cockpit-estimates.md](cockpit-estimates.md)).

**Not listed, still in the database:** the spacers a bike ships with and the Endurace CF SLX 2XL stack. Two figures there are our own, not the maker's, so they are worth a look if they ever matter: the **Ultimate CFR 2026** maximum of 20 mm (Canyon's page doesn't state it; 20 mm is the CP0048's height adjustment, as on the Aeroad), and the **Madone SL** shipped 35 mm (copied from the SLR; the SL's own amount was not found; Trek's 40 mm maximum is published). The Canyon "ships with the maximum" figure follows from Canyon publishing only that maximum.

Match tolerance, the stem range and the rail limit are Juraj's working rules, not estimates. They live in `bikefit/settings.py`.

## The Madone SL, in short

- Stem height 20 mm: Juraj's assumption of a 40 mm tall clamp and no headset cover. Trek's FAQ mentions a bearing cover, so the real height may be larger. Every 10 mm more means 10 mm fewer spacers.
- Geometry and rail heights come from Trek's table for the SLR and a third-party table for the SL. They are the same numbers, but the SL's own table was not found.
- The saddle is set by a **seat mast cap**, short or tall, with a published saddle rail height range per size. Trek measures that height from the bottom bracket along the seat tube line (the range moves up by exactly the seat tube length from size to size), so it is compared with Sy / sin(seat tube angle). Both caps have 0 mm offset; with that, the rails must cover the rest of Sx within the usual 15 mm.
- All sizes ship with the short cap (Trek's FAQ).

## How it is stored

The marks sit in the data rows (`manufacturer_specs`), set by the seed files:

| Key | Meaning |
|---|---|
| `estimated_fields.<field>` | `value` (the original), `basis`, `meaning` |
| `doubted_fields.<field>` | `published`, `alternative`, `basis`, `meaning` |
| `user_values.<field>` | a value changed on the page: `value`, `status` (`estimate` or `measured`), `note`, `changed_at`, `original` |

Saving writes the new value to the real column and records it under `user_values`. **Go back** restores the original and removes the record. Seeds never touch a field that has a `user_values` entry, so rerunning any seed file keeps your values. A part whose every estimated field is marked `measured` is no longer flagged as an estimate.

Before saving, the page asks the server what the new value would change for the saved fits (nothing is saved by that). Saving needs the form's token, and requests from other sites are refused, because the app has no login.

## Adding a new estimate

In the seed file, put `estimated_fields` on the row with the field's `value`, a `basis` and a `meaning`, and make the seed's update skip the field when `manufacturer_specs->'user_values' ? '<field>'`. The page lists the fields `height_mm`, `angle_deg`, `stock_spacer_mm` and, for doubted numbers, `stack_mm`; a new kind of field needs an entry in `FIELDS` in `bikefit/assumptions.py` (limits and how to measure it).
