-- File: seed/seed_cervelo_bar_stem_swap_2027.sql
-- Purpose: Cervélo's One-Piece Bar/Stem Swap page lists the HB18 (R5, Soloist, Caledonia-5) and HB19 (S5) bars from 80 to 150 mm with their
--          widths. The first loading stopped at 120 mm (the lengths on the stock builds). Adds 130, 140 and 150 mm and the width pairs
--          (top / bottom, cm, as the page prints them) for every length.
-- Source: https://www.cervelo.com/en-eu/pages/bar-stem (page text read in full in a browser).
-- Not decided by the page: the page is a swap programme for buyers of a new bike (one free swap within 60 days), so whether the bars are
--          sold separately is not known and sold_separately stays empty. "Top" and "bottom" are kept as printed in the swap_page key; the hoods/drops widths come from the shop pages.
-- The page says "Caledonia-5"; our Caledonia frame ships with an ST36 stem, so the HB18 is not linked to it here.
-- Rerunnable. Load after the four Cervélo frame seeds.

BEGIN;

INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, m.model, v.length_mm, NULL, NULL, 'https://www.cervelo.com/en-eu/pages/bar-stem', NOW(), FALSE,
       '{"one_piece": true, "note": "One-piece carbon bar/stem; Cervélo lists 80 to 150 mm on its bar/stem swap page. Angle and height not published: default rules apply."}'::jsonb
FROM brands b
CROSS JOIN (VALUES ('Cervélo HB18 carbon one-piece bar/stem'), ('Cervélo HB19 carbon one-piece bar/stem')) AS m(model)
CROSS JOIN (VALUES (130.0), (140.0), (150.0)) AS v(length_mm)
WHERE b.name = 'Cervélo'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = m.model AND s.length_mm = v.length_mm);

UPDATE cockpits c
SET manufacturer_specs = c.manufacturer_specs || jsonb_build_object('swap_page_widths_top_bottom_cm', v.widths,
        'swap_page_source', 'https://www.cervelo.com/en-eu/pages/bar-stem')
FROM brands b, (VALUES (80.0, '36/40'), (90.0, '36/40, 38/42'), (100.0, '36/40, 38/42, 40/44'), (110.0, '36/40, 38/42, 40/44'), (120.0, '36/40, 38/42, 40/44'), (130.0, '36/40, 38/42, 40/44'), (140.0, '36/40, 38/42, 40/44'), (150.0, '38/42')) AS v(length_mm, widths)
WHERE b.id = c.brand_id AND b.name = 'Cervélo' AND c.model = 'Cervélo HB18 carbon one-piece bar/stem' AND c.length_mm = v.length_mm;

UPDATE cockpits c
SET manufacturer_specs = c.manufacturer_specs || jsonb_build_object('swap_page_widths_top_bottom_cm', v.widths,
        'swap_page_source', 'https://www.cervelo.com/en-eu/pages/bar-stem')
FROM brands b, (VALUES (80.0, '36/40'), (90.0, '36/40, 38/42'), (100.0, '36/40, 38/42, 40/44'), (110.0, '36/40, 38/42, 40/44'), (120.0, '36/40, 38/42, 40/44'), (130.0, '36/40, 38/42, 40/44'), (140.0, '36/40, 38/42, 40/44'), (150.0, '38/42')) AS v(length_mm, widths)
WHERE b.id = c.brand_id AND b.name = 'Cervélo' AND c.model = 'Cervélo HB19 carbon one-piece bar/stem' AND c.length_mm = v.length_mm;

-- Cervélo HB18 carbon one-piece bar/stem: the page lists it for the R5 and the Soloist.
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, p.id, 'compatible', 'Listed for this frame on Cervélo''s bar/stem swap page (80 to 150 mm).', 'https://www.cervelo.com/en-eu/pages/bar-stem', NOW(), FALSE, '{}'::jsonb, 'brand_page'
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Cervélo'
JOIN cockpits p ON p.model = 'Cervélo HB18 carbon one-piece bar/stem' AND p.length_mm IN (130, 140, 150)
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Cervélo'
WHERE f.model IN ('R5', 'Soloist') AND f.model_year = 2027
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO NOTHING;

-- Cervélo HB19 carbon one-piece bar/stem: the page lists it for the S5.
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, p.id, 'compatible', 'Listed for this frame on Cervélo''s bar/stem swap page (80 to 150 mm).', 'https://www.cervelo.com/en-eu/pages/bar-stem', NOW(), FALSE, '{}'::jsonb, 'brand_page'
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Cervélo'
JOIN cockpits p ON p.model = 'Cervélo HB19 carbon one-piece bar/stem' AND p.length_mm IN (130, 140, 150)
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Cervélo'
WHERE f.model IN ('S5') AND f.model_year = 2027
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO NOTHING;

