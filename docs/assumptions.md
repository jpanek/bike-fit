# Assumptions

Some numbers the app uses are not published by the maker, or are published but doubtful. They are all listed on the **Assumptions** page (top menu), where each can be corrected against a real bike. A corrected value counts at once for every fit.

## What is listed

- **Stem and cockpit angle and height** where Canyon or Trek publish none (the method for Canyon's is in [cockpit-estimates.md](cockpit-estimates.md)).
- **Spacers on the bike as it ships.** Canyon publishes only the most spacers a frame allows, so the bike is taken to ship with that much (the value is left empty, meaning "the maximum"). The Madone SL is set to 35 mm, copied from the SLR, because the SL's amount was not found.
- **Published numbers we doubt.** Today only the Endurace CF SLX 2XL stack: Canyon's page says 622 mm, a third-party table says 652 mm.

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
