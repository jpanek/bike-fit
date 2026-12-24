-- File: seed_canyon_endurace_cf_2026.sql
-- Purpose: Load the 2026 Canyon Endurace CF frame, sizes, stock ST0035 stems,
--          HB0076 handlebars, SP0057 seatpost, factory configurations, and fitments.
-- Source geometry: https://www.canyon.com/en-us/productpdf/geometry/?pid=4627
-- Representative build: Endurace CF 7 (Shimano 105 mechanical).
--
-- This seed is safe to rerun. It reuses existing Canyon component records where
-- possible and updates the frame/size/configuration/fitment records.

BEGIN;

-- -----------------------------------------------------------------------------
-- 1. Brand, frame model, and frame sizes
-- -----------------------------------------------------------------------------

INSERT INTO brands (name)
VALUES ('Canyon')
ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (
        brand_id,
        model,
        model_year,
        family,
        category,
        type,
        source_url,
        last_verified_at,
        verified,
        manufacturer_specs
    )
    SELECT
        b.id,
        'Endurace CF',
        2026,
        'Endurace',
        'road',
        'endurance',
        'https://www.canyon.com/en-us/productpdf/geometry/?pid=4627',
        NOW(),
        TRUE,
        '{
            "product_name": "Endurace CF 7",
            "product_id": 4627,
            "groupset": "Shimano 105 R7100 mechanical",
            "model_year_basis": "2026 Endurace range",
            "model_year_source": "https://d21buns5ku92am.cloudfront.net/69671/documents/62189-1775585884-canyon-presskit-endurace-cfr-2026-4fe444.pdf"
        }'::jsonb
    FROM brands b
    WHERE b.name = 'Canyon'
    ON CONFLICT (brand_id, model, model_year)
    DO UPDATE SET
        family = EXCLUDED.family,
        category = EXCLUDED.category,
        type = EXCLUDED.type,
        source_url = EXCLUDED.source_url,
        last_verified_at = EXCLUDED.last_verified_at,
        verified = EXCLUDED.verified,
        manufacturer_specs = EXCLUDED.manufacturer_specs
    RETURNING id
),
size_data (
    size,
    body_height_cm,
    seat_height_mm,
    seat_tube_length_mm,
    top_tube_length_mm,
    head_tube_length_mm,
    head_tube_angle_deg,
    seat_tube_angle_deg,
    chainstay_length_mm,
    wheelbase_mm,
    stack_mm,
    reach_mm,
    standover_height_mm,
    effective_stack_mm,
    effective_reach_mm,
    stem_length_mm,
    handlebar_width_mm,
    crank_length_mm
) AS (
    VALUES
        ('2XS', '≤ 165',    '623 - 723', 432.0, 537.0, 104.0, 70.3, 73.5, 420.0, 1006.0, 525.0, 382.0, 734.0, 619.0, 501.0,  70.0, 380.0, 160.0),
        ('XS',  '165 - 171', '653 - 753', 462.0, 547.0, 123.0, 71.0,  73.5, 420.0, 1010.0, 545.0, 386.0, 763.0, 639.0, 516.0,  80.0, 380.0, 160.0),
        ('S',   '171 - 178', '683 - 783', 492.0, 557.0, 139.0, 71.8,  73.5, 420.0, 1013.0, 563.0, 390.0, 788.0, 656.0, 531.0,  90.0, 400.0, 165.0),
        ('M',   '178 - 185', '713 - 813', 522.0, 565.0, 158.0, 72.5,  73.5, 420.0, 1014.0, 584.0, 392.0, 815.0, 677.0, 544.0, 100.0, 420.0, 165.0),
        ('L',   '185 - 192', '743 - 843', 552.0, 580.0, 180.0, 72.5,  73.5, 420.0, 1030.0, 605.0, 401.0, 840.0, 699.0, 563.0, 110.0, 420.0, 170.0),
        ('XL',  '192 - 198', '773 - 873', 582.0, 596.0, 204.0, 72.8,  73.5, 420.0, 1043.0, 629.0, 409.0, 867.0, 724.0, 582.0, 120.0, 440.0, 170.0),
        ('2XL', '≥ 198',     '803 - 903', 612.0, 619.0, 226.0, 72.8,  73.5, 420.0, 1067.0, 649.0, 427.0, 891.0, 744.0, 599.0, 120.0, 440.0, 170.0)
)
INSERT INTO frame_sizes (
    frame_id,
    size,
    stack_mm,
    reach_mm,
    head_tube_angle_deg,
    head_tube_length_mm,
    seat_tube_angle_deg,
    seat_tube_length_mm,
    effective_stack_mm,
    effective_reach_mm,
    wheelbase_mm,
    chainstay_length_mm,
    max_spacer_height_mm,
    source_url,
    last_verified_at,
    verified,
    manufacturer_specs
)
SELECT
    f.id,
    s.size,
    s.stack_mm,
    s.reach_mm,
    s.head_tube_angle_deg,
    s.head_tube_length_mm,
    s.seat_tube_angle_deg,
    s.seat_tube_length_mm,
    s.effective_stack_mm,
    s.effective_reach_mm,
    s.wheelbase_mm,
    s.chainstay_length_mm,
    18,
    'https://www.canyon.com/en-us/productpdf/geometry/?pid=4627',
    NOW(),
    TRUE,
    jsonb_build_object(
        'Body Height in cm', s.body_height_cm,
        'Seat Height in mm (a)', s.seat_height_mm,
        'Seat Tube Length in mm (b)', s.seat_tube_length_mm,
        'Top Tube Length in mm (c)', s.top_tube_length_mm,
        'Head Tube Length in mm (d)', s.head_tube_length_mm,
        'Head Tube Angle (e)', s.head_tube_angle_deg,
        'Seat Tube Angle (f)', s.seat_tube_angle_deg,
        'Chainstay Length in mm (g)', s.chainstay_length_mm,
        'Wheel Base in mm (h)', s.wheelbase_mm,
        'Stack in mm (i)', s.stack_mm,
        'Reach in mm (j)', s.reach_mm,
        'Stand-over Height in mm (k)', s.standover_height_mm,
        'Bottom Bracket Offset in mm (l)', 74,
        'Effective Stack in mm (o)', s.effective_stack_mm,
        'Effective Reach in mm (p)', s.effective_reach_mm,
        'Spacer in mm', 18,
        'Stem Length in mm', s.stem_length_mm,
        'Handlebar Width in mm', s.handlebar_width_mm,
        'Crank Length in mm', s.crank_length_mm,
        'Chainring size', '50/34',
        'Seat Post Diameter in mm', 27.2,
        'Seat Post Length in mm', 350,
        'Maximum Seat Post Insertion Depth in mm', 207,
        'Minimum Seat Post Insertion Depth in mm', 107,
        'Wheel Size', '28"',
        'Disc Size in mm', '160 / 160'
    )
