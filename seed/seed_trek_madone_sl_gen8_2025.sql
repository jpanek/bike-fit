-- File: seed_trek_madone_sl_gen8_2025.sql
-- Purpose: Load the Trek Madone SL Gen 8 (2025): frame sizes, the RCS Pro Blendr stems,
--          the factory stem per size, and the seat mast caps with their saddle rail height ranges.
-- Sources: Frame numbers: https://bikeinsights.com/bikes/5afb497d4cb7640014ce45e3-trek-bikes-madone?version=2025 (Madone SL; same numbers as the SLR table on Trek's
--          own page https://www.trekbikes.com/us/en_US/bikes/road-bikes/performance-road-bikes/madone/p/46707/, which also gives the rail heights).
--
-- NOT PUBLISHED BY TREK, assumed by Juraj on 24 December 2026 (listed on the Assumptions page):
--   * stem height 20 mm: clamp 40 mm tall, headset bearing cover 0 mm, so the stem's centre
--     is 20 mm above the frame top before spacers. Trek's FAQ mentions a bearing cover, so
--     the real value may be larger.
--   * stock spacers 35 mm: the SLR ships with 35; the SL's amount was not found.
--
-- Needs sql/migrate_seat_masts.sql (stock_spacer_mm, seat_masts) and the 'family' column.
-- Safe to rerun: rows are updated in place. A value Juraj has changed on the Assumptions page
-- (manufacturer_specs->'user_values') is never overwritten.

BEGIN;

INSERT INTO brands (name) VALUES ('Trek') ON CONFLICT (name) DO NOTHING;

