-- File: seed_specialized_allez_2026.sql
-- Purpose: Load the Specialized Allez (2026): frame sizes, Allez 3D-forged alloy stem stems, the seatpost and the factory stem per size.
-- Loaded once for every trim that shares this geometry: Allez Sport, Comp and the other alloy (E5) Allez trims; only the Comp page was opened.
-- Sources (read on the brand's own pages on 26 December 2026):
--   * Frame numbers: https://www.specialized.com/us/en/allez-comp-shimano-105/p/4221810 (Geometry table), sizes 44, 49, 52, 54, 56, 58, 61.
--     "Top Tube Length, Horizontal" is stored as the effective top tube. The page prints no model year (its manuals are
--     titled 2023); the current catalogue year is used.
--   * Stem: "3D-forged alloy, 31.8mm, 7-degree rise" (stored as +7 degrees); the table lists 70/80/90/100/100/110/110 mm.
--   * Seatpost: "Alloy, 2-bolt clamp, 12mm offset, 27.2mm"; lengths 300 mm (44, 49) and 350 mm (52 to 61).
--
-- NOT PUBLISHED, left empty (the default rules on the Assumptions page apply where they exist):
--   * Stem height, spacers (maximum and as shipped), seatpost minimum insertion: default rules apply.
--
-- Safe to rerun: rows are updated or inserted if missing. A value changed on the Assumptions page
-- (manufacturer_specs->'user_values') is never overwritten.

BEGIN;

INSERT INTO brands (name) VALUES ('Specialized') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'Allez', 2026, 'Allez', 'road', 'race',
           'https://www.specialized.com/us/en/allez-comp-shimano-105/p/4221810', NOW(), FALSE,
           '{"product_name": "Allez (E5 aluminium)", "geometry_source": "specialized.com (Comp page)", "notes": "Alloy frame, conventional 27.2 mm round seatpost."}'::jsonb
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
        ('44', 519, 356, 69.5, 75.25, 430, 110, 493, 984, 420, 77),
        ('49', 536, 359, 70.5, 75.25, 460, 125, 500, 984, 420, 77),
        ('52', 552, 364, 71.0, 73.25, 490, 140, 530, 995, 425, 77),
        ('54', 569, 370, 72.0, 73.25, 510, 155, 541, 998, 425, 76),
        ('56', 590, 378, 72.5, 73.25, 530, 175, 556, 1008, 425, 76),
        ('58', 610, 386, 73.0, 73.25, 550, 195, 569, 1017, 425, 74.5),
        ('61', 643, 392, 73.0, 73.25, 580, 230, 586, 1033, 425, 74.5)
)
INSERT INTO frame_sizes (frame_id, size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg,
                         seat_tube_length_mm, head_tube_length_mm, effective_top_tube_mm, wheelbase_mm,
                         chainstay_length_mm, bottom_bracket_drop_mm,
                         source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, s.size, s.stack_mm, s.reach_mm, s.head_tube_angle_deg, s.seat_tube_angle_deg,
       s.seat_tube_length_mm::double precision, s.head_tube_length_mm, s.effective_top_tube_mm, s.wheelbase_mm,
       s.chainstay_length_mm, s.bottom_bracket_drop_mm::double precision,
       'https://www.specialized.com/us/en/allez-comp-shimano-105/p/4221810', NOW(), FALSE,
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
SELECT b.id, 'Allez 3D-forged alloy stem', v.length_mm, 7.0,
       'https://www.specialized.com/us/en/allez-comp-shimano-105/p/4221810', NOW(), FALSE, '{"clamp_diameter_mm": 31.8, "note": "7-degree rise (stored as +7). Height not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (70.0), (80.0), (90.0), (100.0), (110.0)) AS v(length_mm)
WHERE b.name = 'Specialized'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'Allez 3D-forged alloy stem' AND s.length_mm = v.length_mm);

-- Seatpost: one row per length. Minimum insertion is not published (the default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Allez alloy seatpost 27.2 mm, 12 mm offset', 12.0, v.length_mm, 27.2,
       'https://www.specialized.com/us/en/allez-comp-shimano-105/p/4221810', NOW(), FALSE, '{"shape": "round", "note": "Alloy, 2-bolt clamp, 12 mm offset. Minimum insertion not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (300.0), (350.0)) AS v(length_mm)
WHERE b.name = 'Specialized'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'Allez alloy seatpost 27.2 mm, 12 mm offset' AND s.length_mm = v.length_mm);

-- Factory stem and seatpost per size.
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, stem_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Allez 3D-forged alloy stem', 'SPEC-ALLEZ-STOCK', st.id, sp.id,
       'https://www.specialized.com/us/en/allez-comp-shimano-105/p/4221810', NOW(), FALSE,
       'Factory stem length per size (Allez Comp); seatpost length from the table''s Seatpost Length row.',
       jsonb_build_object('stem_model', st.model, 'stem_length_mm', st.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('44', 70.0, 300.0), ('49', 80.0, 300.0), ('52', 90.0, 350.0), ('54', 100.0, 350.0), ('56', 100.0, 350.0), ('58', 110.0, 350.0), ('61', 110.0, 350.0)) AS v(size, stem_length_mm, post_length_mm) ON v.size = fs.size
JOIN stems st ON st.brand_id = b.id AND st.model = 'Allez 3D-forged alloy stem' AND st.length_mm = v.stem_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = 'Allez alloy seatpost 27.2 mm, 12 mm offset' AND sp.length_mm = v.post_length_mm
WHERE b.name = 'Specialized' AND f.model = 'Allez' AND f.model_year = 2026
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
WHERE b.name = 'Specialized' AND f.model = 'Allez' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Allez 3D-forged alloy stem'
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

COMMIT;
