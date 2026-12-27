# Parts review: DRAFT for the coordinator (not for Juraj yet)

No rider numbers or names in this file. Two local commits on `web-app`, nothing pushed. The live database was migrated after a backup
(`private/bike_fit-before-live-migration-20261227-142236.dump`).

## 1. Overview per brand (status after this pass)

| Brand | Structure fixed | Pages read in full by me | Data changed | Still open |
|---|---|---|---|---|
| Canyon | yes | CP0018, CP0049, ST0035 product pages (page text) | CP0018 +70/+130, CP0049 new (70-140, 5 frames), ST0035 +50/+60, sold separately | CP0048 re-read, SP095 vs SP0094, fork years, PACE drops, SP106-01 |
| Cervélo | yes | bar/stem swap page (page text) | HB18/HB19 +130/140/150, widths per length stored | ST36, SP19/27/33/34 pages; Caledonia vs Caledonia-5 |
| Trek, Cannondale, Bianchi, Giant, Merida, Specialized, Scott/Syncros, Van Rysel, Cube | yes (shared) | none yet in this pass | none | everything in round 2 below |

## 2. Structure changes (all frames, all brands)

1. Stock lives only in factory builds. The 43 frame-level "stock" rows with no size shipping them became "fits"; the "ships on" note is kept, basis `brand_spec`.
2. "optional" and "compatible" meant the same: merged. "unknown" rows deleted (not known = no row). The table only takes fits / does not fit, each with a basis (brand_page, brand_spec, spare_parts_list, shop, person).
3. `sold_separately`, `part_code` are real columns; widths are a table (`cockpit_widths`); parts are unique by the fields that tell them apart (name mix-ups like SP095/SP0095 now fail on insert).
4. One module (`bikefit/allowed.py`) answers "which parts may go on this size" for the fit page, Compatibility page and pop-up. Size answer beats frame answer whatever the row order; the build shown first is the one marked as reference.
5. The old "family rule" (every length of any model shipping on any size) is gone; the same parts are now explicit rows with a source (`seed_fits_from_builds.sql`).
6. `schema.sql` matches the live database; a fresh database built from schema + seeds is identical to the live one (compared tables, constraints, indexes and data).

Before/after on the live database, with the three saved fits (204 sizes): allowed-part sets identical, stock parts identical, match flags identical (110 = 110). Only the "best part" shown on ties between equal lengths differs (now sorted by length, model, kind). After the new parts loaded: 114 matches, the 4 new matches come from the added lengths/parts (Canyon, Cervélo).
Tests: 127 of 127 pass on a fresh test database (11 new for the rules).

## 3. Pages I read myself (full page text) and what they say

### Cervélo https://www.cervelo.com/en-eu/pages/bar-stem
- S5: HB19, 80 mm only in 36/40; 90-140 in 36/40 and 38/42 (140 also 40/44); 100-130 also 40/44; 150 only 38/42. Top / bottom widths in cm, as printed.
- R5 and "Soloist & Caledonia-5": HB18 with the same width pairs, 80-150.
- Loaded: HB18 and HB19 at 130, 140, 150 mm; width pairs kept per length (`swap_page_widths_top_bottom_cm`). Fits: HB18 to R5 and Soloist, HB19 to S5 (basis brand_page).
- Not decided by the page: it is a free one-time swap for buyers of a new bike, so "sold separately" stays empty. "Top/bottom" not assigned to hoods/drops.
- Not linked: HB18 to our Caledonia (ships with an ST36 stem; the page names "Caledonia-5").

### Canyon
- CP0018 T-Bar (9102301): "stem lengths from 70 to 130 mm in precise 10 mm increments"; drops S for 70-90, L for 100-130; "Not interchangeable with CP0048"; compatibility by model: Aeroad, Endurace, Inflite, Ultimate (no years). DB had 80-120 -> added 70, 130. No new link made (model-level list without years; Ultimate CFR 2023 link stays).
- CP0049 PACE Pro T-Bar (9102380), new: lengths 70-140, 195 g, "Compatible forks: FK0137-02 (Aeroad), FK0146-01 (Ultimate), FK0149-01 (Endurace)", "Not interchangeable with CP0018"; model list Aeroad, Endurace, Grail, Inflite, Ultimate. Linked to the five 2026 frames (Aeroad CFR, Ultimate CFR, Endurace CF/SLX/CFR); years not on the page.
- ST0035 (9102034): selector 50-120 mm (detail line says 50-100: the page contradicts itself; I followed the selector), angle +/- 10 degrees, 31.8 clamp. DB had 70-120 -> added 50, 60. Compatibility list does not render on the page.

