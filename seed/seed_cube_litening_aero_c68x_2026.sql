-- File: seed_cube_litening_aero_c68x_2026.sql
-- Purpose: Load the Cube Litening Aero C:68X: frame sizes, the stem/cockpit lengths and seatposts as listed per size, and the factory parts per size.
-- Loaded once for every trim that shares this geometry: Litening Aero C:68X SLT, SLX, Orbit, Race, Pro and the framesets (six pages read: identical geometry tables; stem lengths differ by trim as the stock configurations show)
-- Sources (read on the brand's own pages on 26 December 2026):
--   * https://www.cube.eu/cube-litening-aero-c-68x-slt-slategrey-n-prizm/1133900
--   * https://www.cube.eu/cube-litening-aero-c-68x-slx-oceanfibre-n-prizm/1133600
--   * https://www.cube.eu/cube-litening-aero-c-68x-orbit-digitalcarbon-n-prizm/1133650
--   * https://www.cube.eu/cube-litening-aero-c-68x-race-carbon-n-chrome/1133300
--   * https://www.cube.eu/cube-litening-aero-c-68x-pro-chalky-n-black/1133200
--   * https://www.cube.eu/cube-litening-aero-c-68x-frameset-graphic-n-white/1133960
--     (geometry table, every size; the second table gives stem length, bar width and seatpost length per size)
-- NOT PUBLISHED, left empty (default rules on the Assumptions page apply where they exist):
--   * Seatpost offset, cockpit height, spacers, seatpost minimum insertion; the page names no model year (2026 is the current line).
--   * Size 52 is kept out of the matches: the table prints a head tube angle of 74.2 degrees for it (the same as its seat angle), which looks like a misprint (the Litening Air prints 72.5). Confirm with Cube before using it.
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

INSERT INTO brands (name) VALUES ('Cube') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'Litening Aero C:68X', 2026, 'Litening', 'road', 'aero',
           'https://www.cube.eu/bikes/road/road-race/litening', NOW(), FALSE, '{"geometry_source": "cube.eu product pages, geometry and ''Equipment'' tables", "notes": "Size 52: head tube angle printed as 74.2 (probably a misprint)."}'::jsonb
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
        ('50', 514, 389, 72.2, 75, 460, 110, 527, 981, 410, 72),
        ('52', 524, 389, 74.2, 74.2, 480, 120, 537, 981, 410, 72),
        ('54', 542, 389, 73, 73.5, 500, 140, 550, 984, 410, 69),
        ('56', 563, 398, 73.5, 73.5, 520, 160, 565, 995, 410, 69),
        ('58', 580, 403, 73.5, 73, 540, 180, 580, 1005, 410, 67),
        ('60', 594, 405, 73.5, 72.5, 560, 195, 592, 1011, 410, 67),
        ('62', 609, 412, 73.5, 72.5, 580, 210, 604, 1023, 410, 67)
),
nc (size, reason) AS (VALUES ('52', 'Cube''s table prints a head tube angle of 74.2 degrees for size 52 (equal to its seat angle; the Litening Air prints 72.5), which looks like a misprint. Not used until confirmed.'))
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

-- cockpit CUBE Litening Aero cockpit system: one row per length.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'CUBE Litening Aero cockpit system', v.length_mm, -10, NULL, 'https://www.cube.eu/cube-litening-aero-c-68x-race-carbon-n-chrome/1133300', NOW(), FALSE,
       '{"note": "Integrated ''Cockpit System'' (one piece, internal cable routing). Length per size and bar width from the ''Stem length'' / ''Handlebar width'' rows; angle -10 degrees as the table says. Height not published: default rule applies."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (90.0, '{"one_piece": true}'::jsonb), (100.0, '{"one_piece": true}'::jsonb), (110.0, '{"one_piece": true}'::jsonb), (120.0, '{"one_piece": true}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Cube'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = 'CUBE Litening Aero cockpit system' AND s.length_mm = v.length_mm);

-- seatpost CUBE Litening Aero C:68X aero seatpost: one row per length. Minimum insertion not published unless stated (default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'CUBE Litening Aero C:68X aero seatpost', NULL, v.length_mm, NULL, 'https://www.cube.eu/cube-litening-aero-c-68x-race-carbon-n-chrome/1133300', NOW(), FALSE, '{"shape": "aero", "note": "Length per size from the ''Length seat post'' row (380 mm sizes 50-58, 430 mm sizes 60-62). Offset not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (380.0), (430.0)) AS v(length_mm)
WHERE b.name = 'Cube'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'CUBE Litening Aero C:68X aero seatpost' AND s.length_mm IS NOT DISTINCT FROM v.length_mm);

