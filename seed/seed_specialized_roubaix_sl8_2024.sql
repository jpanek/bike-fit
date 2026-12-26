-- File: seed_specialized_roubaix_sl8_2024.sql
-- Purpose: Load the Specialized Roubaix SL8 (2024): frame sizes, Future Stem stems, the seatpost and the factory stem per size.
-- Loaded once for every trim that shares this geometry: S-Works, Pro, Expert, Comp, Sport (per Specialized's trim list; only the Comp page was opened).
-- Sources (read on the brand's own pages on 26 December 2026):
--   * Frame numbers: https://www.specialized.com/us/en/roubaix-sl8-comp-shimano-105-di2/p/4296285 (Geometry table, Comp), sizes
--     44, 49, 52, 54, 56, 58, 61, 64. "Top Tube Length, Horizontal" is stored as the effective top tube. The page's manuals are
--     titled "2024 ROUBAIX", which is where the model year comes from.
--   * Stem: "Future Stem, Comp" with the Specialized Hover Comp bar; the table lists stem lengths 70/80/90/100/100/110/110/120 mm.
--   * Seatpost: "S-Works Pave", hidden drop clamp; offset not stated; lengths 380 mm (44 to 56) and 450 mm (58 to 64).
--
-- NOT PUBLISHED, left empty (the default rules on the Assumptions page apply where they exist):
--   * Stem angle and height, spacers, seatpost setback and minimum insertion.
-- KEPT OUT OF THE MATCHES: the Roubaix has a Future Shock 3.0 front end: 20 mm of travel sits between the stem and the head tube, and Specialized does not publish how high the Future Stem sits above the head tube or whether the stack figure includes the shock, so bicycle Hx and Hy can't be worked out. The sizes are loaded in full and flagged
-- (frame_sizes.manufacturer_specs->'not_calculated'); the page shows the reason instead of a verdict.
-- Safe to rerun: rows are updated or inserted if missing. A value changed on the Assumptions page
-- (manufacturer_specs->'user_values') is never overwritten.

BEGIN;

INSERT INTO brands (name) VALUES ('Specialized') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'Roubaix SL8', 2024, 'Roubaix', 'road', 'endurance',
           'https://www.specialized.com/us/en/roubaix-sl8-comp-shimano-105-di2/p/4296285', NOW(), FALSE,
           '{"product_name": "Roubaix SL8", "geometry_source": "specialized.com (Comp page)", "notes": "Future Shock 3.0 front suspension (20 mm travel between stem and head tube) with the Future Stem. Not calculated: see sizes."}'::jsonb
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
        ('44', 543, 353, 69.3, 75.0, 365, 90, 503, 994, 418, 80),
        ('49', 549, 363, 70.8, 74.0, 410, 90, 523, 992, 418, 80),
        ('52', 566, 370, 71.5, 74.0, 446, 105, 534, 998, 418, 80),
        ('54', 585, 381, 72.3, 74.0, 465, 122, 550, 1005, 420, 78),
        ('56', 605, 389, 73.0, 73.5, 485, 140, 569, 1012, 420, 78),
        ('58', 630, 397, 73.0, 73.5, 505, 168, 584, 1031, 423, 78),
        ('61', 665, 403, 73.5, 73.5, 545, 202, 600, 1042, 423, 78),
        ('64', 685, 409, 73.5, 73.0, 581, 222, 618, 1054, 423, 78)
)
INSERT INTO frame_sizes (frame_id, size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg,
                         seat_tube_length_mm, head_tube_length_mm, effective_top_tube_mm, wheelbase_mm,
                         chainstay_length_mm, bottom_bracket_drop_mm,
                         source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, s.size, s.stack_mm, s.reach_mm, s.head_tube_angle_deg, s.seat_tube_angle_deg,
       s.seat_tube_length_mm::double precision, s.head_tube_length_mm, s.effective_top_tube_mm, s.wheelbase_mm,
       s.chainstay_length_mm, s.bottom_bracket_drop_mm::double precision,
       'https://www.specialized.com/us/en/roubaix-sl8-comp-shimano-105-di2/p/4296285', NOW(), FALSE,
       '{"spacer_note": "Spacer information not published.", "not_calculated": "the Roubaix has a Future Shock 3.0 front end: 20 mm of travel sits between the stem and the head tube, and Specialized does not publish how high the Future Stem sits above the head tube or whether the stack figure includes the shock, so bicycle Hx and Hy can''t be worked out"}'::jsonb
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
SELECT b.id, 'Future Stem', v.length_mm, NULL,
       'https://www.specialized.com/us/en/roubaix-sl8-comp-shimano-105-di2/p/4296285', NOW(), FALSE, '{"note": "Future Stem, Comp, sits on the Future Shock. Angle and height not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (70.0), (80.0), (90.0), (100.0), (110.0), (120.0)) AS v(length_mm)
WHERE b.name = 'Specialized'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'Future Stem' AND s.length_mm = v.length_mm);

-- Seatpost: one row per length. Minimum insertion is not published (the default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'S-Works Pave seatpost', NULL, v.length_mm, NULL,
       'https://www.specialized.com/us/en/roubaix-sl8-comp-shimano-105-di2/p/4296285', NOW(), FALSE, '{"note": "Hidden drop clamp design. Setback and minimum insertion not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (380.0), (450.0)) AS v(length_mm)
WHERE b.name = 'Specialized'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'S-Works Pave seatpost' AND s.length_mm = v.length_mm);

-- Factory stem and seatpost per size.
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, stem_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Future Stem', 'SPEC-ROUBAIX-SL8-STOCK', st.id, sp.id,
       'https://www.specialized.com/us/en/roubaix-sl8-comp-shimano-105-di2/p/4296285', NOW(), FALSE,
       'Factory stem length per size (Roubaix SL8 Comp); seatpost length from the table''s Seatpost Length row.',
       jsonb_build_object('stem_model', st.model, 'stem_length_mm', st.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('44', 70.0, 380.0), ('49', 80.0, 380.0), ('52', 90.0, 380.0), ('54', 100.0, 380.0), ('56', 100.0, 380.0), ('58', 110.0, 450.0), ('61', 110.0, 450.0), ('64', 120.0, 450.0)) AS v(size, stem_length_mm, post_length_mm) ON v.size = fs.size
JOIN stems st ON st.brand_id = b.id AND st.model = 'Future Stem' AND st.length_mm = v.stem_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = 'S-Works Pave seatpost' AND sp.length_mm = v.post_length_mm
WHERE b.name = 'Specialized' AND f.model = 'Roubaix SL8' AND f.model_year = 2024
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
WHERE b.name = 'Specialized' AND f.model = 'Roubaix SL8' AND f.model_year = 2024
  AND fc.configuration_name = 'Stock - Future Stem'
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

COMMIT;