FROM frame_row f
CROSS JOIN size_data s
ON CONFLICT (frame_id, size)
DO UPDATE SET
    stack_mm = CASE WHEN frame_sizes.manufacturer_specs->'user_values' ? 'stack_mm'
                    THEN frame_sizes.stack_mm ELSE EXCLUDED.stack_mm END,
    reach_mm = EXCLUDED.reach_mm,
    head_tube_angle_deg = EXCLUDED.head_tube_angle_deg,
    head_tube_length_mm = EXCLUDED.head_tube_length_mm,
    seat_tube_angle_deg = EXCLUDED.seat_tube_angle_deg,
    seat_tube_length_mm = EXCLUDED.seat_tube_length_mm,
    effective_stack_mm = EXCLUDED.effective_stack_mm,
    effective_reach_mm = EXCLUDED.effective_reach_mm,
    wheelbase_mm = EXCLUDED.wheelbase_mm,
    chainstay_length_mm = EXCLUDED.chainstay_length_mm,
    max_spacer_height_mm = EXCLUDED.max_spacer_height_mm,
    source_url = EXCLUDED.source_url,
    last_verified_at = EXCLUDED.last_verified_at,
    verified = EXCLUDED.verified,
    manufacturer_specs = EXCLUDED.manufacturer_specs ||
        (SELECT COALESCE(jsonb_object_agg(k, v), '{}'::jsonb)
                          FROM jsonb_each(frame_sizes.manufacturer_specs) AS t(k, v)
                          WHERE k IN ('estimated_fields', 'doubted_fields', 'user_values'));