-- factory configuration "Stock - SLT, SLX, Orbit and frameset cockpit" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, cockpit_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - SLT, SLX, Orbit and frameset cockpit', 'CUBE-LIT-SLT', pt.id, sp.id, 'https://www.cube.eu/cube-litening-aero-c-68x-race-carbon-n-chrome/1133300', NOW(), FALSE, 'Cockpit lengths of the SLT, SLX, Orbit and frameset pages.',
       jsonb_build_object('cockpit_model', pt.model, 'cockpit_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('50', 90.0, 380::double precision, 'CUBE Litening Aero C:68X aero seatpost'), ('52', 90.0, 380::double precision, 'CUBE Litening Aero C:68X aero seatpost'), ('54', 100.0, 380::double precision, 'CUBE Litening Aero C:68X aero seatpost'), ('56', 110.0, 380::double precision, 'CUBE Litening Aero C:68X aero seatpost'), ('58', 110.0, 380::double precision, 'CUBE Litening Aero C:68X aero seatpost'), ('60', 120.0, 430::double precision, 'CUBE Litening Aero C:68X aero seatpost'), ('62', 120.0, 430::double precision, 'CUBE Litening Aero C:68X aero seatpost')) AS v(size, part_length_mm, post_length_mm, post_model) ON v.size = fs.size
JOIN cockpits pt ON pt.brand_id = b.id AND pt.model = 'CUBE Litening Aero cockpit system' AND pt.length_mm = v.part_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = v.post_model AND sp.length_mm IS NOT DISTINCT FROM v.post_length_mm
WHERE b.name = 'Cube' AND f.model = 'Litening Aero C:68X' AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    cockpit_id = EXCLUDED.cockpit_id, seatpost_id = EXCLUDED.seatpost_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.cockpit_id, 'stock', 'Ships with this size (Stock - SLT, SLX, Orbit and frameset cockpit).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Cube' AND f.model = 'Litening Aero C:68X' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - SLT, SLX, Orbit and frameset cockpit' AND fc.cockpit_id IS NOT NULL
ON CONFLICT (frame_size_id, cockpit_id) WHERE frame_size_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

INSERT INTO frame_component_fitments (frame_size_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.seatpost_id, 'stock', 'Ships with this size (Stock - SLT, SLX, Orbit and frameset cockpit).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Cube' AND f.model = 'Litening Aero C:68X' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - SLT, SLX, Orbit and frameset cockpit' AND fc.seatpost_id IS NOT NULL
ON CONFLICT (frame_size_id, seatpost_id) WHERE frame_size_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- factory configuration "Stock - Race and Pro cockpit" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, cockpit_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Race and Pro cockpit', 'CUBE-LIT-RACE', pt.id, sp.id, 'https://www.cube.eu/cube-litening-aero-c-68x-race-carbon-n-chrome/1133300', NOW(), FALSE, 'Cockpit lengths of the Race and Pro pages (size 56 is 100 mm).',
       jsonb_build_object('cockpit_model', pt.model, 'cockpit_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('50', 90.0, 380::double precision, 'CUBE Litening Aero C:68X aero seatpost'), ('52', 90.0, 380::double precision, 'CUBE Litening Aero C:68X aero seatpost'), ('54', 100.0, 380::double precision, 'CUBE Litening Aero C:68X aero seatpost'), ('56', 100.0, 380::double precision, 'CUBE Litening Aero C:68X aero seatpost'), ('58', 110.0, 380::double precision, 'CUBE Litening Aero C:68X aero seatpost'), ('60', 120.0, 430::double precision, 'CUBE Litening Aero C:68X aero seatpost'), ('62', 120.0, 430::double precision, 'CUBE Litening Aero C:68X aero seatpost')) AS v(size, part_length_mm, post_length_mm, post_model) ON v.size = fs.size
JOIN cockpits pt ON pt.brand_id = b.id AND pt.model = 'CUBE Litening Aero cockpit system' AND pt.length_mm = v.part_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = v.post_model AND sp.length_mm IS NOT DISTINCT FROM v.post_length_mm
WHERE b.name = 'Cube' AND f.model = 'Litening Aero C:68X' AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    cockpit_id = EXCLUDED.cockpit_id, seatpost_id = EXCLUDED.seatpost_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.cockpit_id, 'stock', 'Ships with this size (Stock - Race and Pro cockpit).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Cube' AND f.model = 'Litening Aero C:68X' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Race and Pro cockpit' AND fc.cockpit_id IS NOT NULL
ON CONFLICT (frame_size_id, cockpit_id) WHERE frame_size_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

INSERT INTO frame_component_fitments (frame_size_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.seatpost_id, 'stock', 'Ships with this size (Stock - Race and Pro cockpit).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Cube' AND f.model = 'Litening Aero C:68X' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Race and Pro cockpit' AND fc.seatpost_id IS NOT NULL
ON CONFLICT (frame_size_id, seatpost_id) WHERE frame_size_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- compatibility: Cube Litening Aero C:68X 2026 <- CUBE Litening Aero cockpit system: stock
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on every Litening Aero C:68X (SLT, SLX, Orbit, Race, Pro, frameset); lengths 90-120 mm per size as the pages list.', 'https://www.cube.eu/cube-litening-aero-c-68x-race-carbon-n-chrome/1133300', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Cube'
JOIN cockpits p ON p.model = 'CUBE Litening Aero cockpit system'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Cube'
WHERE f.model = 'Litening Aero C:68X' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Cube Litening Aero C:68X 2026 <- CUBE Litening Aero C:68X aero seatpost: stock
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on every Litening Aero C:68X (380 mm, 430 mm on sizes 60 and 62).', 'https://www.cube.eu/cube-litening-aero-c-68x-race-carbon-n-chrome/1133300', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Cube'
JOIN seatposts p ON p.model = 'CUBE Litening Aero C:68X aero seatpost'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Cube'
WHERE f.model = 'Litening Aero C:68X' AND f.model_year = 2026
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

COMMIT;