## 4. Inferred, not read (stays "not known" or flagged)
- Everything in the table row "none yet in this pass" in section 1: earlier findings for those brands came from fetch summaries and are NOT yet re-verified by page text.
- ST0035 fits for the new 50/60 lengths ride on the existing "ships on Endurace CF" link plus the part page; the page itself shows no frame list.
- CP0049 on the 2026 frames: page names the models and fork codes, not the model year.

## 5. Needs verifying next (round 2 list)
Trek (Aero RSL claim, Blendr +7, Comp Riser), Cannondale (SystemBar size mapping as factory configs, Vision Trimax), Bianchi Velomann bar, Giant Variant post and Contact SLR bar, Merida (1501 vs 1740 and recheck of the Reacto "SL 1P" rows, TEAM SL II / EXPERT SL posts, bars), Specialized (Rapide stem rows rest on a shop, Alpinist, stems, posts), Scott/Syncros, Van Rysel, Cube (Litening posts), Canyon (CP0048 re-read, SP095 vs SP0094 from the bike page, PACE drops, SP106-01), Cervélo ST36/SP posts. Handlebars on the Compatibility page and pop-up are not done yet.

## 6. Needs you
Nothing from Juraj. For the coordinator: confirm that a model-level compatibility list without years (Canyon CP0018) should stay "not known" for 2026 frames, as I did.


---
## Update 2 (after the coordinator's notes)

Answers changed (all with sources read in page text; matches 114 -> 111, the three drops are Canyon Endurace CF sizes M and L on fit 11/12/28, because CP0048/CP0049 are now "not known" there):
- Canyon CP0018: "doesn't fit" (basis brand_page, 7 lengths each) on Aeroad CFR, Ultimate CFR, Endurace CF SLX and Endurace CFR 2026 (the fork takes the PACE T-Bar; both Canyon pages say "not interchangeable with CP0018"). CP0048 and CP0049: "doesn't fit" on Ultimate CFR 2023 (ships with CP0018).
- Canyon Endurace CF 2026: CP0048 (16 rows removed) and CP0049: not known. Canyon's Endurace page says "PACE Bar on Endurace CFR and CF SLX"; the CF is not named, and FK0149-01 is only "(Endurace)". I could not find a spare-parts page that ties a fork code to the CF.
- Merida TEAM SL 1P on Reacto: removed (5 rows). The Reacto One spare parts show a "TEAM SL 1P cockpit 2022" tab whose size table says "see separate table" (absent); accessory 1501 (read in full: 90-130 mm x 400/420/440 mm, 15 variants) names no frame or year. Nothing shows 1501 is that cockpit. TEAM CW 1P 2027 (380/400/420 x 90-140) confirmed on the same page; widths now stored.
- Trek: Aero RSL page says "Compatible with Madone Gen 8, Checkmate SLR and Checkpoint SL Gen 3 (requires additional parts)" (my earlier note that the page states no compatibility came from a fetch summary and was wrong). Domane SLR 9 Gen 5 (Dura-Ace Di2) ships the Aero RSL integrated bar/stem (page read): fits stays. Widths in the DB match the page (hood/drop pairs 350/380, 370/400, 390/420, 410/440). Blendr page: -7 deg 60-130, +7 deg 60-100: +7 rows added.
- Specialized Alpinist stem: page lists 70-130 (rise 6, 12, 17); the 60 mm row had no source: removed. Rapide stem: the product page found by search returns 404, so those rows still rest on a shop page (basis shop) and are not verified by me.
- Giant: Variant Seatpost for 2024+ TCR added (-5 and +15 offset, 375 mm, minimum insertion 80 mm; "Compatible with model year 2024 and on TCR frames"), linked to TCR Advanced Pro 2027.
- Cannondale: LAB71 page (read in full) gives SystemBar Road 90x340 (44-52), 100x360 (54-56), 110x380 (58-61): loaded as one build per size with the bar width.
- Bianchi: Oltre Comp page: Velomann Aero Compact bar (reach 74, drop 116, 31.8 clamp; 400 on 47-53, 420 on 55-59) loaded as a handlebar and set in the Comp builds.

