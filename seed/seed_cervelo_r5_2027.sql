-- File: seed_cervelo_r5_2027.sql
-- Purpose: Load the Cervélo R5 (2027): frame sizes, the HB18 one-piece cockpit, the SP33 seatposts and the factory cockpit per size.
-- Loaded once for every trim that shares this geometry: R5 Dura-Ace Di2, Force AXS, Ultegra Di2, Red AXS, Red XPLR AXS 1 and the frameset (one geometry table on the collection page)
-- Sources (read on the brand's own pages on 26 December 2026):
--   * https://www.cervelo.com/en-eu/collections/r5: the 'Sizing & Geometry' table (every size) and the product pages' spec (cockpit, seatpost, offset per size).
-- NOT PUBLISHED, left empty (default rules on the Assumptions page apply where they exist):
--   * Wheelbase of sizes 58 and 61: the page prints '1' for both (a site formatting fault), so it is left empty, not copied from another bike.
--   * Seatpost length, cockpit angle and height, spacers, seatpost minimum insertion.
-- Only the HB18 cockpit is loaded: Cervélo sells no separate stem for the R5.
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

INSERT INTO brands (name) VALUES ('Cervélo') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'R5', 2027, 'R5', 'road', 'race',
           'https://www.cervelo.com/en-eu/collections/r5', NOW(), FALSE, '{"geometry_source": "cervelo.com/en-eu collection page, ''Sizing & Geometry'' table", "notes": ""}'::jsonb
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
        ('48', 496.1, 368.7, 71, 74.5, 425, 89.6, 506.3, 976.8, 410, 76.5),
        ('51', 520.2, 376.5, 72, 74, 456, 109.3, 525.7, 977.6, 410, 76.5),
        ('54', 544.6, 383.3, 73, 73.5, 480.3, 132, 544.6, 978, 410, 74),
        ('56', 567.5, 391.1, 73, 73, 503, 156, 564.6, 992.8, 410, 74),
        ('58', 590.7, 400.3, 73, 73, 524.5, 182.8, 580.9, NULL, 410, 71.5),
        ('61', 610.7, 408.3, 73, 73, 543.3, 203.7, 595, NULL, 410, 71.5)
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
       'https://www.cervelo.com/en-eu/collections/r5', NOW(), FALSE,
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

-- cockpit Cervélo HB18 carbon one-piece bar/stem: one row per length.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Cervélo HB18 carbon one-piece bar/stem', v.length_mm, NULL, NULL, 'https://www.cervelo.com/en-eu/collections/r5', NOW(), FALSE,
       '{"note": "One-piece carbon bar/stem; the page lists the stem length per size (80 to 120 mm). Angle and height not published: default rules apply."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (80.0, '{"one_piece": true}'::jsonb), (90.0, '{"one_piece": true}'::jsonb), (100.0, '{"one_piece": true}'::jsonb), (110.0, '{"one_piece": true}'::jsonb), (120.0, '{"one_piece": true}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Cervélo'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = 'Cervélo HB18 carbon one-piece bar/stem' AND s.length_mm = v.length_mm);

-- seatpost Cervélo SP33 carbon seatpost, 0 mm offset: one row per length. Minimum insertion not published unless stated (default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Cervélo SP33 carbon seatpost, 0 mm offset', 0, v.length_mm, NULL, 'https://www.cervelo.com/en-eu/collections/r5', NOW(), FALSE, '{"note": "Seatpost length is not published on Cerv\u00e9lo''s page (the saddle height is not checked); offset per size from the product page."}'::jsonb
FROM brands b CROSS JOIN (VALUES (NULL::double precision)) AS v(length_mm)
WHERE b.name = 'Cervélo'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'Cervélo SP33 carbon seatpost, 0 mm offset' AND s.length_mm IS NOT DISTINCT FROM v.length_mm);

-- seatpost Cervélo SP33 carbon seatpost, 15 mm offset: one row per length. Minimum insertion not published unless stated (default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Cervélo SP33 carbon seatpost, 15 mm offset', 15, v.length_mm, NULL, 'https://www.cervelo.com/en-eu/collections/r5', NOW(), FALSE, '{"note": "Seatpost length is not published on Cerv\u00e9lo''s page (the saddle height is not checked); offset per size from the product page."}'::jsonb
FROM brands b CROSS JOIN (VALUES (NULL::double precision)) AS v(length_mm)
WHERE b.name = 'Cervélo'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'Cervélo SP33 carbon seatpost, 15 mm offset' AND s.length_mm IS NOT DISTINCT FROM v.length_mm);

-- factory configuration "Stock - Cervélo HB18 carbon one-piece bar/stem and seatpost" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, cockpit_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Cervélo HB18 carbon one-piece bar/stem and seatpost', 'CERV-STOCK', pt.id, sp.id, 'https://www.cervelo.com/en-eu/collections/r5', NOW(), FALSE, 'Factory cockpit length and seatpost offset per size (Cervélo product page).',
       jsonb_build_object('cockpit_model', pt.model, 'cockpit_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('48', 80.0, NULL::double precision, 'Cervélo SP33 carbon seatpost, 0 mm offset'), ('51', 90.0, NULL::double precision, 'Cervélo SP33 carbon seatpost, 0 mm offset'), ('54', 100.0, NULL::double precision, 'Cervélo SP33 carbon seatpost, 0 mm offset'), ('56', 100.0, NULL::double precision, 'Cervélo SP33 carbon seatpost, 0 mm offset'), ('58', 110.0, NULL::double precision, 'Cervélo SP33 carbon seatpost, 15 mm offset'), ('61', 120.0, NULL::double precision, 'Cervélo SP33 carbon seatpost, 15 mm offset')) AS v(size, part_length_mm, post_length_mm, post_model) ON v.size = fs.size
JOIN cockpits pt ON pt.brand_id = b.id AND pt.model = 'Cervélo HB18 carbon one-piece bar/stem' AND pt.length_mm = v.part_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = v.post_model AND sp.length_mm IS NOT DISTINCT FROM v.post_length_mm
WHERE b.name = 'Cervélo' AND f.model = 'R5' AND f.model_year = 2027
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    cockpit_id = EXCLUDED.cockpit_id, seatpost_id = EXCLUDED.seatpost_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.cockpit_id, 'stock', 'Ships with this size (Stock - Cervélo HB18 carbon one-piece bar/stem and seatpost).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Cervélo' AND f.model = 'R5' AND f.model_year = 2027
  AND fc.configuration_name = 'Stock - Cervélo HB18 carbon one-piece bar/stem and seatpost' AND fc.cockpit_id IS NOT NULL
ON CONFLICT (frame_size_id, cockpit_id) WHERE frame_size_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

INSERT INTO frame_component_fitments (frame_size_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.seatpost_id, 'stock', 'Ships with this size (Stock - Cervélo HB18 carbon one-piece bar/stem and seatpost).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Cervélo' AND f.model = 'R5' AND f.model_year = 2027
  AND fc.configuration_name = 'Stock - Cervélo HB18 carbon one-piece bar/stem and seatpost' AND fc.seatpost_id IS NOT NULL
ON CONFLICT (frame_size_id, seatpost_id) WHERE frame_size_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- compatibility: Cervélo R5 2027 <- Cervélo HB18 carbon one-piece bar/stem: stock
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on every R5 2027 build (Dura-Ace Di2, Force AXS, Ultegra Di2, Red AXS, Red XPLR AXS 1 and the frameset); a separate stem is not offered for this frame.', 'https://www.cervelo.com/en-eu/collections/r5', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Cervélo'
JOIN cockpits p ON p.model = 'Cervélo HB18 carbon one-piece bar/stem'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Cervélo'
WHERE f.model = 'R5' AND f.model_year = 2027
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

COMMIT;
