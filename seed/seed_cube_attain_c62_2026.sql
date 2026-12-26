-- File: seed_cube_attain_c62_2026.sql
-- Purpose: Load the Cube Attain C:62: frame sizes, the stem/cockpit lengths and seatposts as listed per size, and the factory parts per size.
-- Loaded once for every trim that shares this geometry: Attain C:62 SLT, SLX and Race (SLT and Race pages read: identical geometry tables; stem lengths differ by trim)
-- Sources (read on the brand's own pages on 26 December 2026):
--   * https://www.cube.eu/cube-attain-c-62-slt-carbon-n-white/1131900
--   * https://www.cube.eu/cube-attain-c-62-race-carbon-n-coalchrome/1131300
--     (geometry table, every size; the second table gives stem length, bar width and seatpost length per size)
-- NOT PUBLISHED, left empty (default rules on the Assumptions page apply where they exist):
--   * Seatpost offset, stem height, spacers, seatpost minimum insertion; the page names no model year (2026 is the current line).
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

INSERT INTO brands (name) VALUES ('Cube') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'Attain C:62', 2026, 'Attain', 'road', 'endurance',
           'https://www.cube.eu/bikes/road/road-race/attain', NOW(), FALSE, '{"geometry_source": "cube.eu product pages, geometry and ''Equipment'' tables", "notes": "Attain C:62 SLX was not opened (only SLT and Race)."}'::jsonb
    FROM brands b WHERE b.name = 'Cube'
    ON CONFLICT (brand_id, model, model_year) DO UPDATE SET
        family = EXCLUDED.family, category = EXCLUDED.category, type = EXCLUDED.type,
        source_url = EXCLUDED.source_url, manufacturer_specs = EXCLUDED.manufacturer_specs
    RETURNING id
),
size_data (size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg, seat_tube_length_mm,
           head_tube_length_mm, effective_top_tube_mm, wheelbase_mm, chainstay_length_mm,
           bottom_bracket_drop_mm) AS (
    VALUES
        ('47', 525, 365, 70.6, 74.6, 410, 120, 510, 991, 420, 74),
        ('50', 538, 369, 71.1, 74.6, 440, 130, 517, 994, 420, 74),
        ('53', 561, 376, 72, 74, 470, 152, 537, 1000, 420, 74),
        ('56', 591, 385, 72.5, 73.5, 500, 182, 560, 1014, 420, 74),
        ('58', 610, 388, 72.5, 73, 520, 202, 575, 1023, 420, 74),
        ('60', 629, 392, 72.5, 72.5, 540, 222, 590, 1033, 420, 74),
        ('62', 648, 391, 72.5, 72.5, 560, 242, 595, 1038, 420, 74)
),
nc (size, reason) AS (VALUES ('', ''))
INSERT INTO frame_sizes (frame_id, size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg,
                         seat_tube_length_mm, head_tube_length_mm, effective_top_tube_mm, wheelbase_mm,
                         chainstay_length_mm, bottom_bracket_drop_mm,
                         source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, s.size, s.stack_mm::double precision, s.reach_mm::double precision, s.head_tube_angle_deg::double precision,
       s.seat_tube_angle_deg::double precision, s.seat_tube_length_mm::double precision, s.head_tube_length_mm::double precision,
       s.effective_top_tube_mm::double precision, s.wheelbase_mm::double precision, s.chainstay_length_mm::double precision,
       s.bottom_bracket_drop_mm::double precision,
       'https://www.cube.eu/bikes/road/road-race/attain', NOW(), FALSE,
       '{}'::jsonb
         || COALESCE((SELECT jsonb_build_object('not_calculated', nc.reason) FROM nc WHERE nc.size = s.size), '{}'::jsonb)
FROM frame_row f CROSS JOIN size_data s
ON CONFLICT (frame_id, size) DO UPDATE SET
    stack_mm = EXCLUDED.stack_mm, reach_mm = EXCLUDED.reach_mm,
    head_tube_angle_deg = EXCLUDED.head_tube_angle_deg, seat_tube_angle_deg = EXCLUDED.seat_tube_angle_deg,
    seat_tube_length_mm = EXCLUDED.seat_tube_length_mm, head_tube_length_mm = EXCLUDED.head_tube_length_mm,
    effective_top_tube_mm = EXCLUDED.effective_top_tube_mm, wheelbase_mm = EXCLUDED.wheelbase_mm,
    chainstay_length_mm = EXCLUDED.chainstay_length_mm, bottom_bracket_drop_mm = EXCLUDED.bottom_bracket_drop_mm,
    source_url = EXCLUDED.source_url,
    manufacturer_specs = EXCLUDED.manufacturer_specs ||
        (SELECT COALESCE(jsonb_object_agg(k, v), '{}'::jsonb)
         FROM jsonb_each(frame_sizes.manufacturer_specs) AS t(k, v) WHERE k = 'user_values');

-- stem CUBE CIS stem: one row per length.
INSERT INTO stems (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'CUBE CIS stem', v.length_mm, -6, NULL, 'https://www.cube.eu/cube-attain-c-62-slt-carbon-n-white/1131900', NOW(), FALSE,
       '{"note": "CUBE CIS stem, +/- 6 degrees, -6 degrees as the ''Angle stem'' row says; length per size from the ''Stem length'' row. Height not published: default rule applies."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (70.0, '{}'::jsonb), (80.0, '{}'::jsonb), (90.0, '{}'::jsonb), (100.0, '{}'::jsonb), (110.0, '{}'::jsonb), (120.0, '{}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Cube'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'CUBE CIS stem' AND s.length_mm = v.length_mm);

-- seatpost CUBE Attain 27.2 mm seatpost: one row per length. Minimum insertion not published unless stated (default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'CUBE Attain 27.2 mm seatpost', NULL, v.length_mm, 27.2, 'https://www.cube.eu/cube-attain-c-62-slt-carbon-n-white/1131900', NOW(), FALSE, '{"shape": "round", "note": "Length per size from the ''Length seat post'' row (350 mm sizes 47-56, 400 mm sizes 58-62), diameter 27.2 mm. Offset not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (350.0), (400.0)) AS v(length_mm)
WHERE b.name = 'Cube'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'CUBE Attain 27.2 mm seatpost' AND s.length_mm IS NOT DISTINCT FROM v.length_mm);

-- factory configuration "Stock - SLT stem" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, stem_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - SLT stem', 'CUBE-ATC-SLT', pt.id, sp.id, 'https://www.cube.eu/cube-attain-c-62-slt-carbon-n-white/1131900', NOW(), FALSE, 'Stem lengths of the Attain C:62 SLT page.',
       jsonb_build_object('stem_model', pt.model, 'stem_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('47', 80.0, 350::double precision, 'CUBE Attain 27.2 mm seatpost'), ('50', 90.0, 350::double precision, 'CUBE Attain 27.2 mm seatpost'), ('53', 90.0, 350::double precision, 'CUBE Attain 27.2 mm seatpost'), ('56', 100.0, 350::double precision, 'CUBE Attain 27.2 mm seatpost'), ('58', 100.0, 400::double precision, 'CUBE Attain 27.2 mm seatpost'), ('60', 110.0, 400::double precision, 'CUBE Attain 27.2 mm seatpost'), ('62', 120.0, 400::double precision, 'CUBE Attain 27.2 mm seatpost')) AS v(size, part_length_mm, post_length_mm, post_model) ON v.size = fs.size
JOIN stems pt ON pt.brand_id = b.id AND pt.model = 'CUBE CIS stem' AND pt.length_mm = v.part_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = v.post_model AND sp.length_mm IS NOT DISTINCT FROM v.post_length_mm
WHERE b.name = 'Cube' AND f.model = 'Attain C:62' AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    stem_id = EXCLUDED.stem_id, seatpost_id = EXCLUDED.seatpost_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.stem_id, 'stock', 'Ships with this size (Stock - SLT stem).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Cube' AND f.model = 'Attain C:62' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - SLT stem' AND fc.stem_id IS NOT NULL
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

INSERT INTO frame_component_fitments (frame_size_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.seatpost_id, 'stock', 'Ships with this size (Stock - SLT stem).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Cube' AND f.model = 'Attain C:62' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - SLT stem' AND fc.seatpost_id IS NOT NULL
ON CONFLICT (frame_size_id, seatpost_id) WHERE frame_size_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- factory configuration "Stock - Race stem" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, stem_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Race stem', 'CUBE-ATC-RACE', pt.id, sp.id, 'https://www.cube.eu/cube-attain-c-62-race-carbon-n-coalchrome/1131300', NOW(), FALSE, 'Stem lengths of the Attain C:62 Race page.',
       jsonb_build_object('stem_model', pt.model, 'stem_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('47', 70.0, 350::double precision, 'CUBE Attain 27.2 mm seatpost'), ('50', 90.0, 350::double precision, 'CUBE Attain 27.2 mm seatpost'), ('53', 90.0, 350::double precision, 'CUBE Attain 27.2 mm seatpost'), ('56', 100.0, 350::double precision, 'CUBE Attain 27.2 mm seatpost'), ('58', 100.0, 400::double precision, 'CUBE Attain 27.2 mm seatpost'), ('60', 100.0, 400::double precision, 'CUBE Attain 27.2 mm seatpost'), ('62', 110.0, 400::double precision, 'CUBE Attain 27.2 mm seatpost')) AS v(size, part_length_mm, post_length_mm, post_model) ON v.size = fs.size
JOIN stems pt ON pt.brand_id = b.id AND pt.model = 'CUBE CIS stem' AND pt.length_mm = v.part_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = v.post_model AND sp.length_mm IS NOT DISTINCT FROM v.post_length_mm
WHERE b.name = 'Cube' AND f.model = 'Attain C:62' AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    stem_id = EXCLUDED.stem_id, seatpost_id = EXCLUDED.seatpost_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.stem_id, 'stock', 'Ships with this size (Stock - Race stem).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Cube' AND f.model = 'Attain C:62' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Race stem' AND fc.stem_id IS NOT NULL
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

INSERT INTO frame_component_fitments (frame_size_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.seatpost_id, 'stock', 'Ships with this size (Stock - Race stem).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Cube' AND f.model = 'Attain C:62' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Race stem' AND fc.seatpost_id IS NOT NULL
ON CONFLICT (frame_size_id, seatpost_id) WHERE frame_size_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- compatibility: Cube Attain C:62 2026 <- CUBE CIS stem: stock
INSERT INTO frame_component_fitments (frame_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Attain C:62 SLT and Race, 70-120 mm per size as the pages list.', 'https://www.cube.eu/cube-attain-c-62-slt-carbon-n-white/1131900', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Cube'
JOIN stems p ON p.model = 'CUBE CIS stem'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Cube'
WHERE f.model = 'Attain C:62' AND f.model_year = 2026
ON CONFLICT (frame_id, stem_id) WHERE frame_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Cube Attain C:62 2026 <- CUBE Attain 27.2 mm seatpost: stock
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Attain C:62 SLT and Race.', 'https://www.cube.eu/cube-attain-c-62-slt-carbon-n-white/1131900', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Cube'
JOIN seatposts p ON p.model = 'CUBE Attain 27.2 mm seatpost'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Cube'
WHERE f.model = 'Attain C:62' AND f.model_year = 2026
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

COMMIT;
