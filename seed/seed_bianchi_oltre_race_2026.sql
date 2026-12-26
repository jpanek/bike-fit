-- File: seed_bianchi_oltre_race_2026.sql
-- Purpose: Load the Bianchi Oltre Race: frame sizes, the cockpits/stems and seatposts listed per size, and the factory parts per size.
-- Loaded once for every trim that shares this geometry: Oltre Race (aluminium; two pages read: identical geometry tables)
-- Sources (read on the brand's own pages on 26 December 2026):
--   * https://bianchi.com/products/oltre-race-2
--   * https://bianchi.com/products/oltre-race-3
--     (geometry table and drawing legend; 'Cockpit/Stem', 'Handlebar' and 'Seatpost' lines of the spec)
-- NOT PUBLISHED, left empty (default rules on the Assumptions page apply where they exist):
--   * Stem height, seatpost offset (the head is adjustable and reversible by +/-35 mm), spacers, minimum insertion; the page names no model year (2026 is the current line).
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

INSERT INTO brands (name) VALUES ('Bianchi') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'Oltre Race', 2026, 'Oltre', 'road', 'aero',
           'https://bianchi.com/products/oltre-race-2', NOW(), FALSE, '{"geometry_source": "bianchi.com product page, geometry table (columns A seat tube, B1 top tube, C chainstay, D BB drop, E head tube, G seat angle, G1 head angle, X reach, Y stack, WB; letters read on the page''s drawing)", "notes": "Aluminium Oltre Race; a different frame from the carbon Oltre."}'::jsonb
    FROM brands b WHERE b.name = 'Bianchi'
    ON CONFLICT (brand_id, model, model_year) DO UPDATE SET
        family = EXCLUDED.family, category = EXCLUDED.category, type = EXCLUDED.type,
        source_url = EXCLUDED.source_url, manufacturer_specs = EXCLUDED.manufacturer_specs
    RETURNING id
),
size_data (size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg, seat_tube_length_mm,
           head_tube_length_mm, effective_top_tube_mm, wheelbase_mm, chainstay_length_mm,
           bottom_bracket_drop_mm) AS (
    VALUES
        ('44', 481, 376, 70.5, 75, 420, 95, 505, 977, 410, 58),
        ('47', 490, 379, 70.5, 74.5, 440, 105, 515, 982, 410, 58),
        ('50', 499, 387, 71.5, 74.5, 470, 110, 525, 983, 410, 58),
        ('53', 525, 385, 72, 74, 500, 125, 535, 984, 410, 68),
        ('55', 541, 390, 72.5, 73.5, 520, 140, 550, 988, 410, 68),
        ('57', 557, 395, 73, 73.5, 540, 155, 560, 994, 410, 68),
        ('59', 576, 397, 73, 73, 560, 175, 575, 1006, 412, 68),
        ('61', 595, 398, 73, 72.5, 580, 195, 585, 1012, 414, 68)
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
       'https://bianchi.com/products/oltre-race-2', NOW(), FALSE,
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

-- stem Velomann alloy 6061 stem (Oltre Race): one row per length.
INSERT INTO stems (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Velomann alloy 6061 stem (Oltre Race)', v.length_mm, -7, NULL, 'https://bianchi.com/products/oltre-race-2', NOW(), FALSE,
       '{"note": "Alloy stem; length per size from the page. Height not published: default rule applies."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (80.0, '{}'::jsonb), (90.0, '{}'::jsonb), (100.0, '{}'::jsonb), (110.0, '{}'::jsonb), (120.0, '{}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Bianchi'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'Velomann alloy 6061 stem (Oltre Race)' AND s.length_mm = v.length_mm);

-- seatpost Velomann aero seatpost, adjustable +/-35 mm: one row per length. Minimum insertion not published unless stated (default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Velomann aero seatpost, adjustable +/-35 mm', NULL, v.length_mm, NULL, 'https://bianchi.com/products/oltre-race-2', NOW(), FALSE, '{"shape": "aero", "note": "Aero seatpost; length per size from the page. Minimum insertion not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (250.0), (300.0), (350.0)) AS v(length_mm)
WHERE b.name = 'Bianchi'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'Velomann aero seatpost, adjustable +/-35 mm' AND s.length_mm IS NOT DISTINCT FROM v.length_mm);

-- factory configuration "Stock - Velomann alloy 6061 stem (Oltre Race)" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, stem_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Velomann alloy 6061 stem (Oltre Race)', 'BI-OLTR-STEM', pt.id, sp.id, 'https://bianchi.com/products/oltre-race-2', NOW(), FALSE, 'Stem length per size (the Oltre Race).',
       jsonb_build_object('stem_model', pt.model, 'stem_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('44', 80.0, 250::double precision, 'Velomann aero seatpost, adjustable +/-35 mm'), ('47', 90.0, 300::double precision, 'Velomann aero seatpost, adjustable +/-35 mm'), ('50', 90.0, 300::double precision, 'Velomann aero seatpost, adjustable +/-35 mm'), ('53', 100.0, 350::double precision, 'Velomann aero seatpost, adjustable +/-35 mm'), ('55', 110.0, 350::double precision, 'Velomann aero seatpost, adjustable +/-35 mm'), ('57', 110.0, 350::double precision, 'Velomann aero seatpost, adjustable +/-35 mm'), ('59', 120.0, 350::double precision, 'Velomann aero seatpost, adjustable +/-35 mm'), ('61', 120.0, 350::double precision, 'Velomann aero seatpost, adjustable +/-35 mm')) AS v(size, part_length_mm, post_length_mm, post_model) ON v.size = fs.size
JOIN stems pt ON pt.brand_id = b.id AND pt.model = 'Velomann alloy 6061 stem (Oltre Race)' AND pt.length_mm = v.part_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = v.post_model AND sp.length_mm IS NOT DISTINCT FROM v.post_length_mm
WHERE b.name = 'Bianchi' AND f.model = 'Oltre Race' AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    stem_id = EXCLUDED.stem_id, seatpost_id = EXCLUDED.seatpost_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.stem_id, 'stock', 'Ships with this size (Stock - Velomann alloy 6061 stem (Oltre Race)).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Bianchi' AND f.model = 'Oltre Race' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Velomann alloy 6061 stem (Oltre Race)' AND fc.stem_id IS NOT NULL
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

INSERT INTO frame_component_fitments (frame_size_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.seatpost_id, 'stock', 'Ships with this size (Stock - Velomann alloy 6061 stem (Oltre Race)).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Bianchi' AND f.model = 'Oltre Race' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Velomann alloy 6061 stem (Oltre Race)' AND fc.seatpost_id IS NOT NULL
ON CONFLICT (frame_size_id, seatpost_id) WHERE frame_size_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- compatibility: Bianchi Oltre Race 2026 <- Velomann alloy 6061 stem (Oltre Race): stock
INSERT INTO frame_component_fitments (frame_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Oltre Race.', 'https://bianchi.com/products/oltre-race-2', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Bianchi'
JOIN stems p ON p.model = 'Velomann alloy 6061 stem (Oltre Race)'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Bianchi'
WHERE f.model = 'Oltre Race' AND f.model_year = 2026
ON CONFLICT (frame_id, stem_id) WHERE frame_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Bianchi Oltre Race 2026 <- Velomann aero seatpost, adjustable +/-35 mm: stock
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships with the sizes that list it on the page ([250, 300, 350] mm).', 'https://bianchi.com/products/oltre-race-2', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Bianchi'
JOIN seatposts p ON p.model = 'Velomann aero seatpost, adjustable +/-35 mm'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Bianchi'
WHERE f.model = 'Oltre Race' AND f.model_year = 2026
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

COMMIT;