-- -----------------------------------------------------------------------------
-- 2. ST0035 stem variants
-- -----------------------------------------------------------------------------

UPDATE stems s
SET
    source_url = 'https://www.canyon.com/en-us/road-bikes/endurance-bikes/endurace/cf/endurace-cf-7/4627.html',
    last_verified_at = NOW(),
    verified = TRUE,
    manufacturer_specs = s.manufacturer_specs || '{
        "material": "Aluminium (AL)",
        "fork_steerer_diameter_in": 1.25,
        "clamp_diameter_mm": 31.8
    }'::jsonb
FROM brands b
WHERE s.brand_id = b.id
  AND b.name = 'Canyon'
  AND s.model = 'ST0035';

INSERT INTO stems (
    brand_id,
    model,
    length_mm,
    source_url,
    last_verified_at,
    verified,
    manufacturer_specs
)
SELECT
    b.id,
    'ST0035',
    v.length_mm,
    'https://www.canyon.com/en-us/road-bikes/endurance-bikes/endurace/cf/endurace-cf-7/4627.html',
    NOW(),
    TRUE,
    '{
        "material": "Aluminium (AL)",
        "fork_steerer_diameter_in": 1.25,
        "clamp_diameter_mm": 31.8
    }'::jsonb
FROM brands b
CROSS JOIN (VALUES (70.0), (80.0), (90.0), (100.0), (110.0), (120.0)) AS v(length_mm)
WHERE b.name = 'Canyon'
  AND NOT EXISTS (
      SELECT 1
      FROM stems s
      WHERE s.brand_id = b.id
        AND s.model = 'ST0035'
        AND s.length_mm = v.length_mm
  );

-- -----------------------------------------------------------------------------
-- 3. HB0076 Ergo handlebar variants
-- -----------------------------------------------------------------------------

UPDATE handlebars h
SET
    clamp_diameter_mm = 31.8,
    source_url = 'https://www.canyon.com/en-us/road-bikes/endurance-bikes/endurace/cf/endurace-cf-7/4627.html',
    last_verified_at = NOW(),
    verified = TRUE,
    manufacturer_specs = h.manufacturer_specs || '{
        "clamp_diameter_mm": 31.8
    }'::jsonb
FROM brands b
WHERE h.brand_id = b.id
  AND b.name = 'Canyon'
  AND h.model = 'HB0076 Ergo';

INSERT INTO handlebars (
    brand_id,
    model,
    width_mm,
    clamp_diameter_mm,
    source_url,
    last_verified_at,
    verified,
    manufacturer_specs
)
SELECT
    b.id,
    'HB0076 Ergo',
    v.width_mm,
    31.8,
    'https://www.canyon.com/en-us/road-bikes/endurance-bikes/endurace/cf/endurace-cf-7/4627.html',
    NOW(),
    TRUE,
    '{"clamp_diameter_mm": 31.8}'::jsonb
FROM brands b
CROSS JOIN (VALUES (380.0), (400.0), (420.0), (440.0)) AS v(width_mm)
WHERE b.name = 'Canyon'
  AND NOT EXISTS (
      SELECT 1
      FROM handlebars h
      WHERE h.brand_id = b.id
        AND h.model = 'HB0076 Ergo'
        AND h.width_mm = v.width_mm
  );

-- -----------------------------------------------------------------------------
-- 4. SP0057 VCLS seatpost
-- -----------------------------------------------------------------------------

