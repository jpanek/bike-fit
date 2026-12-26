-- File: seed_specialized_tarmac_sl9_2026.sql
-- Purpose: Load the Specialized Tarmac SL9 (2026): frame sizes, Roval Rapide stem stems, the seatpost and the factory stem per size.
-- Loaded once for every trim that shares this geometry: S-Works, S-Level, Expert and Comp (SL9). The S-Works Tarmac SL9 and Tarmac SL9 Expert pages print the identical table.
-- Sources (read on the brand's own pages on 26 December 2026):
--   * Frame numbers (stack, reach, angles, seat tube, head tube, top tube, wheelbase, chainstay, BB drop):
--     https://www.specialized.com/us/en/s-works-tarmac-sl9-shimano-dura-ace-di2/p/4293532 (Geometry table). The Expert page
--     https://www.specialized.com/us/en/tarmac-sl9-expert-shimano-ultegra-di2/p/4293531 has the same table in every cell.
--     "Top Tube Length, Horizontal" is stored as the effective top tube. Sizes 44, 49, 52, 54, 56, 58, 61.
--   * Stem: Expert page, "Roval Rapide, alloy, 4 bolt, -6 degrees"; the Expert sizes list 80/80/90/100/100/110/110 mm.
--   * Seatpost: "S-Works Tarmac SL8 Carbon seat post, FACT Carbon, 15mm offset" (Expert); lengths 300 mm
--     (44 to 52) and 380 mm (54 to 61) from the table row "Seatpost Length".
--
-- NOT PUBLISHED, left empty (the default rules on the Assumptions page apply where they exist):
--   * Stem height (frame top to the stem centre) and spacers (maximum and as shipped): default rules apply.
--   * Seatpost minimum insertion: default rule applies.
-- ONE-PIECE COCKPIT NOT LOADED: the S-Works and S-Level trims ship with the one-piece Roval Rapide cockpit
-- (stem lengths 75/75/90/100/100/110/110 mm); only the separate Roval Rapide stem is loaded here, as agreed.
-- Safe to rerun: rows are updated or inserted if missing. A value changed on the Assumptions page
-- (manufacturer_specs->'user_values') is never overwritten.

BEGIN;

INSERT INTO brands (name) VALUES ('Specialized') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'Tarmac SL9', 2026, 'Tarmac', 'road', 'race',
           'https://www.specialized.com/us/en/s-works-tarmac-sl9-shimano-dura-ace-di2/p/4293532', NOW(), FALSE,
           '{"product_name": "Tarmac SL9", "geometry_source": "specialized.com (S-Works and Expert SL9 pages, identical tables)", "notes": "Same frame geometry on S-Works, S-Level, Expert and Comp. The S-Works and S-Level ship with a one-piece Roval Rapide cockpit; Expert and Comp with a separate Roval Rapide stem."}'::jsonb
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
        ('44', 501, 366, 70.5, 75.5, 433, 99, 496, 970, 410, 74),
        ('49', 514, 375, 71.75, 75.5, 445, 109, 509, 973, 410, 74),
        ('52', 527, 380, 72.5, 74.0, 456, 120, 531, 975, 410, 74),
        ('54', 544, 384, 72.5, 74.0, 473, 140, 540, 986, 410, 72),
        ('56', 565, 395, 73.5, 73.5, 494, 157, 563, 991, 410, 72),
        ('58', 591, 402, 73.5, 73.5, 515, 184, 577, 1006, 410, 72),
        ('61', 612, 408, 74.0, 73.0, 545, 204, 595, 1013, 410, 72)
)
INSERT INTO frame_sizes (frame_id, size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg,
                         seat_tube_length_mm, head_tube_length_mm, effective_top_tube_mm, wheelbase_mm,
                         chainstay_length_mm, bottom_bracket_drop_mm,
                         source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, s.size, s.stack_mm, s.reach_mm, s.head_tube_angle_deg, s.seat_tube_angle_deg,
       s.seat_tube_length_mm::double precision, s.head_tube_length_mm, s.effective_top_tube_mm, s.wheelbase_mm,
       s.chainstay_length_mm, s.bottom_bracket_drop_mm::double precision,
       'https://www.specialized.com/us/en/s-works-tarmac-sl9-shimano-dura-ace-di2/p/4293532', NOW(), FALSE,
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
SELECT b.id, 'Roval Rapide stem', v.length_mm, -6.0,
       'https://www.specialized.com/us/en/tarmac-sl9-expert-shimano-ultegra-di2/p/4293531', NOW(), FALSE, '{"clamp": "4 bolt, alloy", "note": "Expert and Comp trims. Height not published. The 75 mm length on the S-Works is part of its one-piece cockpit and is not loaded."}'::jsonb
FROM brands b CROSS JOIN (VALUES (80.0), (90.0), (100.0), (110.0)) AS v(length_mm)
WHERE b.name = 'Specialized'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'Roval Rapide stem' AND s.length_mm = v.length_mm);

-- Seatpost: one row per length. Minimum insertion is not published (the default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Tarmac carbon seatpost (15 mm offset)', 15.0, v.length_mm, NULL,
       'https://www.specialized.com/us/en/tarmac-sl9-expert-shimano-ultegra-di2/p/4293531', NOW(), FALSE, '{"note": "Specialized lists ''S-Works Tarmac SL8 Carbon seat post, FACT Carbon, 15mm offset'' on the Expert and ''S-Works Rapide Post, 15mm offset'' on the S-Works; both 15 mm. Minimum insertion not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (300.0), (380.0)) AS v(length_mm)
WHERE b.name = 'Specialized'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'Tarmac carbon seatpost (15 mm offset)' AND s.length_mm = v.length_mm);

-- Factory stem and seatpost per size.
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, stem_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Roval Rapide stem', 'SPEC-TARMAC-SL9-STOCK', st.id, sp.id,
       'https://www.specialized.com/us/en/tarmac-sl9-expert-shimano-ultegra-di2/p/4293531', NOW(), FALSE,
       'Factory stem length per size (Tarmac SL9 Expert); seatpost length from the table''s Seatpost Length row.',
       jsonb_build_object('stem_model', st.model, 'stem_length_mm', st.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('44', 80.0, 300.0), ('49', 80.0, 300.0), ('52', 90.0, 300.0), ('54', 100.0, 380.0), ('56', 100.0, 380.0), ('58', 110.0, 380.0), ('61', 110.0, 380.0)) AS v(size, stem_length_mm, post_length_mm) ON v.size = fs.size
JOIN stems st ON st.brand_id = b.id AND st.model = 'Roval Rapide stem' AND st.length_mm = v.stem_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = 'Tarmac carbon seatpost (15 mm offset)' AND sp.length_mm = v.post_length_mm
WHERE b.name = 'Specialized' AND f.model = 'Tarmac SL9' AND f.model_year = 2026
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
WHERE b.name = 'Specialized' AND f.model = 'Tarmac SL9' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Roval Rapide stem'
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

COMMIT;