-- Hood and drop widths per length. Cervélo's page prints "top" and "bottom"; the LVR Cycles shop page for each bar (page text read in full) says
-- "the first is the width at the hoods, the second the width at the drops". The shop is the basis for the hoods/drops labels (the numbers are Cervélo's).
INSERT INTO cockpit_widths (cockpit_id, width_mm, width_basis, source_url)
SELECT c.id, x.width_mm, x.basis, m.shop
FROM cockpits c JOIN brands b ON b.id = c.brand_id AND b.name = 'Cervélo'
JOIN (VALUES ('Cervélo HB18 carbon one-piece bar/stem', 'https://www.lvr-cycles.com/en/handlebars-bar-tapes/13812-cervelo-hb18-one-piece-carbon-handlebar-stem-r5-soloist.html'),
             ('Cervélo HB19 carbon one-piece bar/stem', 'https://www.lvr-cycles.com/en/handlebars-bar-tapes/13813-cervelo-hb19-one-piece-carbon-handlebar-stem-s5.html')) AS m(model, shop) ON m.model = c.model
JOIN (VALUES (80.0, 360, 400), (90.0, 360, 400), (90.0, 380, 420), (100.0, 360, 400), (100.0, 380, 420), (100.0, 400, 440), (110.0, 360, 400), (110.0, 380, 420), (110.0, 400, 440), (120.0, 360, 400), (120.0, 380, 420), (120.0, 400, 440), (130.0, 360, 400), (130.0, 380, 420), (130.0, 400, 440), (140.0, 360, 400), (140.0, 380, 420), (140.0, 400, 440), (150.0, 380, 420)) AS v(length_mm, hoods_mm, drops_mm) ON v.length_mm = c.length_mm
CROSS JOIN LATERAL (VALUES (v.hoods_mm, 'hoods'), (v.drops_mm, 'drops')) AS x(width_mm, basis)
ON CONFLICT (cockpit_id, width_mm, width_basis) DO NOTHING;

-- Sold as a separate part: LVR Cycles lists both (HB18 13812, HB19 13813), basis shop.
UPDATE cockpits SET sold_separately = TRUE
WHERE model IN ('Cervélo HB18 carbon one-piece bar/stem', 'Cervélo HB19 carbon one-piece bar/stem')
  AND brand_id = (SELECT id FROM brands WHERE name = 'Cervélo');

-- Shop pages (quoting "Cervélo data"): HB18 = R5 (SN166 generation), Soloist (SN161), Caledonia-5 from model year 2027, "Not compatible with the S5: the S5
-- uses the HB19"; HB19 = S5 (SN170), "Not compatible with the R5, Soloist or Caledonia-5". Our Caledonia is not the Caledonia-5 (ST36 stem): untouched.
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, p.id, 'incompatible', x.note, x.url, NOW(), FALSE, '{}'::jsonb, 'shop'
FROM frames f JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Cervélo'
JOIN cockpits p ON p.brand_id = fb.id
JOIN (VALUES ('S5', 'Cervélo HB18 carbon one-piece bar/stem', 'Shop page (quoting Cervélo): "Not compatible with the S5: the S5 uses the HB19 cockpit".', 'https://www.lvr-cycles.com/en/handlebars-bar-tapes/13812-cervelo-hb18-one-piece-carbon-handlebar-stem-r5-soloist.html'),
             ('R5', 'Cervélo HB19 carbon one-piece bar/stem', 'Shop page (quoting Cervélo): "Not compatible with the R5, Soloist or Caledonia-5: they use the HB18 cockpit".', 'https://www.lvr-cycles.com/en/handlebars-bar-tapes/13813-cervelo-hb19-one-piece-carbon-handlebar-stem-s5.html'),
             ('Soloist', 'Cervélo HB19 carbon one-piece bar/stem', 'Shop page (quoting Cervélo): "Not compatible with the R5, Soloist or Caledonia-5: they use the HB18 cockpit".', 'https://www.lvr-cycles.com/en/handlebars-bar-tapes/13813-cervelo-hb19-one-piece-carbon-handlebar-stem-s5.html')) AS x(frame, model, note, url)
  ON x.frame = f.model AND x.model = p.model
WHERE f.model_year = 2027
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL DO NOTHING;

-- Generations, from Cervélo's own collection pages (https://www.cervelo.com/en-eu/collections/r5, /s5, /soloist, page source read): R5 "2026 PRESENT SN166",
-- S5 "2026 PRESENT SN170", Soloist "SN161"; the R5 page also says "The R5 uses the HB18 one-piece cockpit". These are the generations the shop names,
-- so the shop's "not compatible" lines apply to the frames we hold.
UPDATE frame_component_fitments x SET notes = x.notes || ' Generation checked on Cervélo''s collection page: R5 SN166, S5 SN170, Soloist SN161 (the generations the shop names).'
FROM frames f WHERE x.frame_id = f.id AND x.basis = 'shop' AND f.model IN ('R5', 'S5', 'Soloist')
  AND x.notes NOT LIKE '%Generation checked%';

COMMIT;
