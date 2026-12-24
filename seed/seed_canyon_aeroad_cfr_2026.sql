-- File: seed_canyon_aeroad_cfr_2026.sql
-- Purpose: Load the Canyon Aeroad CFR 2026 frame, sizes, stock cockpits,
--          stock seatpost, factory configurations, and stock fitments.
-- Source: https://www.canyon.com/en-us/productpdf/geometry/?pid=4480&isComplexCustomization=false
--
-- This seed is safe to rerun. It updates existing frame/size/configuration/
-- fitment records and inserts missing component records.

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
        'Aeroad CFR',
        2026,
        'Aeroad',
        'road',
        'aero',
        'https://www.canyon.com/en-us/productpdf/geometry/?pid=4480&isComplexCustomization=false',
        NOW(),
        TRUE,
        '{
            "product_name": "Aeroad CFR Di2",
            "product_id": 4480,
            "groupset": "Shimano Dura-Ace Di2",
            "model_year_basis": "2026 Aeroad CFR update",
            "model_year_source": "https://media-centre.canyon.com/en-INT/266991-in-time-for-the-tour-updated-canyon-aeroad-cfr-breaks-sub-200-watt-barrier/"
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
    cockpit_dimensions,
    crank_length_mm,
    disc_size
) AS (
    VALUES
        ('2XS', '≤ 166',    '624 - 724', 432.0, 512.0,  88.0, 70.0, 73.5, 410.0,  975.0, 498.0, 372.0, 732.0, 587.0, 517.0, '80 - [390-440]', 160.0, '140 / 140'),
        ('XS',  '166 - 172', '654 - 754', 462.0, 528.0, 107.0, 71.2, 73.5, 410.0,  979.0, 520.0, 378.0, 758.0, 608.0, 535.0, '90 - [390-440]', 160.0, '140 / 140'),
        ('S',   '172 - 178', '684 - 784', 492.0, 549.0, 121.0, 72.8, 73.5, 410.0,  982.0, 539.0, 390.0, 782.0, 622.0, 548.0, '90 - [390-440]', 165.0, '160 / 140'),
        ('M',   '178 - 184', '714 - 814', 522.0, 559.0, 142.0, 73.25, 73.5, 410.0,  988.0, 560.0, 393.0, 807.0, 642.0, 563.0, '100 - [390-440]', 165.0, '160 / 140'),
        ('L',   '184 - 190', '744 - 844', 552.0, 572.0, 162.0, 73.3, 73.5, 413.0, 1003.0, 580.0, 401.0, 831.0, 663.0, 580.0, '110 - [390-440]', 170.0, '160 / 140'),
        ('XL',  '190 - 196', '774 - 874', 582.0, 598.0, 188.0, 73.5, 73.5, 415.0, 1029.0, 606.0, 419.0, 858.0, 688.0, 598.0, '110 - [390-440]', 170.0, '160 / 160'),
        ('2XL', '≥ 196',    '804 - 904', 612.0, 613.0, 206.0, 73.8, 73.5, 415.0, 1042.0, 624.0, 429.0, 882.0, 706.0, 619.0, '120 - [390-440]', 172.5, '160 / 160')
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
    20,
    'https://www.canyon.com/en-us/productpdf/geometry/?pid=4480&isComplexCustomization=false',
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
        'Bottom Bracket Offset in mm (l)', 70,
        'Effective Stack in mm (o)', s.effective_stack_mm,
        'Effective Reach in mm (p)', s.effective_reach_mm,
        'Spacer in mm', 20,
        'Cockpit Dimensions in mm', s.cockpit_dimensions,
        'Crank Length in mm', s.crank_length_mm,
        'Chainring size', '52/36',
        'Seat Post Length in mm', 310,
        'Maximum Seat Post Insertion Depth in mm', 166,
        'Minimum Seat Post Insertion Depth in mm', 66,
        'Wheel Size', '28"',
        'Disc Size in mm', s.disc_size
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
-- 2. CP0048 PACE T-Bar cockpit variants
-- Five lengths are loaded because these are the lengths listed for the
-- factory frame-size configurations below. Width positions are preserved in
-- manufacturer_specs; width_min_mm / width_max_mm store the adjustment range.
-- -----------------------------------------------------------------------------

UPDATE cockpits c
SET
    width_min_mm = 390,
    width_max_mm = 440,
    source_url = 'https://www.canyon.com/en-us/productpdf/geometry/?pid=4480&isComplexCustomization=false',
    last_verified_at = NOW(),
    verified = TRUE,
    manufacturer_specs = c.manufacturer_specs || '{
        "material": "Carbon (CF)",
        "weight_g": 224,
        "width_options_mm": [390, 415, 440],
        "width_adjustment_range_mm": 50,
        "height_adjustment_range_mm": 20,
        "height_adjustment_increment_mm": 5,
        "available_lengths_mm": [70, 80, 90, 100, 110, 120, 130, 140],
        "max_spacer_height_mm": 20
    }'::jsonb
