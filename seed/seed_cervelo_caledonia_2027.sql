-- File: seed_cervelo_caledonia_2027.sql
-- Purpose: Load the Cervélo Caledonia (2027): frame sizes, the ST36 alloy stem, the SP19 seatposts and the factory stem per size.
-- Loaded once for every trim that shares this geometry: Caledonia Force AXS, Rival AXS, 105 Di2 and 105 (one geometry table on the collection page)
-- Sources (read on the brand's own pages on 26 December 2026):
--   * https://www.cervelo.com/en-eu/collections/caledonia: the 'Sizing & Geometry' table and the product pages' spec (stem, seatpost, offset per size).
-- NOT PUBLISHED, left empty (default rules on the Assumptions page apply where they exist):
--   * Seatpost length, stem angle and height, spacers, seatpost minimum insertion.
-- Not loaded: Caledonia 5, a different frame with its own table.
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

INSERT INTO brands (name) VALUES ('Cervélo') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'Caledonia', 2027, 'Caledonia', 'road', 'endurance',
           'https://www.cervelo.com/en-eu/collections/caledonia', NOW(), FALSE, '{"geometry_source": "cervelo.com/en-eu collection page, ''Sizing & Geometry'' table", "notes": "Caledonia Force AXS, Rival AXS, 105 Di2 and 105 share this table. Caledonia 5 is a different frame and is not loaded."}'::jsonb
    FROM brands b WHERE b.name = 'Cervélo'
    ON CONFLICT (brand_id, model, model_year) DO UPDATE SET
        family = EXCLUDED.family, category = EXCLUDED.category, type = EXCLUDED.type,
        source_url = EXCLUDED.source_url, manufacturer_specs = EXCLUDED.manufacturer_specs
    RETURNING id
),
size_data (size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg, seat_tube_length_mm,
           head_tube_length_mm, effective_top_tube_mm, wheelbase_mm, chainstay_length_mm,
           bottom_bracket_drop_mm) AS (
    VALUES
        ('48', 505, 360, 70.5, 75, 447, 90, 502, 983, 415, 76.5),
        ('51', 530, 369, 71.5, 74, 496, 110, 522, 986, 415, 76.5),
        ('54', 555, 378, 72, 74, 530, 136, 543, 996, 415, 74),
        ('56', 580, 387, 72, 73, 554, 163, 565, 1013, 415, 74),
        ('58', 605, 396, 72, 73, 577, 192, 581, 1032, 415, 71.5),
        ('61', 630, 405, 72, 73, 601, 218, 598, 1049, 415, 71.5)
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
       'https://www.cervelo.com/en-eu/collections/caledonia', NOW(), FALSE,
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

-- stem Cervélo ST36 alloy stem: one row per length.
INSERT INTO stems (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Cervélo ST36 alloy stem', v.length_mm, NULL, NULL, 'https://www.cervelo.com/en-eu/collections/caledonia', NOW(), FALSE,
       '{"clamp_diameter_mm": 31.8, "note": "Alloy stem, 80 to 110 mm as the product pages list per size. Angle and height not published: default rules apply."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (80.0, '{}'::jsonb), (90.0, '{}'::jsonb), (100.0, '{}'::jsonb), (110.0, '{}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Cervélo'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'Cervélo ST36 alloy stem' AND s.length_mm = v.length_mm);

-- seatpost Cervélo SP19 carbon seatpost 27.2 mm, 0 mm offset: one row per length. Minimum insertion not published unless stated (default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Cervélo SP19 carbon seatpost 27.2 mm, 0 mm offset', 0, v.length_mm, 27.2, 'https://www.cervelo.com/en-eu/collections/caledonia', NOW(), FALSE, '{"shape": "round", "note": "Length not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (NULL::double precision)) AS v(length_mm)
WHERE b.name = 'Cervélo'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'Cervélo SP19 carbon seatpost 27.2 mm, 0 mm offset' AND s.length_mm IS NOT DISTINCT FROM v.length_mm);

-- seatpost Cervélo SP19 carbon seatpost 27.2 mm, 15 mm offset: one row per length. Minimum insertion not published unless stated (default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Cervélo SP19 carbon seatpost 27.2 mm, 15 mm offset', 15, v.length_mm, 27.2, 'https://www.cervelo.com/en-eu/collections/caledonia', NOW(), FALSE, '{"shape": "round", "note": "Length not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (NULL::double precision)) AS v(length_mm)
WHERE b.name = 'Cervélo'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'Cervélo SP19 carbon seatpost 27.2 mm, 15 mm offset' AND s.length_mm IS NOT DISTINCT FROM v.length_mm);

-- factory configuration "Stock - Cervélo ST36 alloy stem and seatpost" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, stem_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Cervélo ST36 alloy stem and seatpost', 'CERV-CAL-STOCK', pt.id, sp.id, 'https://www.cervelo.com/en-eu/collections/caledonia', NOW(), FALSE, 'Factory stem length and seatpost offset per size (Cervélo product pages).',
       jsonb_build_object('stem_model', pt.model, 'stem_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('48', 80.0, NULL::double precision, 'Cervélo SP19 carbon seatpost 27.2 mm, 0 mm offset'), ('51', 90.0, NULL::double precision, 'Cervélo SP19 carbon seatpost 27.2 mm, 0 mm offset'), ('54', 100.0, NULL::double precision, 'Cervélo SP19 carbon seatpost 27.2 mm, 0 mm offset'), ('56', 100.0, NULL::double precision, 'Cervélo SP19 carbon seatpost 27.2 mm, 0 mm offset'), ('58', 110.0, NULL::double precision, 'Cervélo SP19 carbon seatpost 27.2 mm, 15 mm offset'), ('61', 110.0, NULL::double precision, 'Cervélo SP19 carbon seatpost 27.2 mm, 15 mm offset')) AS v(size, part_length_mm, post_length_mm, post_model) ON v.size = fs.size
JOIN stems pt ON pt.brand_id = b.id AND pt.model = 'Cervélo ST36 alloy stem' AND pt.length_mm = v.part_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = v.post_model AND sp.length_mm IS NOT DISTINCT FROM v.post_length_mm
WHERE b.name = 'Cervélo' AND f.model = 'Caledonia' AND f.model_year = 2027
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    stem_id = EXCLUDED.stem_id, seatpost_id = EXCLUDED.seatpost_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.stem_id, 'stock', 'Ships with this size (Stock - Cervélo ST36 alloy stem and seatpost).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Cervélo' AND f.model = 'Caledonia' AND f.model_year = 2027
  AND fc.configuration_name = 'Stock - Cervélo ST36 alloy stem and seatpost' AND fc.stem_id IS NOT NULL
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

INSERT INTO frame_component_fitments (frame_size_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.seatpost_id, 'stock', 'Ships with this size (Stock - Cervélo ST36 alloy stem and seatpost).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Cervélo' AND f.model = 'Caledonia' AND f.model_year = 2027
  AND fc.configuration_name = 'Stock - Cervélo ST36 alloy stem and seatpost' AND fc.seatpost_id IS NOT NULL
ON CONFLICT (frame_size_id, seatpost_id) WHERE frame_size_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- compatibility: Cervélo Caledonia 2027 <- Cervélo ST36 alloy stem: stock
INSERT INTO frame_component_fitments (frame_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on every Caledonia 2027 build (Force AXS, Rival AXS, 105 Di2, 105); 80-110 mm as the pages list per size.', 'https://www.cervelo.com/en-eu/collections/caledonia', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Cervélo'
JOIN stems p ON p.model = 'Cervélo ST36 alloy stem'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Cervélo'
WHERE f.model = 'Caledonia' AND f.model_year = 2027
ON CONFLICT (frame_id, stem_id) WHERE frame_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

COMMIT;
