-- File: seed_specialized_cockpits_and_stems_2026.sql
-- Purpose: Add the other cockpits and stem lengths Specialized sells for the Tarmac SL9 and the Aethos 2,
--          with their compatibility entries (ships with / sold separately).
-- Sources (Specialized's own pages, read 26 December 2026): Roval Rapide Cockpit (given by Juraj), Roval Alpinist
--          Cockpit II, Roval Alpinist Stem; the Aethos 2 trim pages say which cockpit each trim ships with.
--          Roval Rapide Stem: Specialized's own page returns 404, so 70/120/130 mm come from two shops.
-- NOT PUBLISHED: height of the cockpits and stems (default rule: half the clamp plus the cover); per-size
--          cockpit length on the S-Works bikes (only the lengths and bar widths on sale are loaded).
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

-- cockpit Roval Rapide Cockpit: one row per length.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Roval Rapide Cockpit', v.length_mm, -6, NULL, 'https://www.specialized.com/us/en/roval-rapide-cockpit/p/218323?color=352960-218323', NOW(), FALSE,
       '{"clamp_height_mm": 40, "steerer": "1-1/8\"", "flare_deg": 4, "reach_mm": 75, "drop_mm": 127, "note": "One-piece carbon cockpit. Stem angle -6 degrees and steer clamp height 40 mm as published; the part''s own height is not published, so the default rule applies. Lengths 75-135 mm depend on bar width (the sizes listed on the page)."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (75.0, '{"one_piece": true, "bar_widths_mm": [360, 380, 400]}'::jsonb), (90.0, '{"one_piece": true, "bar_widths_mm": [360, 380, 400, 420]}'::jsonb), (100.0, '{"one_piece": true, "bar_widths_mm": [360, 380, 400, 420]}'::jsonb), (110.0, '{"one_piece": true, "bar_widths_mm": [360, 380, 400, 420, 440]}'::jsonb), (115.0, '{"one_piece": true, "bar_widths_mm": [380]}'::jsonb), (120.0, '{"one_piece": true, "bar_widths_mm": [360, 380, 400, 420]}'::jsonb), (125.0, '{"one_piece": true, "bar_widths_mm": [440]}'::jsonb), (135.0, '{"one_piece": true, "bar_widths_mm": [360, 380, 400, 420]}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Specialized'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = 'Roval Rapide Cockpit' AND s.length_mm = v.length_mm);

-- cockpit Roval Alpinist Cockpit II: one row per length.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Roval Alpinist Cockpit II', v.length_mm, -6, NULL, 'https://www.specialized.com/us/en/roval-alpinist-cockpit-ii/p/1000256681?color=1000256686-1000256681', NOW(), FALSE,
       '{"clamp_height_mm": 40, "steerer": "1-1/8\"", "flare_deg": 4, "reach_mm": 75, "drop_mm": 125, "note": "One-piece carbon cockpit. Stem angle -6 degrees and steer clamp height 40 mm as published; the part''s own height is not published, so the default rule applies."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (80.0, '{"one_piece": true, "bar_widths_mm": [380]}'::jsonb), (90.0, '{"one_piece": true, "bar_widths_mm": [380, 400, 420]}'::jsonb), (100.0, '{"one_piece": true, "bar_widths_mm": [380, 400, 420]}'::jsonb), (110.0, '{"one_piece": true, "bar_widths_mm": [380, 400, 420, 440]}'::jsonb), (120.0, '{"one_piece": true, "bar_widths_mm": [400, 420, 440]}'::jsonb), (130.0, '{"one_piece": true, "bar_widths_mm": [400]}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Specialized'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = 'Roval Alpinist Cockpit II' AND s.length_mm = v.length_mm);

-- stem Roval Rapide stem: one row per length.
INSERT INTO stems (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Roval Rapide stem', v.length_mm, -6, NULL, 'https://steedcycles.com/products/roval-rapide-stem', NOW(), FALSE,
       '{"clamp_height_mm": 40, "note": "70, 120 and 130 mm are sold separately at -6 degrees; read from two shops (Performance Bike, Steed Cycles), because Specialized''s own Roval Rapide Stem page is not available (404). Clamp height 40 mm as both shops state."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (70.0, '{"sold_separately_only": true}'::jsonb), (120.0, '{"sold_separately_only": true}'::jsonb), (130.0, '{"sold_separately_only": true}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Specialized'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'Roval Rapide stem' AND s.length_mm = v.length_mm);

-- stem Roval Alpinist stem: one row per length.
INSERT INTO stems (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Roval Alpinist stem', v.length_mm, -6, NULL, 'https://www.specialized.com/us/en/roval-alpinist-stem/p/218335?color=352984-218335', NOW(), FALSE,
       '{"clamp_height_mm": 40, "clamp_diameter_mm": 31.8, "note": "Sold separately in 60 to 130 mm at 6 degrees (the page''s ''Alpinist Stem, 4 bolt, -6 degrees'' on the Aethos 2 Expert). The 12 and 17 degree versions the page also lists are not loaded: the page does not say whether they rise or drop."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (60.0, '{"sold_separately_only": true}'::jsonb), (70.0, '{"sold_separately_only": true}'::jsonb), (120.0, '{"sold_separately_only": true}'::jsonb), (130.0, '{"sold_separately_only": true}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Specialized'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'Roval Alpinist stem' AND s.length_mm = v.length_mm);

-- compatibility: Specialized Tarmac SL9 2026 <- Roval Rapide Cockpit: stock
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the S-Works Tarmac SL9 (one-piece Roval Rapide Cockpit); also sold separately in 75-135 mm.', 'https://www.specialized.com/us/en/roval-rapide-cockpit/p/218323?color=352960-218323', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Specialized'
JOIN cockpits p ON p.model = 'Roval Rapide Cockpit'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Specialized'
WHERE f.model = 'Tarmac SL9' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Specialized Tarmac SL9 2026 <- Roval Rapide stem: optional
INSERT INTO frame_component_fitments (frame_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'optional', 'Separate Roval Rapide stem: 80-110 mm ship on the lower trims, 70, 120 and 130 mm are sold separately.', 'https://steedcycles.com/products/roval-rapide-stem', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Specialized'
JOIN stems p ON p.model = 'Roval Rapide stem'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Specialized'
WHERE f.model = 'Tarmac SL9' AND f.model_year = 2026
ON CONFLICT (frame_id, stem_id) WHERE frame_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Specialized Aethos 2 2026 <- Roval Alpinist Cockpit II: stock
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the S-Works and Pro Aethos 2 (Roval Alpinist Integrated Cockpit II); also sold separately in 80-130 mm.', 'https://www.specialized.com/us/en/roval-alpinist-cockpit-ii/p/1000256681?color=1000256686-1000256681', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Specialized'
JOIN cockpits p ON p.model = 'Roval Alpinist Cockpit II'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Specialized'
WHERE f.model = 'Aethos 2' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Specialized Aethos 2 2026 <- Roval Alpinist stem: optional
INSERT INTO frame_component_fitments (frame_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'optional', 'Separate Roval Alpinist alloy stem (ships on the Aethos 2 Expert); sold separately in 60-130 mm.', 'https://www.specialized.com/us/en/roval-alpinist-stem/p/218335?color=352984-218335', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Specialized'
JOIN stems p ON p.model = 'Roval Alpinist stem'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Specialized'
WHERE f.model = 'Aethos 2' AND f.model_year = 2026
ON CONFLICT (frame_id, stem_id) WHERE frame_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

COMMIT;
