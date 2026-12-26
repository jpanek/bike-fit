-- File: seed_cube_litening_air_c68x_2026.sql
-- Purpose: Load the Cube Litening Air C:68X: frame sizes, the stem/cockpit lengths and seatposts as listed per size, and the factory parts per size.
-- Loaded once for every trim that shares this geometry: Litening Air C:68X SLT (the one Air page read; other Air builds on the Litening page were not opened)
-- Sources (read on the brand's own pages on 26 December 2026):
--   * https://www.cube.eu/cube-litening-air-c-68x-slt-beamfibre-n-black/1134910
--     (geometry table, every size; the second table gives stem length, bar width and seatpost length per size)
-- NOT PUBLISHED, left empty (default rules on the Assumptions page apply where they exist):
--   * Seatpost offset, cockpit height, spacers, seatpost minimum insertion; the page names no model year (2026 is the current line).
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

INSERT INTO brands (name) VALUES ('Cube') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'Litening Air C:68X', 2026, 'Litening', 'road', 'race',
           'https://www.cube.eu/bikes/road/road-race/litening', NOW(), FALSE, '{"geometry_source": "cube.eu product pages, geometry and ''Equipment'' tables", "notes": "Only the SLT page of the Litening Air was read."}'::jsonb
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
        ('50', 514, 389, 72.2, 75, 440, 107, 527, 981, 410, 72),
        ('52', 524, 389, 72.5, 74.2, 460, 117, 537, 981, 410, 72),
        ('54', 542, 390, 73, 73.5, 480, 137, 550, 984, 410, 69),
        ('56', 563, 398, 73.5, 73.5, 500, 157, 565, 995, 410, 69),
        ('58', 580, 403, 73.5, 73, 520, 177, 580, 1005, 410, 67),
        ('60', 594, 405, 73.5, 72.5, 540, 192, 592, 1011, 410, 67)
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
       'https://www.cube.eu/bikes/road/road-race/litening', NOW(), FALSE,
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

-- cockpit CUBE Litening Air cockpit system: one row per length.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'CUBE Litening Air cockpit system', v.length_mm, -10, NULL, 'https://www.cube.eu/cube-litening-air-c-68x-slt-beamfibre-n-black/1134910', NOW(), FALSE,
       '{"note": "Integrated ''Cockpit System''. Length per size from the ''Stem length'' row; angle -10 degrees as the table says. Height not published: default rule applies."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (90.0, '{"one_piece": true}'::jsonb), (100.0, '{"one_piece": true}'::jsonb), (110.0, '{"one_piece": true}'::jsonb), (120.0, '{"one_piece": true}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Cube'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = 'CUBE Litening Air cockpit system' AND s.length_mm = v.length_mm);

-- seatpost CUBE Litening Air C:68X seatpost: one row per length. Minimum insertion not published unless stated (default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'CUBE Litening Air C:68X seatpost', NULL, v.length_mm, NULL, 'https://www.cube.eu/cube-litening-air-c-68x-slt-beamfibre-n-black/1134910', NOW(), FALSE, '{"note": "Length per size from the ''Length seat post'' row (350 mm sizes 50-54, 400 mm sizes 56-60). Offset and shape not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (350.0), (400.0)) AS v(length_mm)
WHERE b.name = 'Cube'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'CUBE Litening Air C:68X seatpost' AND s.length_mm IS NOT DISTINCT FROM v.length_mm);

-- factory configuration "Stock - SLT cockpit" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, cockpit_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - SLT cockpit', 'CUBE-AIR-SLT', pt.id, sp.id, 'https://www.cube.eu/cube-litening-air-c-68x-slt-beamfibre-n-black/1134910', NOW(), FALSE, 'Cockpit lengths of the Litening Air SLT page.',
       jsonb_build_object('cockpit_model', pt.model, 'cockpit_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('50', 90.0, 350::double precision, 'CUBE Litening Air C:68X seatpost'), ('52', 90.0, 350::double precision, 'CUBE Litening Air C:68X seatpost'), ('54', 100.0, 350::double precision, 'CUBE Litening Air C:68X seatpost'), ('56', 100.0, 400::double precision, 'CUBE Litening Air C:68X seatpost'), ('58', 110.0, 400::double precision, 'CUBE Litening Air C:68X seatpost'), ('60', 120.0, 400::double precision, 'CUBE Litening Air C:68X seatpost')) AS v(size, part_length_mm, post_length_mm, post_model) ON v.size = fs.size
JOIN cockpits pt ON pt.brand_id = b.id AND pt.model = 'CUBE Litening Air cockpit system' AND pt.length_mm = v.part_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = v.post_model AND sp.length_mm IS NOT DISTINCT FROM v.post_length_mm
WHERE b.name = 'Cube' AND f.model = 'Litening Air C:68X' AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    cockpit_id = EXCLUDED.cockpit_id, seatpost_id = EXCLUDED.seatpost_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.cockpit_id, 'stock', 'Ships with this size (Stock - SLT cockpit).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Cube' AND f.model = 'Litening Air C:68X' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - SLT cockpit' AND fc.cockpit_id IS NOT NULL
ON CONFLICT (frame_size_id, cockpit_id) WHERE frame_size_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

INSERT INTO frame_component_fitments (frame_size_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.seatpost_id, 'stock', 'Ships with this size (Stock - SLT cockpit).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Cube' AND f.model = 'Litening Air C:68X' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - SLT cockpit' AND fc.seatpost_id IS NOT NULL
ON CONFLICT (frame_size_id, seatpost_id) WHERE frame_size_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- compatibility: Cube Litening Air C:68X 2026 <- CUBE Litening Air cockpit system: stock
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Litening Air C:68X SLT (the only Air page read).', 'https://www.cube.eu/cube-litening-air-c-68x-slt-beamfibre-n-black/1134910', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Cube'
JOIN cockpits p ON p.model = 'CUBE Litening Air cockpit system'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Cube'
WHERE f.model = 'Litening Air C:68X' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Cube Litening Air C:68X 2026 <- CUBE Litening Air C:68X seatpost: stock
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Litening Air C:68X SLT.', 'https://www.cube.eu/cube-litening-air-c-68x-slt-beamfibre-n-black/1134910', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Cube'
JOIN seatposts p ON p.model = 'CUBE Litening Air C:68X seatpost'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Cube'
WHERE f.model = 'Litening Air C:68X' AND f.model_year = 2026
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

COMMIT;
