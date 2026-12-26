-- File: seed_cannondale_cockpits_2026.sql
-- Purpose: Add the Cannondale SystemBar Road one-piece cockpit that ships on the SuperSix EVO LAB71, and compatibility entries.
-- Source: the SuperSix EVO LAB71 page on cannondale.com/en-eu (read 26 December 2026).
-- NOT PUBLISHED: SystemBar angle, height and bar widths.
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

-- cockpit SystemBar Road: one row per length.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'SystemBar Road', v.length_mm, NULL, NULL, 'https://www.cannondale.com/en-eu/bikes/road/race/supersix-evo/supersix-evo-lab71-smu', NOW(), FALSE,
       '{"note": "One-piece SystemBar Road bar/stem on the SuperSix EVO LAB71 (90, 100, 110 mm as the page lists). Angle and height not published: default rules apply."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (90.0, '{"one_piece": true}'::jsonb), (100.0, '{"one_piece": true}'::jsonb), (110.0, '{"one_piece": true}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Cannondale'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = 'SystemBar Road' AND s.length_mm = v.length_mm);

-- compatibility: Cannondale SuperSix EVO Gen 5 2026 <- SystemBar Road: stock
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the SuperSix EVO LAB71.', 'https://www.cannondale.com/en-eu/bikes/road/race/supersix-evo/supersix-evo-lab71-smu', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Cannondale'
JOIN cockpits p ON p.model = 'SystemBar Road'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Cannondale'
WHERE f.model = 'SuperSix EVO Gen 5' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Cannondale SuperSix EVO Gen 5 2026 <- C1 Conceal stem: stock
INSERT INTO frame_component_fitments (frame_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the SuperSix EVO trims with a separate stem.', 'https://www.cannondale.com/en-eu/bikes/road/race/supersix-evo/supersix-evo-lab71-smu', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Cannondale'
JOIN stems p ON p.model = 'C1 Conceal stem'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Cannondale'
WHERE f.model = 'SuperSix EVO Gen 5' AND f.model_year = 2026
ON CONFLICT (frame_id, stem_id) WHERE frame_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

COMMIT;
