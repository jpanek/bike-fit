-- File: seed/seed_cervelo_bar_stem_swap_2027.sql
-- Purpose: Cervélo's One-Piece Bar/Stem Swap page lists the HB18 (R5, Soloist, Caledonia-5) and HB19 (S5) bars from 80 to 150 mm with their
--          widths. The first loading stopped at 120 mm (the lengths on the stock builds). Adds 130, 140 and 150 mm and the width pairs
--          (top / bottom, cm, as the page prints them) for every length.
-- Source: https://www.cervelo.com/en-eu/pages/bar-stem (page text read in full in a browser).
-- Not decided by the page: the page is a swap programme for buyers of a new bike (one free swap within 60 days), so whether the bars are
--          sold separately is not known and sold_separately stays empty. "Top" and "bottom" are kept as printed, not assigned to hoods/drops.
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

COMMIT;
