-- File: seed_trek_domane_gen5_2027.sql
-- Purpose: Load the Trek Domane Gen 5 (2027): frame sizes, RCS Pro (Domane) stems, the seatpost and the factory stem per size.
-- Loaded once for every trim that shares this geometry: Domane SL and SLR (Gen 5). The Domane SL 5 and Domane SLR 7 pages print the identical sizing table.
-- Sources (read on the brand's own pages on 26 December 2026):
--   * Frame numbers: Trek's own sizing table (cm on the page, stored here in mm and not rounded) on
--     https://www.trekbikes.com/us/en_US/bikes/road-bikes/performance-road-bikes/domane/f/F221/domane-sl-5-gen-5/77555/5347931 (Domane SL 5) and
--     https://www.trekbikes.com/us/en_US/bikes/road-bikes/performance-road-bikes/domane/f/F221/domane-slr-7-gen-5/79925/5349914
--     (Domane SLR 7): the same in every cell. Sizes XS, S, M, ML, L, XL. Columns used: seat tube, seat tube angle, head tube
--     length, head angle, effective top tube, bottom bracket drop, chainstay, wheelbase, reach, stack. The model year 2027
--     comes from the image name of the page's geometry drawing (MY27 Domane).
--   * Stem: Domane SL 5 spec, "Trek RCS Pro, -7-degree": XS 80, S 90, M 100, ML and L 110, XL 120 mm.
--   * Seatpost: Domane SL 5 spec, "Bontrager carbon, 27.2 mm, 8 mm offset, 330 mm length". The SLR's seatpost was not read.
--
-- NOT PUBLISHED, left empty (the default rules on the Assumptions page apply where they exist):
--   * Stem height, spacers (maximum and as shipped), seatpost minimum insertion: default rules apply.
--   * The Domane SLR 7's own cockpit and seatpost were not read.
--
-- Safe to rerun: rows are updated or inserted if missing. A value changed on the Assumptions page
-- (manufacturer_specs->'user_values') is never overwritten.

BEGIN;

INSERT INTO brands (name) VALUES ('Trek') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'Domane Gen 5', 2027, 'Domane', 'road', 'endurance',
           'https://www.trekbikes.com/us/en_US/bikes/road-bikes/performance-road-bikes/domane/f/F221/domane-sl-5-gen-5/77555/5347931', NOW(), FALSE,
           '{"product_name": "Domane Gen 5 (SL and SLR)", "geometry_source": "trekbikes.com sizing table (SL 5 and SLR 7 identical)", "notes": "IsoSpeed decoupler. Seatpost taken from the Domane SL 5 spec."}'::jsonb
    FROM brands b WHERE b.name = 'Trek'
    ON CONFLICT (brand_id, model, model_year) DO UPDATE SET
        family = EXCLUDED.family, category = EXCLUDED.category, type = EXCLUDED.type,
        source_url = EXCLUDED.source_url, manufacturer_specs = EXCLUDED.manufacturer_specs
    RETURNING id
),
size_data (size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg, seat_tube_length_mm,
           head_tube_length_mm, effective_top_tube_mm, wheelbase_mm, chainstay_length_mm,
           bottom_bracket_drop_mm) AS (
    VALUES
        ('XS', 524, 368, 71.3, 73.5, 444, 106, 520, 987, 420, 80),
        ('S', 555, 371, 71.1, 73.7, 476, 139, 530, 1002, 420, 80),
        ('M', 575, 374, 71.2, 73.5, 500, 159, 541, 1011, 420, 80),
        ('ML', 596, 377, 71.9, 73.3, 533, 170, 553, 1010, 420, 78),
        ('L', 618, 380, 72.0, 73.3, 553, 192, 562, 1019, 420, 78),
        ('XL', 648, 384, 72.1, 73.3, 593, 226, 575, 1033, 420, 75)
)
INSERT INTO frame_sizes (frame_id, size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg,
                         seat_tube_length_mm, head_tube_length_mm, effective_top_tube_mm, wheelbase_mm,
                         chainstay_length_mm, bottom_bracket_drop_mm,
                         source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, s.size, s.stack_mm, s.reach_mm, s.head_tube_angle_deg, s.seat_tube_angle_deg,
       s.seat_tube_length_mm::double precision, s.head_tube_length_mm, s.effective_top_tube_mm, s.wheelbase_mm,
       s.chainstay_length_mm, s.bottom_bracket_drop_mm::double precision,
       'https://www.trekbikes.com/us/en_US/bikes/road-bikes/performance-road-bikes/domane/f/F221/domane-sl-5-gen-5/77555/5347931', NOW(), FALSE,
       '{"spacer_note": "Trek does not publish a spacer maximum for the Domane: the default rule applies."}'::jsonb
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

-- Stems: one row per length. Height is not published (the default rule applies).
INSERT INTO stems (brand_id, model, length_mm, angle_deg, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'RCS Pro (Domane)', v.length_mm, -7.0,
       'https://www.trekbikes.com/us/en_US/bikes/road-bikes/performance-road-bikes/domane/f/F221/domane-sl-5-gen-5/77555/5347931', NOW(), FALSE, '{"note": "Trek RCS Pro stem, -7 degree, as listed on the Domane SL 5 page; height not published (a separate row from the Madone''s RCS Pro Blendr)."}'::jsonb
FROM brands b CROSS JOIN (VALUES (80.0), (90.0), (100.0), (110.0), (120.0)) AS v(length_mm)
WHERE b.name = 'Trek'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'RCS Pro (Domane)' AND s.length_mm = v.length_mm);

-- Seatpost: one row per length. Minimum insertion is not published (the default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Bontrager carbon seatpost 27.2 mm, 8 mm offset', 8.0, v.length_mm, 27.2,
       'https://www.trekbikes.com/us/en_US/bikes/road-bikes/performance-road-bikes/domane/f/F221/domane-sl-5-gen-5/77555/5347931', NOW(), FALSE, '{"shape": "round", "note": "Domane SL 5 spec: Bontrager carbon, 27.2 mm, 8 mm offset, 330 mm length. Minimum insertion not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (330.0)) AS v(length_mm)
WHERE b.name = 'Trek'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'Bontrager carbon seatpost 27.2 mm, 8 mm offset' AND s.length_mm = v.length_mm);

-- Factory stem and seatpost per size.
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, stem_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - RCS Pro (Domane)', 'TREK-DOMANE5-STOCK', st.id, sp.id,
       'https://www.trekbikes.com/us/en_US/bikes/road-bikes/performance-road-bikes/domane/f/F221/domane-sl-5-gen-5/77555/5347931', NOW(), FALSE,
       'Factory stem per size (Domane SL 5); seatpost the same 330 mm for every size.',
       jsonb_build_object('stem_model', st.model, 'stem_length_mm', st.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('XS', 80.0, 330.0), ('S', 90.0, 330.0), ('M', 100.0, 330.0), ('ML', 110.0, 330.0), ('L', 110.0, 330.0), ('XL', 120.0, 330.0)) AS v(size, stem_length_mm, post_length_mm) ON v.size = fs.size
JOIN stems st ON st.brand_id = b.id AND st.model = 'RCS Pro (Domane)' AND st.length_mm = v.stem_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = 'Bontrager carbon seatpost 27.2 mm, 8 mm offset' AND sp.length_mm = v.post_length_mm
WHERE b.name = 'Trek' AND f.model = 'Domane Gen 5' AND f.model_year = 2027
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    stem_id = EXCLUDED.stem_id, seatpost_id = EXCLUDED.seatpost_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.stem_id, 'stock', 'Factory stem for this size.', fc.source_url, NOW(), FALSE,
       jsonb_build_object('stem_length_mm', st.length_mm)
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
JOIN stems st ON st.id = fc.stem_id
WHERE b.name = 'Trek' AND f.model = 'Domane Gen 5' AND f.model_year = 2027
  AND fc.configuration_name = 'Stock - RCS Pro (Domane)'
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

COMMIT;