UPDATE seatposts sp
SET
    offset_mm = 20,
    length_mm = 350,
    diameter_mm = 27.2,
    min_insertion_mm = 107,
    max_insertion_mm = 207,
    source_url = 'https://www.canyon.com/en-us/road-bikes/endurance-bikes/endurace/cf/endurace-cf-7/4627.html',
    last_verified_at = NOW(),
    verified = TRUE,
    manufacturer_specs = sp.manufacturer_specs || '{
        "material": "Carbon (CF)",
        "weight_g": 265,
        "setback_mm": 20,
        "seatpost_diameter_mm": 27.2,
        "minimum_insertion_depth_mm": 107,
        "maximum_insertion_depth_mm": 207
    }'::jsonb
FROM brands b
WHERE sp.brand_id = b.id
  AND b.name = 'Canyon'
  AND sp.model = 'SP0057 VCLS';

INSERT INTO seatposts (
    brand_id,
    model,
    offset_mm,
    length_mm,
    max_extension_mm,
    diameter_mm,
    min_insertion_mm,
    max_insertion_mm,
    source_url,
    last_verified_at,
    verified,
    manufacturer_specs
)
SELECT
    b.id,
    'SP0057 VCLS',
    20,
    350,
    NULL,
    27.2,
    107,
    207,
    'https://www.canyon.com/en-us/road-bikes/endurance-bikes/endurace/cf/endurace-cf-7/4627.html',
    NOW(),
    TRUE,
    '{
        "material": "Carbon (CF)",
        "weight_g": 265,
        "setback_mm": 20,
        "seatpost_diameter_mm": 27.2,
        "minimum_insertion_depth_mm": 107,
        "maximum_insertion_depth_mm": 207
    }'::jsonb
FROM brands b
WHERE b.name = 'Canyon'
  AND NOT EXISTS (
      SELECT 1
      FROM seatposts sp
      WHERE sp.brand_id = b.id
        AND sp.model = 'SP0057 VCLS'
        AND sp.length_mm = 350
  );

-- -----------------------------------------------------------------------------
-- 5. Factory configuration per frame size
-- -----------------------------------------------------------------------------

INSERT INTO factory_configurations (
    frame_size_id,
    configuration_name,
    configuration_code,
    stem_id,
    handlebar_id,
    seatpost_id,
    source_url,
    last_verified_at,
    verified,
    notes,
    manufacturer_specs
)
SELECT
    fs.id,
    'Stock - ST0035 + HB0076 Ergo',
    'ST0035-HB0076',
    st.id,
    hb.id,
    sp.id,
    'https://www.canyon.com/en-us/productpdf/geometry/?pid=4627',
    NOW(),
    TRUE,
    'Factory stem, handlebar, and seatpost configuration for this frame size.',
    jsonb_build_object(
        'stem_model', st.model,
        'stem_length_mm', st.length_mm,
        'handlebar_model', hb.model,
        'handlebar_width_mm', hb.width_mm,
        'seatpost_model', sp.model,
        'seatpost_length_mm', sp.length_mm
    )
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (
    VALUES
        ('2XS',  70.0, 380.0),
        ('XS',   80.0, 380.0),
        ('S',    90.0, 400.0),
        ('M',   100.0, 420.0),
        ('L',   110.0, 420.0),
        ('XL',  120.0, 440.0),
        ('2XL', 120.0, 440.0)
) AS v(size, stem_length_mm, handlebar_width_mm) ON v.size = fs.size
JOIN stems st
    ON st.brand_id = b.id
   AND st.model = 'ST0035'
   AND st.length_mm = v.stem_length_mm
JOIN handlebars hb
    ON hb.brand_id = b.id
   AND hb.model = 'HB0076 Ergo'
   AND hb.width_mm = v.handlebar_width_mm
JOIN seatposts sp
    ON sp.brand_id = b.id
   AND sp.model = 'SP0057 VCLS'
   AND sp.length_mm = 350
WHERE b.name = 'Canyon'
  AND f.model = 'Endurace CF'
  AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name)