The 43 old stock rows: checked so far where noted above (Merida CW/SL, Trek Aero RSL x2, Cervélo HB, Cannondale SystemBar, Bianchi Velomann bar). Not yet rechecked from the page: Giant Contact SL/SLR stems, Specialized Alpinist cockpit/Rapide cockpit/Tarmac builds, Scott/Syncros, Van Rysel, Cube, Bianchi Oltre Race and Specialissima, Merida Scultura, Trek Domane Gen 5 seatpost.
Tests: 127 tests; after the data changes the three affected test files pass (41); a full run is still to be repeated at the end.

---
## Update 3

Cervélo (shop pages read in full: LVR Cycles 13812 and 13813, quoting "Cervélo data"):
- HB18: R5 (SN166 generation), Soloist (SN161), Caledonia-5 from model year 2027; "Not compatible with the S5: the S5 uses the HB19 cockpit". HB19: S5 (SN170); "Not compatible with the R5, Soloist or Caledonia-5". Our R5, Soloist and S5 are the 2027 models; our Caledonia is not the Caledonia-5 (it ships with an ST36 stem), so no link. Added "doesn't fit" (basis shop): HB18 on S5, HB19 on R5 and Soloist (24 rows).
- Sold separately: yes for both (shop, basis shop). Widths: the shop says the first figure is the width at the hoods and the second at the drops: 36/40, 38/42, 40/44 cm per length as Cervélo's own page lists. Stored as hoods and drops widths per length (this needed a schema change: a width may be both a hoods and a drops width of one cockpit, so the key is now width + basis).
- Generation caveat: the shop names generations (SN166 etc.); our 2027 pages do not state the generation code. I assumed the current 2027 R5/Soloist/S5 are those.

Scott Addict RC (Ultimate page, Technology and Geometry tabs, read): bar "Syncros IC-R100-SL, Carbon combo", stem length 80/90/100/110/110/120/120 (matches DB), bar width 360/380/380/400/400/400/420 by size XXS to XXL: stored on the builds. Not stated: whether the width is hoods or drops. The separate Syncros product pages (lengths sold separately) were not read.

Handlebars: the Compatibility page and pop-up now cover separate handlebars (size = width), with stock from builds and fits / doesn't fit like other parts. Currently loaded handlebars: Canyon HB0076 (4 widths), Bianchi Velomann Aero Compact (400/420). Not yet loaded: Trek Bontrager Comp/Pro Riser, Giant Contact bars, Merida EXPERT bars, Cannondale Vision, Specialized.

Cube: the page opens in the browser pane. The Litening Aero page says (Slovak, my translation) the frame has "full compatibility with all CUBE one-piece cockpits" and uses the IC Aero cockpit; the spec table needs more interaction and the cockpit lengths were not re-read. I did not load anything from that sentence (it names no part or length). Van Rysel (Decathlon, 403) not opened.

Checks: schema and data of a fresh database (schema + seeds) are identical to the live database; 128 tests pass.

Open (not done in this pass): Giant Contact stems recheck, Specialized cockpit and Tarmac builds recheck, Syncros separate parts, Van Rysel, Cube lengths, Oltre Race / Specialissima, Merida Scultura and bars, Trek Domane seatpost and bars, docs (docs/data.md, README setup, load-brand skill text still describe the old stock/optional vocabulary).

---
## Update 4

