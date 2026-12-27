# Parts review: stock build change and backlog

## Stock shown now (is_reference, `seed_stock_reference_2026.sql`)
Marked for every frame whose sizes have two or more builds: the build the frame's source page describes; where that page is a lineup, one build for the whole frame (same for all sizes). Frames where the stock shown changed (old build to new build):

| Frame | Old stock shown | New stock shown | Why |
|---|---|---|---|
| Scott Addict RC 2026 | Syncros ST-R100-AL stem (80-120) with SP-R101-CF post | Syncros IC-R100-SL carbon combo (80-120) with SP-R100-SL post | source is a lineup page; top build (Ultimate) used |
| Scott Foil RC 2026 | Syncros Foil 1.5 Aero stem (80-120) | Syncros Creston iC SL Aero carbon combo (80-120) | source is a lineup page; top build (Pro) used |
| Cube Attain C:62 2026 | CUBE CIS stem, SLT build lengths 80-120 | CUBE CIS stem, Race build lengths 70-110 | source is the lineup page; the Race build (1131300) |
| Cube Litening Aero C:68X 2026 | cockpit lengths of the SLT/SLX/Orbit/frameset build | cockpit lengths of the Race and Pro build (90-120; page 1133300 names it) | lineup page; build page names this build |
| Cannondale SuperSix EVO Gen 5 2026 | C1 Conceal stem 80-110 (EVO 4 spec) | SystemBar Road one-piece cockpit 90-110 (LAB71) | the frame's source page is the LAB71 page |

Unchanged (the first-loaded build was already the right one): Bianchi Oltre (Reparto Corse integrated handlebar), Merida Reacto (TEAM CW AERO), Merida Scultura (TEAM ONE-PIECE). `scripts/check_parts.py` now fails if a size with two or more builds does not have exactly one reference build.

## Backlog (not done, by decision)
- FAQ and support pages of the other brands (Specialized, Giant, Canyon, Cannondale, Scott, Bianchi, Cube, Merida, Van Rysel) to settle "not known" answers. Done so far: Trek Madone and Domane FAQs, Cervélo FAQ page.
- Cannondale gaps: `sold_separately` empty on every part; no handlebar rows; Vision Trimax not read; no fits other than those derived from the builds.
- Cervélo ST31/ST32 lengths (named on the Caledonia page, no lengths found).
- Trek Bontrager Pro Riser per-size widths (build pages have no URL per size); other Trek build lines (Madone SL 6/5, Domane SLR / SL 7 / SL 6).
- Van Rysel parts (the Decathlon page has no parts text); Bianchi Oltre Race bar widths for sizes 44/50/57.
- Syncros Duncan SL D-Shape posts: fit to the Addict RC 2026 not known (no model year on the page).