FROM brands b
WHERE c.brand_id = b.id
  AND b.name = 'Canyon'
  AND c.model = 'CP0048 PACE T-Bar'
  AND c.length_mm IN (70, 80, 90, 100, 110, 120, 130, 140);

INSERT INTO cockpits (
    brand_id,
    model,
    length_mm,
    width_min_mm,
    width_max_mm,
    source_url,
    last_verified_at,
    verified,
    manufacturer_specs
)
SELECT
    b.id,
    'CP0048 PACE T-Bar',
    v.length_mm,
    390,
    440,
    'https://www.canyon.com/en-us/productpdf/geometry/?pid=4480&isComplexCustomization=false',
    NOW(),
    TRUE,
    '{
        "material": "Carbon (CF)",
        "weight_g": 224,
        "width_options_mm": [390, 415, 440],
        "width_adjustment_range_mm": 50,
        "height_adjustment_range_mm": 20,
        "height_adjustment_increment_mm": 5,
        "available_lengths_mm": [70, 80, 90, 100, 110, 120, 130, 140],
        "max_spacer_height_mm": 20
    }'::jsonb
FROM brands b
CROSS JOIN (VALUES (70.0), (80.0), (90.0), (100.0), (110.0), (120.0), (130.0), (140.0)) AS v(length_mm)
WHERE b.name = 'Canyon'
  AND NOT EXISTS (
      SELECT 1
      FROM cockpits c
      WHERE c.brand_id = b.id
        AND c.model = 'CP0048 PACE T-Bar'
        AND c.length_mm = v.length_mm
  );

-- -----------------------------------------------------------------------------
-- 3. SP0105 Aero seatpost
-- -----------------------------------------------------------------------------

UPDATE seatposts sp
SET
    offset_mm = 10,
    length_mm = 310,
    min_insertion_mm = 66,
    max_insertion_mm = 166,
    source_url = 'https://www.canyon.com/en-us/road-bikes/aero-bikes/aeroad/cfr/aeroad-cfr-di2/4480.html',
    last_verified_at = NOW(),
    verified = TRUE,
    manufacturer_specs = sp.manufacturer_specs || '{
        "material": "Carbon (CF)",
        "weight_g": 157,
        "setback_mm": 10,
        "seatpost_length_mm": 310,
        "minimum_insertion_depth_mm": 66,
        "maximum_insertion_depth_mm": 166,
        "geometry_source": "https://www.canyon.com/en-us/productpdf/geometry/?pid=4480&isComplexCustomization=false",
        "saddle_clamp_model": "EP2351-01",
        "saddle_rail_compatibility": "7x9 mm carbon rails"
    }'::jsonb
FROM brands b
WHERE sp.brand_id = b.id
  AND b.name = 'Canyon'
  AND sp.model = 'SP0105 Aero'
  AND sp.length_mm = 310;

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
    'SP0105 Aero',
    10,
    310,
    NULL,
    NULL,
    66,
    166,
    'https://www.canyon.com/en-us/road-bikes/aero-bikes/aeroad/cfr/aeroad-cfr-di2/4480.html',
    NOW(),
    TRUE,
    '{
        "material": "Carbon (CF)",
        "weight_g": 157,
        "setback_mm": 10,
        "seatpost_length_mm": 310,
        "minimum_insertion_depth_mm": 66,
        "maximum_insertion_depth_mm": 166,
        "geometry_source": "https://www.canyon.com/en-us/productpdf/geometry/?pid=4480&isComplexCustomization=false",
        "saddle_clamp_model": "EP2351-01",
        "saddle_rail_compatibility": "7x9 mm carbon rails"
    }'::jsonb
