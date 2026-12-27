-- File: seed/seed_cannondale_systembar_builds_2026.sql
-- Purpose: The SuperSix EVO LAB71 page (page text read in full in a browser,
--   https://www.cannondale.com/en-eu/bikes/road/race/supersix-evo/supersix-evo-lab71-smu) lists the bar per size:
--   "Cannondale SystemBar Road ... 90x340mm (44-52cm), 100x360mm (54-56cm), 110x380mm (58-61cm)".
--   Loads that as one factory build per size (the SystemBar length and bar width) and the bar width of each length.
--   The page does not say what the 340/360/380 mm measures (hoods or drops), so the basis stays empty.
-- Rerunnable. Load after seed_cannondale_cockpits_2026.sql.

BEGIN;

INSERT INTO cockpit_widths (cockpit_id, width_mm, width_basis, source_url)
SELECT c.id, v.width_mm, NULL, 'https://www.cannondale.com/en-eu/bikes/road/race/supersix-evo/supersix-evo-lab71-smu'
FROM cockpits c JOIN brands b ON b.id = c.brand_id AND b.name = 'Cannondale'
JOIN (VALUES (90.0, 340), (100.0, 360), (110.0, 380)) AS v(length_mm, width_mm) ON v.length_mm = c.length_mm
WHERE c.model = 'SystemBar Road'
ON CONFLICT (cockpit_id, width_mm, width_basis) DO NOTHING;

INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, cockpit_id, source_url, last_verified_at, verified, notes, manufacturer_specs, cockpit_width_mm, is_reference)
SELECT fs.id, 'Stock - Cannondale SystemBar Road (SuperSix EVO LAB71)', 'CANN-LAB71', c.id,
       'https://www.cannondale.com/en-eu/bikes/road/race/supersix-evo/supersix-evo-lab71-smu', NOW(), FALSE,
       'SystemBar length x width per size as the LAB71 page lists it (90x340 for 44-52, 100x360 for 54-56, 110x380 for 58-61).', '{}'::jsonb, v.width_mm, FALSE
FROM frames f JOIN brands b ON b.id = f.brand_id AND b.name = 'Cannondale'
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('44', 90.0, 340), ('48', 90.0, 340), ('50', 90.0, 340), ('52', 90.0, 340), ('54', 100.0, 360), ('56', 100.0, 360), ('58', 110.0, 380), ('61', 110.0, 380)) AS v(size, length_mm, width_mm) ON v.size = fs.size
JOIN cockpits c ON c.brand_id = b.id AND c.model = 'SystemBar Road' AND c.length_mm = v.length_mm
WHERE f.model = 'SuperSix EVO Gen 5' AND f.model_year = 2026
  AND NOT EXISTS (SELECT 1 FROM factory_configurations x WHERE x.frame_size_id = fs.id AND x.configuration_name = 'Stock - Cannondale SystemBar Road (SuperSix EVO LAB71)');

COMMIT;