- Cervélo generations confirmed on Cervélo's own collection pages (page source read): R5 "2026 PRESENT SN166" (and "The R5 uses the HB18 one-piece cockpit"), S5 "2026 PRESENT SN170", Soloist "SN161". The shop's generation codes match; notes on the 24 shop rows say so. The shop lines used: HB18 "not compatible with the S5", HB19 "Not compatible with the R5, Soloist or Caledonia-5" (both name the frames, so "doesn't fit" stands).
- Cube: Litening Aero stock parts per size were already loaded (cockpit "IC Aero Cockpit System" and Litening C:68X Aero seatpost on the build page, https://www.cube.eu/sk-sk/cube-litening-aero-c-68x-race-carbon-n-chrome/1133300); the page gives no cockpit lengths or widths, so none added. New part: CUBE Seatpost Litening Aero 0 mm Setback (accessory 12996), 380/430 mm, page says "Compatible with CUBE Litening Aero starting from MY27". Not linked to our 2026 Litening Aero (year mismatch, and the page does not say it is the stock post): "not known". A 25 mm setback post was not found on the shop.
- Van Rysel: decathlon.ie product page opens but shows only drivetrain/wheel features and a size selector in the page text; no stem/bar/post lines. Specifications tab not reachable in text. Left unverified.
- Giant: TCR Advanced Pro 2027 bike pages read (0 Di2, 1 Di2, 0 AXS, Dura-Ace): Contact SLR / SL bar, Contact SL AeroLight -10°, Variant seatpost -5/+15 as already loaded; AXS and Dura-Ace pages give per-size stem lengths 80/90/100/110/110/120 (matches DB) and bar widths 370/390 (centre-centre cm figure) / 420/440 (outer). Stem pages: SL AeroLight and SLR AeroLight -10°, spec line 70-140 mm (body text says 80-140: contradiction, spec line kept). Both now sold separately. New: Contact SL AeroLight +15° (75/85/95/105 mm), sold separately, no frame named, no fit. Zero Degree stem page names "Advanced Pro & Advanced SL MY25+ TCR" but lists no lengths: not loaded.
- Checks: 128 tests pass; fresh build equals live.

---
## Update 5 (final pass)

Pages read this pass (page text, browser pane) and what came of them:

| Brand | Page | Result |
|---|---|---|
| Cervélo | cervelo.com collection pages R5 / S5 / Soloist (source) | generations SN166 / SN170 / SN161 confirmed; R5 page: "uses the HB18 one-piece cockpit". shop.cervelo.com did not open (not readable). |
| Cube | Litening Aero C:68X Race build page; accessory 12996 | stock "IC Aero Cockpit System", no lengths/widths on the page; 0 mm Litening Aero post (380/430 mm, "Compatible with CUBE Litening Aero starting from MY27") added as sold separately, fit not known for our 2026 frame; 25 mm post not found. |
| Van Rysel | decathlon.ie EDR CF page | opens, no stem/bar/post lines in text; stays unverified. |
| Giant | TCR Advanced Pro 2027 (0 Di2, 1 Di2, 0 AXS, Dura-Ace); Contact SL/SLR AeroLight, +15°, Zero Degree stems; Contact SLR handlebar 2025 | stem lengths per size match; stems sold separately; +15° stem added (75/85/95/105); Zero Degree stem lists no lengths (not loaded); Contact SLR bar added (drop widths 360-440, hoods 340-410), sold separately, bike page widths S 420, M-XL 440 (bike page pairing 420/370 does not match the bar page pairs: noted); XL TCR build (stem 120) added; bar fit linked to the TCR. Stem page text says 80-140 but spec line says 70-140: spec line kept. |
| Specialized | Roval Alpinist Cockpit II, Roval Rapide Cockpit; Tarmac SL9 Expert, Allez Comp, Aethos 2 Expert, Roubaix SL8 Comp | cockpit lengths and per-length widths match the size pickers exactly; widths are hoods (c-c) per the spec table. Stem lengths per size match on all four builds. Added the bars each build ships (Tarmac Expert Shallow Drop, Allez Shallow Drop 6061, Aethos Alpinist Carbon, Roubaix Hover Comp) with widths per size. |
| Bianchi | Oltre Race; Specialissima RC | Oltre Race stems and posts match; bar (Velomann Aero Compact 400/420/440) added for sizes the page names (47, 53, 55, 59, 61; not 44, 50, 57). Specialissima RC: cockpit lengths and posts match; widths 380/380/380/400/400/420 added. |
| Merida | Scultura 10K, Team, 6000 spec tables | stem lengths match; bar widths per size on the builds; 6000 alloy bar added; posts (TEAM SL II, EXPERT SL, 27.2, 0 mm setback) added without a length (page gives none). 10K bar is "TEAM SL 1P" with stem "TEAM ONE-PIECE" on this page. |
| Trek | Domane SL 5 Gen 5 | stem lengths and seatpost match; Comp Riser alloy bar (36/38/40/42 cm, reach 70, rise 20) added. Pro Riser / Aero RSL bar sizes per bike not read from a per-size table. |
| Scott / Syncros | Syncros IC-R100-SL product page; Creston iC SL Aero page | IC-R100-SL: 80-120 mm in 360/380/400/420 widths, -11°, "Compatible: SCOTT Addict RC MY25, SCOTT Addict MY26" -> widths for all lengths added, sold separately, fits Addict RC 2026 (brand_page). Creston iC SL Aero (Foil) page: 70-110 mm at 380, "Compatible: SCOTT Foil MY23" (our Foil is RC 2026): 70 mm not loaded, no fit linked. Our Foil 120 mm cockpit comes from the Foil RC Pro bike page. |

Match changes on the saved fits (no fit numbers), 110 -> 111 matches over 204 sizes:
- Lost: Canyon Endurace CF 2026 sizes M and L (the CP0048 is no longer a "fits" there; the page ties the PACE bar to Endurace CFR and CF SLX only).
- Gained: Cervélo R5, S5 and Soloist size 58 (the HB18 / HB19 130 to 150 mm lengths now count), and Soloist size 56.
Parts that changed per frame: Aeroad / Ultimate 2026 / Endurace CF SLX and CFR gain the CP0049 PACE Pro; Ultimate 2023 gains CP0018 70 and 130; Endurace CF gets ST0035 50 and 60 and loses CP0048; Cervélo gains 130/140/150; Merida Reacto loses TEAM SL 1P; Specialized Aethos 2 loses Alpinist 60; Giant TCR gains the Variant post and the XL build.

Still unread or not knowable: Van Rysel (Decathlon page text lacks the parts); Cervélo shop pages; Syncros Creston iC SL other widths; Specialized Alpinist 12°/17° signs, Rapide stem page (404); Trek Pro Riser / Aero RSL per-size bars; Giant Zero Degree stem lengths; Merida accessory-1501 vs 1740 frame link; Giant TCR XS; anything the manufacturer does not publish (clamp heights, many angles).
Checks: fresh build equals live; 128 tests pass; docs (README, docs/data.md, load-brand skill) now describe builds / fits / basis and `load_seeds.py`.

## Update 6 (round 3 corrections)

Full per-row tables: `docs/parts-review-stock-recheck.md` (Part A: the stock-derived and family-rule rows with answer, basis, source and the note kept; Part B: every build per frame with the page it was read from).

- **Cervélo Caledonia.** The brand's Caledonia page says it "supports both fully-integrated setups (with ST31/32 and HB18) and our standard semi-external routing", so HB18 fits the Caledonia (basis brand_page, every length sold). ST31/ST32 are named without lengths, shop.cervelo.com did not open and LVR has no listing: not loaded. The stock stem ST36 is shown in the page's spec data. LVR's page lists the SP19 post with 0 and 15 mm heads and "Max stem spacer height 62 mm (including bearing top cap)"; the 62 mm is stored on the frame.
- **Syncros Creston iC SL Aero.** One page per width read (360 Sprint 80-130, 380 70-110, 400 80-130, 420 90-130, 440 110-140); lengths 70, 130, 140 added, widths per length stored, sold separately. Fits the Foil RC with the generation rule below.
- **Merida Reacto.** All nine builds read on merida-bikes.com (10K 5925, Team 5926, One 5927, Pro 5928, 9000 5929, 8000 5930, 7000 5931, 6000 5933, 5000 5934). Merida prints a one-piece cockpit twice: a "handlebar" line with the widths and a "handlebar stem" line with the lengths. TEAM SL 1P INTEGRATED (handlebar) = TEAM ONE-PIECE INTEGRATED (stem), TEAM CW 1P = TEAM CW AERO, Vision Metron 5D ACR EVO on both lines. The spare-parts list calls the part "H-BAR STEM ... TEAM CW 1P cockpit <width> / <length>", which confirms one part. The rows keep the stem-line name with the handlebar-line name as alias. Widths on every Reacto build: 380 (3XS-S), 400 (M, L), 420 (XL); the 5000 has an alloy bar "MERIDA EXPERT CW" and the 2-piece stem. Every Reacto build lists the S-FLEX aero post 0 mm setback; it is now set on all of them. The accessory "TEAM SL 1P COCKPIT Road" (1501, 400/420/440 x 90-130) has other widths and lengths and no Reacto statement: a separate part, not known for the Reacto. Accessory 1740 could not be found (all candidate URLs 404).
- **Trek Blendr on the Madone SL.** Trek's part page names no frame; a shop named only the Domane 2023. The stock stem per Madone size came from bikeinsights (third party); Trek's own Madone Gen 8 build page (SLR 9) lists the Aero RSL integrated bar/stem, not the Blendr. So the stock rows stay but are marked third-party, and the nine "another length / the +7 version fits" rows were deleted: "not known". The +7 part stays without a frame link. Trek Aero RSL widths per size were read from the Madone SLR 9 page (XS 35 cm hoods / 38 drops, S 37/40, M 39/42, ML-L 39/42, XL 41/44). Bontrager Pro Riser per-size widths: the Domane Gen 5 page is the only one reachable and shows only the Comp Riser (36/38/40/42 cm); the Pro Riser builds switch inside the page without their own URL, so no widths loaded.
- **One model-year rule.** If the brand's page shows the same frame generation (named generation, "from MY..", a build page or fork/frame code of that generation) the part fits and the generation is in the note; otherwise not known. Applied: Syncros Addict RC (MY25/MY26) fits, Syncros Foil (MY23 generation, Foil RC 2026 ships the cockpit) fits, Cube 0 mm post (from MY27, Cube's build 1133300 carries 2027 documents) fits, Giant "model year 2024 and on" fits, Canyon "all Ultimate from MY23" fits, Canyon CP0049 listed by fork code per model (no years stated) kept with that note.
- **Database check.** `scripts/check_parts.py` (also `tests/test_parts_data.py`): every fits / doesn't-fit has basis and source; every build has a front end and a seatpost or a note why; no gap larger than 10 mm (20 mm for bars) in a run of lengths without a note; no two parts of a brand with nearly the same name without a note. It found 67 things the first time: 66 were builds whose seatpost was never read or set (Reacto: set from the pages; others noted "not read"), plus the Roval Rapide 75/90 step (Specialized lists only those lengths) and Canyon SP095 / SP0095 (two codes, no source says they are one part; noted).
- **Overview now includes Cannondale:** SystemBar Road per-size builds from the LAB71 page (90x340 for 44-52, 100x360 for 54-56, 110x380 for 58-61), C1 Conceal stem; Vision Trimax not read.

