-- File: seed_specialized_aethos_2_2026.sql
-- Purpose: Load the Specialized Aethos 2 (2026): frame sizes, Roval Alpinist stem stems, the seatpost and the factory stem per size.
-- Loaded once for every trim that shares this geometry: S-Works, Pro and Expert (the Pro and Expert pages print the identical table; the S-Works was not opened).
-- Sources (read on the brand's own pages on 26 December 2026):
--   * Frame numbers: https://www.specialized.com/us/en/aethos-2-pro-shimano-ultegra-di2/p/4279155 (Geometry table) and
--     https://www.specialized.com/us/en/aethos-2-expert-shimano-ultegra-di2/p/4294984 (identical in every cell). Sizes 49, 52, 54, 56, 58, 61.
--     "Top Tube Length, Horizontal" is stored as the effective top tube.
--   * Stem: Expert page, "Roval Alpinist, alloy, 4 bolt, -6 degrees"; Expert stem lengths 80/90/100/100/110/110 mm.
--   * Seatpost: "Roval Alpinist Carbon Seatpost" (offset not stated on either page); lengths 300 mm (49, 52) and 360 mm (54 to 61).
--
-- NOT PUBLISHED, left empty (the default rules on the Assumptions page apply where they exist):
--   * Stem height, spacers (maximum and as shipped), seatpost setback and minimum insertion: default rules apply.
-- ONE-PIECE COCKPIT NOT LOADED: the Aethos 2 Pro ships with the one-piece Roval Alpinist Cockpit II (integrated bar/stem);
-- only the separate Roval Alpinist stem (Expert) is loaded here, as agreed.
-- Safe to rerun: rows are updated or inserted if missing. A value changed on the Assumptions page
-- (manufacturer_specs->'user_values') is never overwritten.

BEGIN;

INSERT INTO brands (name) VALUES ('Specialized') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'Aethos 2', 2026, 'Aethos', 'road', 'race',
           'https://www.specialized.com/us/en/aethos-2-pro-shimano-ultegra-di2/p/4279155', NOW(), FALSE,
           '{"product_name": "Aethos 2", "geometry_source": "specialized.com (Pro and Expert pages, identical tables)", "notes": "Pro and S-Works ship with the one-piece Roval Alpinist Cockpit II; the Expert has a separate Roval Alpinist stem. Model year: the pages print none; the current catalogue year is used."}'::jsonb
    FROM brands b WHERE b.name = 'Specialized'
    ON CONFLICT (brand_id, model, model_year) DO UPDATE SET
        family = EXCLUDED.family, category = EXCLUDED.category, type = EXCLUDED.type,
        source_url = EXCLUDED.source_url, manufacturer_specs = EXCLUDED.manufacturer_specs
    RETURNING id
),
size_data (size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg, seat_tube_length_mm,
           head_tube_length_mm, effective_top_tube_mm, wheelbase_mm, chainstay_length_mm,
           bottom_bracket_drop_mm) AS (
    VALUES
        ('49', 522, 373, 71.4, 75.5, 450, 114, 508, 978, 410, 76.5),
        ('52', 538, 377, 72.1, 74.5, 470, 128, 526, 981, 410, 76.5),
        ('54', 559, 384, 72.5, 74.0, 490, 150, 544, 992, 410, 75),
        ('56', 580, 391, 73.0, 74.0, 510, 169, 557, 998, 410, 75),
        ('58', 606, 398, 73.0, 74.0, 535, 198, 572, 1013, 410, 73.5),
        ('61', 627, 404, 73.5, 74.0, 570, 218, 584, 1020, 410, 73.5)
)
INSERT INTO frame_sizes (frame_id, size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg,
                         seat_tube_length_mm, head_tube_length_mm, effective_top_tube_mm, wheelbase_mm,
                         chainstay_length_mm, bottom_bracket_drop_mm,
                         source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, s.size, s.stack_mm, s.reach_mm, s.head_tube_angle_deg, s.seat_tube_angle_deg,
       s.seat_tube_length_mm::double precision, s.head_tube_length_mm, s.effective_top_tube_mm, s.wheelbase_mm,
       s.chainstay_length_mm, s.bottom_bracket_drop_mm::double precision,
       'https://www.specialized.com/us/en/aethos-2-pro-shimano-ultegra-di2/p/4279155', NOW(), FALSE,
       '{"spacer_note": "Spacer information not published: the default rule applies."}'::jsonb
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
SELECT b.id, 'Roval Alpinist stem', v.length_mm, -6.0,
       'https://www.specialized.com/us/en/aethos-2-expert-shimano-ultegra-di2/p/4294984', NOW(), FALSE, '{"clamp": "4 bolt, alloy", "note": "Expert trim. Height not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (80.0), (90.0), (100.0), (110.0)) AS v(length_mm)
WHERE b.name = 'Specialized'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'Roval Alpinist stem' AND s.length_mm = v.length_mm);

-- Seatpost: one row per length. Minimum insertion is not published (the default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Roval Alpinist carbon seatpost', NULL, v.length_mm, NULL,
       'https://www.specialized.com/us/en/aethos-2-expert-shimano-ultegra-di2/p/4294984', NOW(), FALSE, '{"note": "Setback and minimum insertion are not published on the product pages."}'::jsonb
FROM brands b CROSS JOIN (VALUES (300.0), (360.0)) AS v(length_mm)
WHERE b.name = 'Specialized'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'Roval Alpinist carbon seatpost' AND s.length_mm = v.length_mm);

-- Factory stem and seatpost per size.
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, stem_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Roval Alpinist stem', 'SPEC-AETHOS2-STOCK', st.id, sp.id,
       'https://www.specialized.com/us/en/aethos-2-expert-shimano-ultegra-di2/p/4294984', NOW(), FALSE,
       'Factory stem length per size (Aethos 2 Expert); seatpost length from the table''s Seatpost Length row.',
       jsonb_build_object('stem_model', st.model, 'stem_length_mm', st.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('49', 80.0, 300.0), ('52', 90.0, 300.0), ('54', 100.0, 360.0), ('56', 100.0, 360.0), ('58', 110.0, 360.0), ('61', 110.0, 360.0)) AS v(size, stem_length_mm, post_length_mm) ON v.size = fs.size
JOIN stems st ON st.brand_id = b.id AND st.model = 'Roval Alpinist stem' AND st.length_mm = v.stem_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = 'Roval Alpinist carbon seatpost' AND sp.length_mm = v.post_length_mm
WHERE b.name = 'Specialized' AND f.model = 'Aethos 2' AND f.model_year = 2026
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
WHERE b.name = 'Specialized' AND f.model = 'Aethos 2' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Roval Alpinist stem'
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

COMMIT;