DO UPDATE SET
    configuration_code = EXCLUDED.configuration_code,
    stem_id = EXCLUDED.stem_id,
    handlebar_id = EXCLUDED.handlebar_id,
    seatpost_id = EXCLUDED.seatpost_id,
    source_url = EXCLUDED.source_url,
    last_verified_at = EXCLUDED.last_verified_at,
    verified = EXCLUDED.verified,
    notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

-- -----------------------------------------------------------------------------
-- 6. Stock compatibility
-- Stem and handlebar compatibility is size-specific; seatpost is frame-level.
-- -----------------------------------------------------------------------------

INSERT INTO frame_component_fitments (
    frame_size_id,
    stem_id,
    status,
    notes,
    source_url,
    last_verified_at,
    verified,
    manufacturer_specs
)
SELECT
    fc.frame_size_id,
    fc.stem_id,
    'stock',
    'Factory-supplied ST0035 stem for this frame size.',
    fc.source_url,
    NOW(),
    TRUE,
    jsonb_build_object('stem_model', st.model, 'stem_length_mm', st.length_mm)
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
JOIN stems st ON st.id = fc.stem_id
WHERE b.name = 'Canyon'
  AND f.model = 'Endurace CF'
  AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - ST0035 + HB0076 Ergo'
ON CONFLICT (frame_size_id, stem_id)
WHERE frame_size_id IS NOT NULL
  AND stem_id IS NOT NULL
DO UPDATE SET
    status = EXCLUDED.status,
    notes = EXCLUDED.notes,
    source_url = EXCLUDED.source_url,
    last_verified_at = EXCLUDED.last_verified_at,
    verified = EXCLUDED.verified,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (
    frame_size_id,
    handlebar_id,
    status,
    notes,
    source_url,
    last_verified_at,
    verified,
    manufacturer_specs
)
SELECT
    fc.frame_size_id,
    fc.handlebar_id,
    'stock',
    'Factory-supplied HB0076 Ergo handlebar for this frame size.',
    fc.source_url,
    NOW(),
    TRUE,
    jsonb_build_object('handlebar_model', hb.model, 'handlebar_width_mm', hb.width_mm)
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
JOIN handlebars hb ON hb.id = fc.handlebar_id
WHERE b.name = 'Canyon'
  AND f.model = 'Endurace CF'
  AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - ST0035 + HB0076 Ergo'
ON CONFLICT (frame_size_id, handlebar_id)
WHERE frame_size_id IS NOT NULL
  AND handlebar_id IS NOT NULL
DO UPDATE SET
    status = EXCLUDED.status,
    notes = EXCLUDED.notes,
    source_url = EXCLUDED.source_url,
    last_verified_at = EXCLUDED.last_verified_at,
    verified = EXCLUDED.verified,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (
    frame_id,
    seatpost_id,
    status,
    notes,
    source_url,
    last_verified_at,
    verified,
    manufacturer_specs
)
SELECT DISTINCT
    f.id,
    fc.seatpost_id,
    'stock',
    'Factory-supplied SP0057 VCLS seatpost.',
    fc.source_url,
    NOW(),
    TRUE,
    jsonb_build_object(
        'seatpost_model', sp.model,
        'offset_mm', sp.offset_mm,
        'length_mm', sp.length_mm,
        'diameter_mm', sp.diameter_mm,
        'min_insertion_mm', sp.min_insertion_mm,
        'max_insertion_mm', sp.max_insertion_mm
    )
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
JOIN seatposts sp ON sp.id = fc.seatpost_id
WHERE b.name = 'Canyon'
  AND f.model = 'Endurace CF'
  AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - ST0035 + HB0076 Ergo'
ON CONFLICT (frame_id, seatpost_id)
WHERE frame_id IS NOT NULL
  AND seatpost_id IS NOT NULL
DO UPDATE SET
    status = EXCLUDED.status,
    notes = EXCLUDED.notes,
    source_url = EXCLUDED.source_url,
    last_verified_at = EXCLUDED.last_verified_at,
    verified = EXCLUDED.verified,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

COMMIT;
