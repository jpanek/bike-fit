-- File: seed_cannondale_supersix_evo_gen5_2026.sql
-- Purpose: Load the Cannondale SuperSix EVO Gen 5 (2026): frame sizes, C1 Conceal stem stems, the seatpost and the factory stem per size.
-- Loaded once for every trim that shares this geometry: SuperSix EVO 1, 1 SL, 2, 3, 4, 5, Hi-Mod frameset and the LAB71 versions all link the same geometry image (c26_supersixevo_geotable). The EVO 6 page links an older table (cy23_supersixevo_geotable) and is NOT covered.
-- Sources (read on the brand's own pages on 26 December 2026):
--   * Frame numbers: the geometry table image on https://www.cannondale.com/en-eu/bikes/road/race/supersix-evo/supersix-evo-lab71-smu (and the identical image on the EVO 4 page):
--     https://www.cannondale.com/-/media/images/my26/bikes/road/race/s6-evo/pdps/c26_supersixevo_geotable.ashx
--     The table is a picture; every cell was read at full size. Values are in cm on the page and stored here in mm. Sizes 44, 48, 50, 52, 54, 56, 58, 61.
--     Columns used: seat tube length (A), top tube horizontal (B), head tube angle (D), seat tube angle (E), head tube length (G), wheelbase (H),
--     chain stay length (J), bottom bracket drop (K), stack (O), reach (P).
--   * Stem: https://www.cannondale.com/en-eu/bikes/road/race/supersix-evo/supersix-evo-4-smu, "Cannondale C1 Conceal, Alloy, 31.8, -6 degrees: 80mm (44cm), 90mm (48-52cm), 100mm (54-56cm), 110mm (58-61cm)".
--   * Seatpost: same page, "Cannondale C1 Aero 40 Carbon V2, 365mm, 0mm offset (44-54cm), 15mm offset (56-61cm)".
--
-- NOT PUBLISHED, left empty (the default rules on the Assumptions page apply where they exist):
--   * Stem height, spacers (maximum and as shipped), seatpost minimum insertion: default rules apply.
-- ONE-PIECE COCKPIT NOT LOADED: the LAB71 versions ship with the one-piece SystemBar Road bar/stem (90 to 110 mm); only the
-- separate C1 Conceal stem (EVO 1 to 5, Hi-Mod) is loaded here, as agreed.
-- Safe to rerun: rows are updated or inserted if missing. A value changed on the Assumptions page
-- (manufacturer_specs->'user_values') is never overwritten.

BEGIN;

INSERT INTO brands (name) VALUES ('Cannondale') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'SuperSix EVO Gen 5', 2026, 'SuperSix EVO', 'road', 'race',
           'https://www.cannondale.com/en-eu/bikes/road/race/supersix-evo/supersix-evo-lab71-smu', NOW(), FALSE,
           '{"product_name": "SuperSix EVO (Gen 5)", "geometry_source": "cannondale.com geometry table image (LAB71 and EVO 4 pages)", "notes": "The EVO 6 page shows an older (cy23) table and is not covered."}'::jsonb
    FROM brands b WHERE b.name = 'Cannondale'
    ON CONFLICT (brand_id, model, model_year) DO UPDATE SET
        family = EXCLUDED.family, category = EXCLUDED.category, type = EXCLUDED.type,
        source_url = EXCLUDED.source_url, manufacturer_specs = EXCLUDED.manufacturer_specs
    RETURNING id
),
size_data (size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg, seat_tube_length_mm,
           head_tube_length_mm, effective_top_tube_mm, wheelbase_mm, chainstay_length_mm,
           bottom_bracket_drop_mm) AS (
    VALUES
        ('44', 495, 373, 70.9, 74.5, 400, 89, 510, 980, 410, 74),
        ('48', 508, 376, 71.2, 74.0, 429, 101, 522, 985, 410, 74),
        ('50', 520, 379, 71.2, 74.0, 448, 114, 529, 993, 410, 74),
        ('52', 532, 383, 71.2, 74.0, 467, 130, 536, 1002, 410, 72),
        ('54', 545, 387, 71.2, 74.0, 490, 143, 544, 1010, 410, 72),
        ('56', 565, 393, 73.0, 73.5, 510, 154, 560, 995, 410, 72),
        ('58', 585, 398, 73.0, 73.0, 532, 178, 577, 1007, 410, 69),
        ('61', 615, 406, 73.0, 72.5, 570, 209, 600, 1024, 410, 69)
)
INSERT INTO frame_sizes (frame_id, size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg,
                         seat_tube_length_mm, head_tube_length_mm, effective_top_tube_mm, wheelbase_mm,
                         chainstay_length_mm, bottom_bracket_drop_mm,
                         source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, s.size, s.stack_mm, s.reach_mm, s.head_tube_angle_deg, s.seat_tube_angle_deg,
       s.seat_tube_length_mm::double precision, s.head_tube_length_mm, s.effective_top_tube_mm, s.wheelbase_mm,
       s.chainstay_length_mm, s.bottom_bracket_drop_mm::double precision,
       'https://www.cannondale.com/en-eu/bikes/road/race/supersix-evo/supersix-evo-lab71-smu', NOW(), FALSE,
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
SELECT b.id, 'C1 Conceal stem', v.length_mm, -6.0,
       'https://www.cannondale.com/en-eu/bikes/road/race/supersix-evo/supersix-evo-4-smu', NOW(), FALSE, '{"clamp_diameter_mm": 31.8, "note": "Alloy. Height not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (80.0), (90.0), (100.0), (110.0)) AS v(length_mm)
WHERE b.name = 'Cannondale'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'C1 Conceal stem' AND s.length_mm = v.length_mm);