FROM brands b
WHERE b.name = 'Canyon'
  AND NOT EXISTS (
      SELECT 1
      FROM seatposts sp
      WHERE sp.brand_id = b.id
        AND sp.model = 'SP0105 Aero'
        AND sp.length_mm = 310
  );

-- -----------------------------------------------------------------------------
-- 4. Factory configuration per frame size
-- One row per size, containing both the stock cockpit and seatpost.
-- -----------------------------------------------------------------------------

INSERT INTO factory_configurations (
    frame_size_id,
    configuration_name,
    configuration_code,
    cockpit_id,
    seatpost_id,
    source_url,
    last_verified_at,
    verified,
    notes,
    manufacturer_specs
)
SELECT
    fs.id,
    'Stock - CP0048 PACE T-Bar',
    'CP0048',
    c.id,
    sp.id,
    'https://www.canyon.com/en-us/productpdf/geometry/?pid=4480&isComplexCustomization=false',
    NOW(),
    TRUE,
    'Factory cockpit and seatpost configuration for this frame size.',
    jsonb_build_object(
        'cockpit_model', c.model,
        'cockpit_length_mm', c.length_mm,
        'seatpost_model', sp.model,
        'seatpost_length_mm', sp.length_mm
    )
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (
    VALUES
        ('2XS',  80.0),
        ('XS',   90.0),
        ('S',    90.0),
        ('M',   100.0),
        ('L',   110.0),
        ('XL',  110.0),
        ('2XL', 120.0)
) AS v(size, cockpit_length_mm) ON v.size = fs.size
JOIN cockpits c
    ON c.brand_id = b.id
   AND c.model = 'CP0048 PACE T-Bar'
   AND c.length_mm = v.cockpit_length_mm
JOIN seatposts sp
    ON sp.brand_id = b.id
   AND sp.model = 'SP0105 Aero'
   AND sp.length_mm = 310
WHERE b.name = 'Canyon'
  AND f.model = 'Aeroad CFR'
  AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name)
DO UPDATE SET
    configuration_code = EXCLUDED.configuration_code,
    cockpit_id = EXCLUDED.cockpit_id,
    seatpost_id = EXCLUDED.seatpost_id,
    source_url = EXCLUDED.source_url,
    last_verified_at = EXCLUDED.last_verified_at,
    verified = EXCLUDED.verified,
    notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

-- -----------------------------------------------------------------------------
-- 5. Stock compatibility
-- Reuse the factory configuration links instead of repeating size/component maps.
-- Cockpit compatibility is size-specific; seatpost compatibility is frame-level.
-- -----------------------------------------------------------------------------

INSERT INTO frame_component_fitments (
    frame_size_id,
    cockpit_id,
    status,
    notes,
    source_url,
    last_verified_at,
    verified,
    manufacturer_specs
)
SELECT
    fc.frame_size_id,
    fc.cockpit_id,
    'stock',
    'Factory-supplied cockpit for this frame size.',
    fc.source_url,
    NOW(),
    TRUE,
    jsonb_build_object(
        'configuration', 'CP0048 PACE T-Bar',
        'cockpit_length_mm', c.length_mm
    )
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
JOIN cockpits c ON c.id = fc.cockpit_id
WHERE b.name = 'Canyon'
  AND f.model = 'Aeroad CFR'
  AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - CP0048 PACE T-Bar'
ON CONFLICT (frame_size_id, cockpit_id)
WHERE frame_size_id IS NOT NULL
  AND cockpit_id IS NOT NULL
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
    'Factory-supplied SP0105 Aero seatpost.',
    fc.source_url,
    NOW(),
    TRUE,
    jsonb_build_object(
        'seatpost_model', sp.model,
        'offset_mm', sp.offset_mm,
        'length_mm', sp.length_mm
    )
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
JOIN seatposts sp ON sp.id = fc.seatpost_id
WHERE b.name = 'Canyon'
  AND f.model = 'Aeroad CFR'
  AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - CP0048 PACE T-Bar'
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