## Update 7 (round 4)

- **Trek Madone Gen 8 FAQ** (https://www.trekbikes.com/us/en_US/FAQ/madone-gen8/): "RCS Pro: For use with the current RCS Pro Blendr stem (included with Madone SL Gen 8)"; the RSL Aero bar/stem is "available aftermarket for Madone SL complete bikes, Madone SL/SLR framesets" and is not compatible with mechanical shifting. So the Blendr (all lengths, both angles; the FAQ names the model, not lengths) fits the Madone SL, basis brand_page; the Aero RSL fits it, sold separately, with the mechanical-shifting limit in the note. Per-size stock lengths stay third-party.
- **Trek Domane Gen 5 FAQ** (https://www.trekbikes.com/us/en_US/FAQ/domane-carbon-gen5/): 27.2 round post, one length (330 mm), offsets 5 and 25 mm that "translate to 0mm and 20mm" on this generation; maximum post length 400 mm in every size; Aero RSL bar/stem can be used. Both posts loaded and linked; the calculation uses the setback on the frame (0 and 20 mm), because that is what moves the saddle. The SL 5 build page's "8 mm offset" post is a different number from Trek's FAQ; the stock build keeps it.
- **Seatposts on builds.** Cannondale LAB71: C1 Aero 40 Carbon V2, 365 mm, 0 mm (44-54), 15 mm (56-61). Scott: Addict RC Ultimate/Pro = SP-R100-SL, RC 20/30 = SP-R101-CF, Foil RC Pro and 20 = Duncan SL Aero CFT. The Syncros Duncan SL D-Shape posts (20 and 5 mm offset, 400 mm) list "Addict RC, Addict Gravel, Addict eRIDE" with no model year: loaded as parts, fit not known. Giant TCR: "Giant Variant, composite, -5/+15mm offset" without which size gets which, so no single post per build. Madone: seat mast. `check_parts.py` now rejects "not read" as a reason.
- **Merida accessory 1740** (TEAM SL 1P COCKPIT Road): 90/100/110 x 380/400/420, drop 125, reach 75; same name and widths as the Scultura's "TEAM SL 1P", so TEAM ONE-PIECE 90-110 is sold separately; 120 is not on the page. Reacto "INTEGRATED" not shown to be the same part.
- **FAQ / support pages as a source type** is now a step in the load-brand skill and docs/data.md. Cervélo's FAQ page was read: nothing on stems or bars (ST31/ST32 lengths remain unknown). Other brands' FAQ pages were not all swept in this round.