-- Seatpost: one row per length. Minimum insertion is not published (the default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'C1 Aero 40 Carbon V2 seatpost, 0 mm offset', 0.0, v.length_mm, NULL,
       'https://www.cannondale.com/en-eu/bikes/road/race/supersix-evo/supersix-evo-4-smu', NOW(), FALSE, '{"note": "Used on sizes 44 to 54. Minimum insertion not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (365.0)) AS v(length_mm)
WHERE b.name = 'Cannondale'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'C1 Aero 40 Carbon V2 seatpost, 0 mm offset' AND s.length_mm = v.length_mm);

-- Seatpost: one row per length. Minimum insertion is not published (the default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'C1 Aero 40 Carbon V2 seatpost, 15 mm offset', 15.0, v.length_mm, NULL,
       'https://www.cannondale.com/en-eu/bikes/road/race/supersix-evo/supersix-evo-4-smu', NOW(), FALSE, '{"note": "Used on sizes 56 to 61. Minimum insertion not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (365.0)) AS v(length_mm)
WHERE b.name = 'Cannondale'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'C1 Aero 40 Carbon V2 seatpost, 15 mm offset' AND s.length_mm = v.length_mm);

-- Factory stem and seatpost per size.
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, stem_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - C1 Conceal stem', 'CD-EVO5-STOCK', st.id, sp.id,
       'https://www.cannondale.com/en-eu/bikes/road/race/supersix-evo/supersix-evo-4-smu', NOW(), FALSE,
       'Factory stem and seatpost per size (SuperSix EVO 4 spec).',
       jsonb_build_object('stem_model', st.model, 'stem_length_mm', st.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('44', 80.0, 365.0, 'C1 Aero 40 Carbon V2 seatpost, 0 mm offset'), ('48', 90.0, 365.0, 'C1 Aero 40 Carbon V2 seatpost, 0 mm offset'), ('50', 90.0, 365.0, 'C1 Aero 40 Carbon V2 seatpost, 0 mm offset'), ('52', 90.0, 365.0, 'C1 Aero 40 Carbon V2 seatpost, 0 mm offset'), ('54', 100.0, 365.0, 'C1 Aero 40 Carbon V2 seatpost, 0 mm offset'), ('56', 100.0, 365.0, 'C1 Aero 40 Carbon V2 seatpost, 15 mm offset'), ('58', 110.0, 365.0, 'C1 Aero 40 Carbon V2 seatpost, 15 mm offset'), ('61', 110.0, 365.0, 'C1 Aero 40 Carbon V2 seatpost, 15 mm offset')) AS v(size, stem_length_mm, post_length_mm, post_model) ON v.size = fs.size
JOIN stems st ON st.brand_id = b.id AND st.model = 'C1 Conceal stem' AND st.length_mm = v.stem_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = v.post_model AND sp.length_mm = v.post_length_mm
WHERE b.name = 'Cannondale' AND f.model = 'SuperSix EVO Gen 5' AND f.model_year = 2026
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
WHERE b.name = 'Cannondale' AND f.model = 'SuperSix EVO Gen 5' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - C1 Conceal stem'
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

COMMIT;
