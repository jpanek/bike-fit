---
name: load-brand
description: The one guide for adding or changing bike data in the BikeFit database: load, add or update a bike, frame, brand, stem, cockpit, handlebar or seatpost, its builds and what fits it. Use whenever any of these is to be added, loaded, corrected, reviewed or checked ("check the Trek Domane").
---

# Loading a bike (one bike, or a whole brand)

## Check mode ("check <bike or brand>", already in the database)
Compare first, change nothing.
1. Do step 1 fresh: list and read the brand's pages again (every build, part page, width/colour page, FAQ), as if nothing were loaded.
2. Compare steps 2 to 6 with what is stored: frame numbers, builds per size, every length/width/offset, sold_separately and part_code, every fit and doesn't-fit (basis, source), missing values left empty. Run `scripts/check_parts.py`. Step 0's "not already loaded" applies to loading only.
3. Result = one table, no fixes yet: **what** (bike, part, size) | **stored** | **what the source says + the exact line + URL** | **verdict**: right / wrong / missing / not known. Plus pages read vs unreadable.
4. Fixes only after Juraj's yes; then steps 7 to 9 apply (backup, seed, checks, self-review, report).

Value of the app = every stem, cockpit, seatpost and bar a brand offers, and which frames each fits, each answer with a source.
Published numbers go in as facts. Unpublished numbers stay empty (step 6). Nothing is guessed. Work the steps in order; each ends with "done when".
Terms: [glossary](../../../docs/glossary.md). Why the defaults are what they are: [assumptions](../../../docs/assumptions.md).

## 0. Prepare
- Which bike, which **generation**? Same geometry table = same frame, loaded once (different table = different frame: alloy vs carbon, rim vs disc, older generation). Check it is not loaded: `select model, model_year from frames`.
- Back up: `docker exec bike-fit-db pg_dump -U "$DB_USER" -Fc "$DB_NAME" > private/bike_fit-before-<tag>-$(date +%Y%m%d-%H%M%S).dump` (`private/` is git-ignored). Source `.env` first.
- Pick the closest existing seed as template (separate stem + bar: `seed_canyon_endurace_cf_2026.sql`; one-piece cockpit: `seed_canyon_aeroad_cfr_2026.sql`; per-size builds and widths: `seed_merida_scultura_2026.sql`; seat mast: `seed_trek_madone_sl_gen8_2025.sql`).
- **Done when:** the frame is not already loaded, a dump exists, a template is chosen.

## 1. Sources (read before loading anything)
List the pages first: geometry; **every build of the frame** (each trim ships different parts); each part's own page; **one page per width, length or colour** (each lists its own lengths); spare-parts tables and accessory pages; the brand's **FAQ and support pages** for the frame (they state stem systems, post offsets and lengths, maximum post length, shifting limits, what is sold separately).
- The brand's own pages first. A shop only where the brand has no such line: for "sold separately", or for a compatibility line that names the frame; always basis `shop`, and say so.
- **House brands** are the bike brand's own (Roval, Bontrager, Syncros and the like): load everything they sell for the frame. Other makers' parts (Vision, Deda, FSA, Ritchey...) are loaded only in the versions that ship stock.
- **Read the page text** (built-in browser: navigate, then `document.body.textContent`; same-origin `fetch` + `DOMParser` for a list of pages). A fetch summary is not a source. Specialized, Cervélo, Merida, Trek, Scott need the browser. Geometry in an image: read at natural size, check in crops.
- Keep the URL and the **exact line** for every value and every answer. A page you cannot read after a real attempt is written down (URL, why); do not work around it with a guess.
- **Done when:** a list exists with each page marked read / unreadable, and the builds-per-frame list is complete.