-- -----------------------------------------------------------------------------
-- 1. Frame and sizes
-- -----------------------------------------------------------------------------

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'Madone SL Gen 8', 2025, 'Madone', 'road', 'aero',
           'https://bikeinsights.com/bikes/5afb497d4cb7640014ce45e3-trek-bikes-madone?version=2025', NOW(), FALSE,
           '{"product_name": "Madone SL Gen 8",
             "geometry_source": "bikeinsights.com (Madone SL); the same numbers as the Madone SLR table on trekbikes.com",
             "headset": "RCS Pro",
             "notes": "Seat mast; all sizes ship with the short 0 mm offset mast cap (Trek Madone Gen 8 FAQ)."}'::jsonb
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
        ('XS', 507, 370, 71.6, 73.8, 404, 100, 517, 971, 410, 72),
        ('S', 530, 378, 72.2, 73.8, 440, 121, 532, 976, 410, 72),
        ('M', 546, 384, 72.9, 73.6, 476, 136, 545, 981, 410, 70),
        ('ML', 562, 389, 73.5, 73.4, 512, 150, 557, 980, 410, 70),
        ('L', 582, 394, 73.8, 73.4, 548, 172, 568, 990, 411, 68),
        ('XL', 610, 402, 73.9, 73.4, 609, 201, 584, 1007, 412, 68)
)
INSERT INTO frame_sizes (frame_id, size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg,
                         seat_tube_length_mm, head_tube_length_mm, effective_top_tube_mm, wheelbase_mm,
                         chainstay_length_mm, bottom_bracket_drop_mm, max_spacer_height_mm, stock_spacer_mm,
                         source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, s.size, s.stack_mm, s.reach_mm, s.head_tube_angle_deg, s.seat_tube_angle_deg,
       s.seat_tube_length_mm, s.head_tube_length_mm, s.effective_top_tube_mm, s.wheelbase_mm,
       s.chainstay_length_mm, s.bottom_bracket_drop_mm, 40, NULL,
       'https://bikeinsights.com/bikes/5afb497d4cb7640014ce45e3-trek-bikes-madone?version=2025', NOW(), FALSE,
       jsonb_build_object(
           'max_spacer_note', 'Trek: at most 40 mm of spacers under the stem, in 5 mm steps',
           'stock_spacer_note', 'Trek does not publish how many spacers the SL ships with, so the default rule applies (30 mm, never above the maximum).')
FROM frame_row f CROSS JOIN size_data s
ON CONFLICT (frame_id, size) DO UPDATE SET
    stack_mm = EXCLUDED.stack_mm, reach_mm = EXCLUDED.reach_mm,
    head_tube_angle_deg = EXCLUDED.head_tube_angle_deg, seat_tube_angle_deg = EXCLUDED.seat_tube_angle_deg,
    seat_tube_length_mm = EXCLUDED.seat_tube_length_mm, head_tube_length_mm = EXCLUDED.head_tube_length_mm,
    effective_top_tube_mm = EXCLUDED.effective_top_tube_mm, wheelbase_mm = EXCLUDED.wheelbase_mm,
    chainstay_length_mm = EXCLUDED.chainstay_length_mm, bottom_bracket_drop_mm = EXCLUDED.bottom_bracket_drop_mm,
    max_spacer_height_mm = EXCLUDED.max_spacer_height_mm,
    stock_spacer_mm = CASE WHEN frame_sizes.manufacturer_specs->'user_values' ? 'stock_spacer_mm'
                           THEN frame_sizes.stock_spacer_mm ELSE EXCLUDED.stock_spacer_mm END,
    source_url = EXCLUDED.source_url,
    manufacturer_specs = EXCLUDED.manufacturer_specs ||
        (SELECT COALESCE(jsonb_object_agg(k, v), '{}'::jsonb)
         FROM jsonb_each(frame_sizes.manufacturer_specs) AS t(k, v) WHERE k = 'user_values');

-- -----------------------------------------------------------------------------
-- 2. RCS Pro Blendr stem, -7 degrees, 31.8 mm clamp, 60 to 130 mm in 10 mm steps
-- -----------------------------------------------------------------------------

INSERT INTO stems (brand_id, model, length_mm, angle_deg, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'RCS Pro Blendr', v.length_mm, -7,
       'https://www.trekbikes.com/equipment/cycling-components/bike-stems-accessories/bike-stems/trek-rcs-pro-blendr-stem/p/69283/',
       NOW(), TRUE, '{"clamp_diameter_mm": 31.8, "angle_note": "-7 degree version only; a +7 degree version exists and is not used"}'::jsonb
FROM brands b
CROSS JOIN (VALUES (60.0), (70.0), (80.0), (90.0), (100.0), (110.0), (120.0), (130.0)) AS v(length_mm)
WHERE b.name = 'Trek'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'RCS Pro Blendr' AND s.length_mm = v.length_mm);

-- The one assumed number: height from the frame top to the stem's centre, spacers not included.
UPDATE stems s SET
    height_mm = CASE WHEN s.manufacturer_specs->'user_values' ? 'height_mm' THEN s.height_mm ELSE 20 END,
    manufacturer_specs = s.manufacturer_specs || jsonb_build_object(
        'estimated_fields', jsonb_build_object(
            'status', 'assumption, not published by Trek',
            'set_by', 'Juraj', 'set_on', '2026-12-24', 'method', 'the Assumptions page',
            'height_mm', jsonb_build_object(
                'value', 20,
                'basis', 'Clamp about 40 mm tall (Juraj, from the picture), headset bearing cover taken as 0 mm: the stem centre is 20 mm above the frame top. Trek''s FAQ mentions a bearing cover (RCS Pro), so the real value may be larger.',
                'meaning', 'Frame top to the stem centre line at the steerer, spacers not included.')))
FROM brands b
WHERE s.brand_id = b.id AND b.name = 'Trek' AND s.model = 'RCS Pro Blendr'
;

-- -----------------------------------------------------------------------------
-- 3. Factory stem per size
-- -----------------------------------------------------------------------------

INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, stem_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - RCS Pro Blendr stem', 'RCS-PRO-BLENDR', st.id,
       'https://bikeinsights.com/bikes/5afb497d4cb7640014ce45e3-trek-bikes-madone?version=2025', NOW(), FALSE,
       'Factory stem for this size (Madone SL Gen 8). Trek publishes no stem height.',
       jsonb_build_object('stem_model', st.model, 'stem_length_mm', st.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES
        ('XS', 80.0),
        ('S', 90.0),
        ('M', 90.0),
        ('ML', 100.0),
        ('L', 100.0),
        ('XL', 110.0)
) AS v(size, stem_length_mm) ON v.size = fs.size
JOIN stems st ON st.brand_id = b.id AND st.model = 'RCS Pro Blendr' AND st.length_mm = v.stem_length_mm
WHERE b.name = 'Trek' AND f.model = 'Madone SL Gen 8' AND f.model_year = 2025
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    stem_id = EXCLUDED.stem_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.stem_id, 'stock', 'Factory RCS Pro Blendr stem for this size.', fc.source_url, NOW(), FALSE,
       jsonb_build_object('stem_model', st.model, 'stem_length_mm', st.length_mm)
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
JOIN stems st ON st.id = fc.stem_id
WHERE b.name = 'Trek' AND f.model = 'Madone SL Gen 8' AND f.model_year = 2025
  AND fc.configuration_name = 'Stock - RCS Pro Blendr stem'
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- -----------------------------------------------------------------------------
-- 4. Seat mast caps and their saddle rail height ranges (Trek's geometry table, cm turned to mm)
--    Measured from the bottom bracket along the seat tube line (the table's minimum grows by
--    exactly the seat tube length from size to size). The two caps above have 0 mm offset.
-- -----------------------------------------------------------------------------

INSERT INTO seat_masts (frame_size_id, name, offset_mm, rail_height_min_mm, rail_height_max_mm, is_stock, source_url, notes)
SELECT fs.id, c.name, 0, CASE c.name WHEN 'short seat mast cap' THEN v.s_min ELSE v.t_min END,
       CASE c.name WHEN 'short seat mast cap' THEN v.s_max ELSE v.t_max END,
       c.name = 'short seat mast cap', 'https://www.trekbikes.com/us/en_US/bikes/road-bikes/performance-road-bikes/madone/p/46707/',
       'Saddle rail height range from Trek''s Madone SL geometry table (checked by Juraj, 25 December 2026; the same numbers as the SLR table on trekbikes.com). All sizes ship with the short 0 mm cap (Madone Gen 8 FAQ, UK page).'
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES
        ('XS', 549, 612, 592, 654),
        ('S', 585, 648, 628, 690),
        ('M', 621, 684, 664, 726),
        ('ML', 657, 720, 700, 762),
        ('L', 693, 756, 736, 798),
        ('XL', 754, 817, 797, 859)
) AS v(size, s_min, s_max, t_min, t_max) ON v.size = fs.size
CROSS JOIN (VALUES ('short seat mast cap'), ('tall seat mast cap')) AS c(name)
WHERE b.name = 'Trek' AND f.model = 'Madone SL Gen 8' AND f.model_year = 2025
ON CONFLICT (frame_size_id, name) DO UPDATE SET
    offset_mm = EXCLUDED.offset_mm, rail_height_min_mm = EXCLUDED.rail_height_min_mm,
    rail_height_max_mm = EXCLUDED.rail_height_max_mm, is_stock = EXCLUDED.is_stock,
    source_url = EXCLUDED.source_url, notes = EXCLUDED.notes;

-- The 20 mm offset versions of both masts (Trek sells the Madone Gen 8 seat post, W5316714, as
-- 150 mm and 190 mm long, each with 0 or 20 mm offset). The short one is the 150 mm post, the long
-- one the 190 mm post. Trek's table gives the rail heights only for the 0 mm masts; that an offset
-- mast has the same range is OUR INFERENCE (same length, the clamp only sits further back).
INSERT INTO seat_masts (frame_size_id, name, offset_mm, rail_height_min_mm, rail_height_max_mm, is_stock, source_url, notes)
SELECT fs.id, c.name, 20, CASE c.name WHEN 'short seat mast cap, 20 mm offset' THEN v.s_min ELSE v.t_min END,
       CASE c.name WHEN 'short seat mast cap, 20 mm offset' THEN v.s_max ELSE v.t_max END,
       FALSE, 'https://www.trekbikes.com/gb/en_GB/p/W5316714',
       'Madone Gen 8 seat post, 20 mm offset, ' || CASE c.name WHEN 'short seat mast cap, 20 mm offset' THEN '150' ELSE '190' END
       || ' mm long. The rail height range is the one Trek gives for the 0 mm mast of the same length: our inference, not published.'
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES
        ('XS', 549, 612, 592, 654),
        ('S', 585, 648, 628, 690),
        ('M', 621, 684, 664, 726),
        ('ML', 657, 720, 700, 762),
        ('L', 693, 756, 736, 798),
        ('XL', 754, 817, 797, 859)
) AS v(size, s_min, s_max, t_min, t_max) ON v.size = fs.size
CROSS JOIN (VALUES ('short seat mast cap, 20 mm offset'), ('tall seat mast cap, 20 mm offset')) AS c(name)
WHERE b.name = 'Trek' AND f.model = 'Madone SL Gen 8' AND f.model_year = 2025
ON CONFLICT (frame_size_id, name) DO UPDATE SET
    offset_mm = EXCLUDED.offset_mm, rail_height_min_mm = EXCLUDED.rail_height_min_mm,
    rail_height_max_mm = EXCLUDED.rail_height_max_mm, is_stock = EXCLUDED.is_stock,
    source_url = EXCLUDED.source_url, notes = EXCLUDED.notes;

COMMIT;
