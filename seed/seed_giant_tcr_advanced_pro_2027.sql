-- File: seed_giant_tcr_advanced_pro_2027.sql
-- Purpose: Load the Giant TCR Advanced Pro (2027): frame sizes, Contact SL Aerolight stem stems and the factory stem per size.
-- Loaded once for every trim that shares this geometry: TCR Advanced Pro 0-Di2, 1-Di2 (read) and the other Pro trims; TCR Advanced SL frameset lists the same stack, reach, angles, head tube and wheelbase for S to L.
-- Sources (read on the brand's own pages on 26 December 2026):
--   * Frame numbers: https://www.giant-bicycles.com/ie/tcr-advanced-pro-1-di2-2027 (Sizing guide and geometry; the TCR Advanced Pro 0-Di2 page,
--     https://www.giant-bicycles.com/ie/tcr-advanced-pro-0-di2-2027, prints the same values). Sizes S, M, ML, L, XL.
--     Rows published: seat tube angle, top tube length, head tube length, head tube angle, wheelbase, chain stay length, stack, reach.
--     Giant's table has no seat tube length and no bottom bracket drop for the Pro.
--   * Stem: "Giant Contact SL Aerolight, -10 degree" (Pro 1-Di2 and 0-Di2 spec). Lengths 90/100/110/110 mm for S/M/ML/L come from the
--     stem row of the TCR Advanced SL frameset table (https://www.giant-bicycles.com/ie/tcr-advanced-sl-frameset); the Pro table has no
--     stem row, so no XL length is known.
--   * Seatpost: "Giant Variant, Composite Offset -5/+15mm" (an adjustable offset range, not one number): not loaded.
--
-- NOT PUBLISHED, left empty (the default rules on the Assumptions page apply where they exist):
--   * Seat tube length, bottom bracket drop, stem height, XL stem length, spacers, seatpost length and its setback in use.
-- KEPT OUT OF THE MATCHES: Giant does not publish the seat tube length of the TCR Advanced Pro (the seatpost slides into the seat tube, and the TCR Advanced SL frameset's 710 to 800 mm figures are for its integrated seatpost, which is not the same measure), so the saddle height can't be checked. Stack, reach and angles are loaded in full; the page shows the reason instead of a verdict.
-- The TCR Advanced SL has an integrated seatpost (frameset page: "Giant Integrated Seatpost, -5/+15mm offset") and is not loaded separately.
-- Safe to rerun: rows are updated or inserted if missing. A value changed on the Assumptions page
-- (manufacturer_specs->'user_values') is never overwritten.

BEGIN;

INSERT INTO brands (name) VALUES ('Giant') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'TCR Advanced Pro', 2027, 'TCR', 'road', 'race',
           'https://www.giant-bicycles.com/ie/tcr-advanced-pro-1-di2-2027', NOW(), FALSE,
           '{"product_name": "TCR Advanced Pro", "geometry_source": "giant-bicycles.com (Pro 1-Di2 and Pro 0-Di2 pages)", "notes": "Same geometry table as the TCR Advanced SL frameset for S to L. Variant seatpost with -5/+15 mm offset (not one number)."}'::jsonb
    FROM brands b WHERE b.name = 'Giant'
    ON CONFLICT (brand_id, model, model_year) DO UPDATE SET
        family = EXCLUDED.family, category = EXCLUDED.category, type = EXCLUDED.type,
        source_url = EXCLUDED.source_url, manufacturer_specs = EXCLUDED.manufacturer_specs
    RETURNING id
),
size_data (size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg, seat_tube_length_mm,
           head_tube_length_mm, effective_top_tube_mm, wheelbase_mm, chainstay_length_mm,
           bottom_bracket_drop_mm) AS (
    VALUES
        ('S', 528, 383, 72.3, 74.0, NULL, 130, 535, 977, 405, NULL),
        ('M', 545, 388, 73.0, 73.5, NULL, 145, 550, 980, 405, NULL),
        ('ML', 562, 393, 73.0, 73.0, NULL, 165, 565, 991, 405, NULL),
        ('L', 581, 402, 73.0, 73.0, NULL, 185, 580, 1006, 405, NULL),
        ('XL', 596, 412, 73.0, 72.5, NULL, 200, 600, 1020, 405, NULL)
)
INSERT INTO frame_sizes (frame_id, size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg,
                         seat_tube_length_mm, head_tube_length_mm, effective_top_tube_mm, wheelbase_mm,
                         chainstay_length_mm, bottom_bracket_drop_mm,
                         source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, s.size, s.stack_mm, s.reach_mm, s.head_tube_angle_deg, s.seat_tube_angle_deg,
       s.seat_tube_length_mm::double precision, s.head_tube_length_mm, s.effective_top_tube_mm, s.wheelbase_mm,
       s.chainstay_length_mm, s.bottom_bracket_drop_mm::double precision,
       'https://www.giant-bicycles.com/ie/tcr-advanced-pro-1-di2-2027', NOW(), FALSE,
       '{"spacer_note": "Spacer information not published.", "not_calculated": "Giant does not publish the seat tube length of the TCR Advanced Pro (the seatpost slides into the seat tube, and the TCR Advanced SL frameset''s 710 to 800 mm figures are for its integrated seatpost, which is not the same measure), so the saddle height can''t be checked"}'::jsonb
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
SELECT b.id, 'Contact SL Aerolight stem', v.length_mm, -10.0,
       'https://www.giant-bicycles.com/ie/tcr-advanced-sl-frameset', NOW(), FALSE, '{"note": "Giant Contact SL Aerolight, -10 degree. Height not published. Lengths from the SL frameset''s table (S 90, M 100, ML 110, L 110)."}'::jsonb
FROM brands b CROSS JOIN (VALUES (90.0), (100.0), (110.0)) AS v(length_mm)
WHERE b.name = 'Giant'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'Contact SL Aerolight stem' AND s.length_mm = v.length_mm);

-- Factory stem per size.
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, stem_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Contact SL Aerolight stem', 'GIANT-TCR-STOCK', st.id,
       'https://www.giant-bicycles.com/ie/tcr-advanced-sl-frameset', NOW(), FALSE,
       'Stem length per size from the TCR Advanced SL frameset''s table; XL not published.',
       jsonb_build_object('stem_model', st.model, 'stem_length_mm', st.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('S', 90.0), ('M', 100.0), ('ML', 110.0), ('L', 110.0)) AS v(size, stem_length_mm) ON v.size = fs.size
JOIN stems st ON st.brand_id = b.id AND st.model = 'Contact SL Aerolight stem' AND st.length_mm = v.stem_length_mm

WHERE b.name = 'Giant' AND f.model = 'TCR Advanced Pro' AND f.model_year = 2027
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    stem_id = EXCLUDED.stem_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.stem_id, 'stock', 'Factory stem for this size.', fc.source_url, NOW(), FALSE,
       jsonb_build_object('stem_length_mm', st.length_mm)
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
JOIN stems st ON st.id = fc.stem_id
WHERE b.name = 'Giant' AND f.model = 'TCR Advanced Pro' AND f.model_year = 2027
  AND fc.configuration_name = 'Stock - Contact SL Aerolight stem'
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

COMMIT;