## 2. Frame (`frames`, `frame_sizes`)
| Needed per size | Column | If missing |
|---|---|---|
| Stack, reach, head tube angle | `stack_mm`, `reach_mm`, `head_tube_angle_deg` | size cannot be calculated ("frame data missing"); get the table |
| Seat tube angle | `seat_tube_angle_deg` | saddle cannot be placed |
| Seat tube length | `seat_tube_length_mm` | saddle height not checked |
| Max spacers / spacers shipped | `max_spacer_height_mm`, `stock_spacer_mm` | leave empty (step 6) |
| Head tube length, wheelbase, chainstay, BB drop, effective stack/reach | own columns | optional; effective stack gives the stock-setup check |

- Per frame: `brand_id`, `model`, `model_year`, **`family`** (Aeroad, Endurace... one family for all years of a line; set it in the INSERT and in `DO UPDATE SET`), `category`, `type` (`aero`, `climber`, `all-round` or `endurance`; it drives the bike type filter, and a new value there simply appears as a choice), `source_url`. Check units and what each number is measured to.
- **Seat mast** (Trek Madone): one row per cap and size in `seat_masts` (rail height range, offset, `is_stock`), no seatpost.
- **`manufacturer_specs->>'not_calculated'`** = reason text: for a size that cannot be compared honestly (a front end the numbers don't describe, a missing value, a table value that looks like a misprint). The size stays out of the matches and the reason is shown. Never use it to hide an inconvenient result.
- A table value that looks wrong stays as published and is marked in `doubted_fields`; do not correct it.
- A one-piece cockpit without a published angle or height is **not** kept out of the matches: the defaults apply (step 6) and it stays in.
- **Done when:** every size has the three required numbers or a `not_calculated` reason; family set.

## 3. Builds (`factory_configurations`) — what ships
- **Stock lives only here**, one row per size and build: `stem_id` or `cockpit_id`, `handlebar_id` (bar), `cockpit_width_mm` (width the size ships with), `seatpost_id`, `is_reference` (the build shown as stock: **a size with two or more builds has exactly one**, `check_parts.py` enforces it; mark the build the frame's source page describes, and if that page is a lineup covering several builds take one build for the whole frame, the same for all sizes, and say why in the seed header; a size with one build needs no mark), `source_url`. One row per (size, `configuration_name`).
- **Every build of the frame**, not only the first page you read. A part that ships only on another build is still a stock part: load that build (a build row per size it exists on) rather than dropping the part. List each build and whether you read it.
- Per-size values come from the page's per-size line (stem length per size, width per size, offset by size range). "Stock" with no size behind it does not exist.
- A build with no seatpost (or no front end) needs a real reason in `notes` containing the word "no" ("seat mast", "page gives -5/+15 offset without saying which size"). "Not read" is not a reason: go and read it.
- **Done when:** every build × size row has front end, width where published, and post or a stated reason.

## 4. Parts sold (`stems`, `cockpits`, `handlebars`, `seatposts`)
- **Every length, width, angle and offset the brand sells** for the frames, not only stock ones: one row per length (stems, cockpits), per width (bars), per offset/length (posts). Angle, height, clamp: only where published, else empty. **Where a published height goes:** the part's own height (steerer top to the middle of the clamp) goes in `height_mm`. A published *clamp height* or *stack height* (Specialized, Giant) is stored as published in `manufacturer_specs` (`clamp_height_mm` / `stack_height_mm`, with the page line in the note) and `height_mm` stays empty: the app then uses clamp/2 + the headset cover. Do not copy a clamp height into `height_mm`, and do not store a bar clamp *diameter* under a height key.
- One-piece cockpit: `cockpits` row per length; `cockpit_widths` row per orderable width with `width_basis` `hoods` / `drops` only if the page says which (else NULL). Separate bars the brand sells go in `handlebars` (width, reach/drop where published) even when only a stem+bar combo is stocked.
- `sold_separately` TRUE only with a source (a shop is enough, basis noted); FALSE only with a line that says it is not sold on its own; **NULL = not known** (the normal state for parts from a build page alone); `part_code` = the brand's code (set it in the seed; the part_fields seed only derives it from the name for Canyon and Cervélo). Shape in `manufacturer_specs` (`"shape": "round"|"aero"`), never guessed from the name.
- **One part, one row.** The same part printed under two names (Merida lists a cockpit as "handlebar" and "stem") is one part: keep one name and store the other as alias, with the page lines that show it. Look-alike codes (SP095/SP0095) stay apart unless a source says they are one; explain it in `manufacturer_specs->'explained'`. Rows are unique on (brand, model, length, ...); reruns must not duplicate. **A part sold in several offsets carries the offset in its name** ("..., 15 mm offset"): the Components/Assumptions page edits a part by name, and two rows with one name collide when a value is undone (the test suite caught this).
- Width lists in part JSON are turned into `cockpit_widths` by `seed_part_fields.sql` (loaded last); put `sold_separately` and `width_*` keys there or insert directly.
- **Done when:** for each part family you can say "all N lengths/widths the page lists are in", with no unexplained gap inside a run of lengths.

## 5. Compatibility (`frame_component_fitments`)
Only `compatible` or `incompatible`; **no row = not known**. Every row has `basis` and `source_url`:
| basis | meaning |
|---|---|
| `brand_page` | brand page/FAQ/support line ties the part to this frame |
| `brand_spec` | the part ships on a build of this frame (`seed_fits_from_builds.sql` writes these from builds) |
| `spare_parts_list` | brand's spare-parts table |
| `shop` | a shop's compatibility line (also for "sold separately") |
| `person` | a person's confirmation (Juraj's word); say so |

- **Fits** needs a line tying that part to that frame. Inferred = not known (no row), reported. **Doesn't fit** needs a line that says so.
- Row level: size-level row beats frame-level row beats not known; a build of that size = stock (`bikefit/allowed.py`). Other lengths of a model that ships on a size are *not* assumed: give each length its own row or leave it not known.
- **Never carry an answer to a sibling model** (Endurace CF vs CF SLX, Caledonia vs Caledonia-5): each frame needs its own line.
- **Model-year rule (one rule):** if the brand shows the part is for the same frame generation (named generation, "from MYxx" that covers our frame, fork/frame code, a build page) it fits, with the generation in the note; otherwise not known.
- Limits go in the note (electronic shifting only, not with mechanical, max stem spacer, max post length) and, where the code reads it, in the frame's `manufacturer_specs`.
- **Before leaving a part "not known": read the FAQ/support pages** (Trek's Madone FAQ named the Blendr; Domane FAQ gave post offsets).
- **Done when:** each fit/doesn't-fit has basis + URL + exact line in the report. "Not known" has no row, so it has no note in the data: the report lists each one with the pages read.

## 6. Missing values — leave empty, defaults fill in
Never guess a value, and never choose a value so a bike matches. Defaults (Assumptions page, `rule_defaults`, `bikefit/settings.py`) apply only where the data is empty; a published, measured or separately estimated value wins:
| Missing | Default | Visible as |
|---|---|---|
| Spacers max / shipped | 30 mm for whichever is missing (shipped never above max) | "spacers" |
| Stem or cockpit angle | -6° | "angle" |
| Stem or cockpit height | 40 mm clamp/2 + 10 mm cover = 30 mm to the middle | "height" |
| Seatpost offset | 15 mm | "setback" |
| Seatpost length | 350 mm | "length" |
| Min insertion | 80 mm (max +100) | "insertion" |
| Seat tube length | none: saddle height not checked | note |
| Stack, reach, head tube angle | none: size not calculated | reason |
| Seat tube angle | none: no saddle placement | |
| Seat mast rail range | none: needs measuring | |
Optional refinement for a cockpit nobody publishes: fit angle and height from effective stack/reach on ≥3 sizes with different lengths (`tools/estimate_cockpit_geometry.py`, [cockpit-estimates](../../../docs/cockpit-estimates.md)), store under `manufacturer_specs->'estimated_fields'` with basis. Never fit from a rider's numbers.
A one-piece cockpit without a published angle or height uses the angle and height defaults like a stem and stays in the matches.
Consequence to know: a build with a seatpost whose offset or length is unpublished runs the saddle check with the defaults; a build with **no** post is not checked at all. Loading a post can therefore change which sizes match; look at the match diff (step 7) and report it.
**Done when:** every value that is not published is NULL, not a plug number.

## 7. Load and check
- Seed = rerunnable SQL file `seed/seed_<brand>_<model>_<year>.sql` (header: purpose, every source URL, assumptions; only manufacturer data). Parts added only if missing; a value with a `user_values` entry is never overwritten.
- Add it to `ORDER` in `scripts/load_seeds.py` (frames before the seeds that link to them; anything that must run after the generic fill-ins goes in `LAST`). It fails on an unlisted seed.
- Run on the live DB: `set -a; . ./.env; set +a; docker exec -i bike-fit-db psql -U $DB_USER -d $DB_NAME -X -v ON_ERROR_STOP=1 < seed/<file>.sql` — **twice** (second run must change nothing).
- `PYTHONPATH=. venv/bin/python scripts/check_parts.py` → 0 findings (fits have basis+source; builds have front end and post or a reason; no gaps in lengths; look-alike names explained).
- Full tests on the final state, in the background (~170 s): `DB_NAME=bike_fit_test venv/bin/python -m unittest discover -s tests -t .` (the test DB is built with `init_db.py` + `load_seeds.py`).
- Fresh build equal to live: create a scratch database, `init_db.py` + `load_seeds.py`, compare schema and data with live (order of aggregated lists may differ), drop it.
- A calculation with **made-up** numbers, never a rider's: 
  `PYTHONPATH=. venv/bin/python -c "from bikefit.db import get_connection as g; from bikefit.data import load_sizes; from bikefit.calc import Fitted, stock_check, evaluate; from bikefit.settings import Settings; s=[x for x in load_sizes(g()) if '<model>' in x.frame and x.size=='<size>'][0]; print(s.defaults_used, stock_check(s, Settings())); print(evaluate(s, Fitted(hx=480, hy=640, sx=0, sy=700), Settings()))"`
  Read `defaults_used` (which defaults this size relies on), the stock Hx/Hy, and whether the lengths, spacers and post you loaded show up.
- Before and after the load, compare the matches of the saved fits (a snapshot script run over `load_sizes` + `evaluate`) and list every size gained or lost, by bike and part, without fit numbers.
- Real rider names and fit numbers never go in files, tests, examples, commit messages or reports.
- **Done when:** all of the above pass on the final state (not an earlier one).

## 8. Self-review before reporting
Pick **at least five** loaded parts or answers, one per part type (stem, cockpit, bar, post) plus one fit. Re-open the saved source and read it as if someone else loaded it: right part, right frame, right generation, right length/width, right size mapping. When you find a mistake, **fix its cause everywhere** (same brand, same pattern), not the one row; add a check if it could recur.

## 9. Report
Per brand/frame: confirmed, corrected, added, removed, not known and why, pages read vs unreadable, inferred vs read. Long tables in a file under `docs/`. No fit numbers, no "whose fit matches". Commit locally with the Co-Authored-By line; **push only when asked**.

## Mistakes we made → the rule that prevents it
| Mistake | Rule |
|---|---|
| Only stock lengths loaded (Merida TEAM CW) | step 4: every length the brand sells |
| One width page taken for all widths (Syncros Creston) | step 1: one page per width/colour |
| A one-piece cockpit forgotten (Roval Rapide) | step 1/4: read every part page; cockpits are their own table |
| Look-alike names mixed up (SP095/SP0095) | step 4: compare by page, explain in the part |
| One part under two names (TEAM SL 1P / TEAM ONE-PIECE) | step 4: one row, alias, page lines |
| Another build not read (Reacto Pro) | steps 1 and 3: list every build, mark read |
| "Stock" with no size behind it | step 3: stock only as a build row per size |
| Answer carried to a sibling model (Endurace CF, Caledonia / Caledonia-5) | step 5: own line per frame |
| "Not known" though the FAQ had it (Madone Blendr) | steps 1 and 5: read FAQ/support pages first |
| "Not read" accepted as a reason | step 3: check_parts rejects it |
| Different year rules for different brands | step 5: one model-year rule |
