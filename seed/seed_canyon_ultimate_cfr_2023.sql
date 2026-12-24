-- File: seed_canyon_ultimate_cfr_2023.sql
-- Purpose: Load the Canyon Ultimate CFR Di2 (product 3325), including frame
--          geometry, stock CP0018 cockpits, SP0064 seatpost, factory
--          configurations, and stock component fitments.
--
-- Sources:
-- Geometry: https://www.canyon.com/en-us/productpdf/geometry/?pid=3325&isComplexCustomization=false
-- Product:  https://www.canyon.com/en-us/road-bikes/race-bikes/ultimate/cfr/ultimate-cfr-di2/3325.html
--
-- Model-year note: Canyon's geometry sheet does not state a model year. The
-- 5th-generation Ultimate was launched as part of Canyon's 2023 line-up, so
-- model_year is set to 2023. See model_year_basis in frames.manufacturer_specs.
--
-- CP0018 note: Canyon documents width adjustment but does not publish numeric
-- min/max width limits in the sources used here. width_min_mm and width_max_mm
-- are therefore NULL. Factory width for each size is stored on the factory
-- configuration. CP0018 height adjustment is documented from 0 to 15 mm.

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
        'Ultimate CFR',
        2023,
        'Ultimate',
        'road',
        'race',
        'https://www.canyon.com/en-us/productpdf/geometry/?pid=3325&isComplexCustomization=false',
        NOW(),
        TRUE,
        jsonb_build_object(
            'product_name', 'Ultimate CFR Di2',
            'product_id', 3325,
            'groupset', 'Shimano Dura-Ace Di2',
            'frame_generation', 5,
            'frame_model_name', 'Canyon Ultimate CFR Disc',
            'frame_material', 'Carbon (CFR)',
            'frame_weight_g', 1200,
            'tyre_clearance_mm', 33,
            'rear_axle_dimension', '12x142 mm',
            'fork_model', 'Canyon FK0108 CF Disc',
            'fork_steerer_diameter', '1 1/4 inch',
            'fork_tyre_clearance_mm', 33,
            'model_year_basis', '5th-generation Ultimate announced for the 2023 line-up; Canyon geometry sheet does not state a model year.',
            'model_year_source', 'https://media-centre.canyon.com/en-INT/217860-perfect-balance-canyon-unveil-5th-generation-ultimate-road-race-bike/',
            'product_source', 'https://www.canyon.com/en-us/road-bikes/race-bikes/ultimate/cfr/ultimate-cfr-di2/3325.html'
        )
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
    bottom_bracket_offset_mm,
    stack_plus_mm,
    reach_plus_mm,
    cockpit_length_mm,
    cockpit_factory_width_mm,
    crank_length_mm,
    disc_size,
    wheel_size
) AS (
    VALUES
        ('2XS', '≤ 166',     '624 - 724', 420.0, 516.0,  88.0, 71.5, 73.5, 405.0,  965.0, 498.0, 372.0, 720.0, 60.0, 572.0, 430.0,  80.0, 390.0, 170.0, '140 / 140', '28"'),
        ('XS',  '166 - 172', '654 - 754', 450.0, 529.0, 107.0, 71.2, 73.5, 410.0,  979.0, 520.0, 378.0, 748.0, 73.0, 596.0, 446.0,  90.0, 390.0, 170.0, '140 / 140', '28"'),
        ('S',   '172 - 178', '684 - 784', 480.0, 546.0, 121.0, 72.8, 73.5, 410.0,  982.0, 539.0, 390.0, 775.0, 73.0, 613.0, 459.0,  90.0, 390.0, 172.5, '160 / 140', '28"'),
        ('M',   '178 - 184', '714 - 814', 510.0, 555.0, 142.0, 73.3, 73.5, 410.0,  988.0, 560.0, 393.0, 801.0, 73.0, 635.0, 473.0, 100.0, 410.0, 172.5, '160 / 140', '28"'),
        ('L',   '184 - 190', '744 - 844', 540.0, 569.0, 162.0, 73.3, 73.5, 413.0, 1003.0, 580.0, 401.0, 828.0, 73.0, 656.0, 490.0, 110.0, 410.0, 175.0, '160 / 140', '28"'),
        ('XL',  '190 - 196', '774 - 874', 570.0, 594.0, 188.0, 73.5, 73.5, 415.0, 1029.0, 606.0, 419.0, 851.0, 73.0, 681.0, 509.0, 110.0, 410.0, 175.0, '160 / 160', '28"'),
        ('2XL', '≥ 196',     '804 - 904', 600.0, 610.0, 206.0, 73.8, 73.5, 415.0, 1042.0, 624.0, 429.0, 874.0, 73.0, 701.0, 530.0, 120.0, 410.0, 175.0, '160 / 160', '28"')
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
    s.stack_plus_mm,
    s.reach_plus_mm,
    s.wheelbase_mm,
    s.chainstay_length_mm,
    15,
    'https://www.canyon.com/en-us/productpdf/geometry/?pid=3325&isComplexCustomization=false',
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
        'Bottom Bracket Offset in mm (l)', s.bottom_bracket_offset_mm,
        'Stack+ in mm', s.stack_plus_mm,
        'Reach+ in mm', s.reach_plus_mm,
        'Spacer in mm', 15,
        'Cockpit Dimensions in mm', s.cockpit_length_mm::text || '-' || s.cockpit_factory_width_mm::text,
        'Crank Length in mm', s.crank_length_mm,
        'Chainring Size', '52/36',
        'Seat Post Length in mm', 316,
        'Maximum Seat Post Insertion Depth in mm', 160,
        'Minimum Seat Post Insertion Depth in mm', 60,
        'Wheel Size', s.wheel_size,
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
-- 2. CP0018 Aerocockpit variants
-- Factory lengths: 80, 90, 100, 110, and 120 mm.
-- Numeric min/max width is not published, so those columns remain NULL.
-- -----------------------------------------------------------------------------

UPDATE cockpits c
SET
    width_min_mm = NULL,
    width_max_mm = NULL,
    source_url = 'https://www.canyon.com/en-us/road-bikes/race-bikes/ultimate/cfr/ultimate-cfr-di2/3325.html',
    last_verified_at = NOW(),
    verified = TRUE,
    manufacturer_specs = c.manufacturer_specs || jsonb_build_object(
        'material', 'Carbon (CF)',
        'weight_g', 195,
        'width_adjustable', TRUE,
        'width_adjustment_range_mm', NULL,
        'width_adjustment_details_source', 'https://www.canyon.com/on/demandware.static/-/Library-Sites-canyon-shared/default/dw84e4aa15/documents/customer-service/road-bikes/canyon-ultimate-quick-start-guide-2023.pdf',
        'height_adjustment_min_mm', 0,
        'height_adjustment_max_mm', 15,
        'available_lengths_mm', '[80, 90, 100, 110, 120]'::jsonb
    )
FROM brands b
WHERE c.brand_id = b.id
  AND b.name = 'Canyon'
  AND c.model = 'CP0018 Aerocockpit'
  AND c.length_mm IN (80, 90, 100, 110, 120);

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
    'CP0018 Aerocockpit',
    v.length_mm,
    NULL,
    NULL,
    'https://www.canyon.com/en-us/road-bikes/race-bikes/ultimate/cfr/ultimate-cfr-di2/3325.html',
    NOW(),
    TRUE,
    jsonb_build_object(
        'material', 'Carbon (CF)',
        'weight_g', 195,
        'width_adjustable', TRUE,
        'width_adjustment_range_mm', NULL,
        'width_adjustment_details_source', 'https://www.canyon.com/on/demandware.static/-/Library-Sites-canyon-shared/default/dw84e4aa15/documents/customer-service/road-bikes/canyon-ultimate-quick-start-guide-2023.pdf',
        'height_adjustment_min_mm', 0,
        'height_adjustment_max_mm', 15,
        'available_lengths_mm', '[80, 90, 100, 110, 120]'::jsonb
    )
FROM brands b
CROSS JOIN (VALUES (80.0), (90.0), (100.0), (110.0), (120.0)) AS v(length_mm)
WHERE b.name = 'Canyon'
  AND NOT EXISTS (
      SELECT 1
      FROM cockpits c
      WHERE c.brand_id = b.id
        AND c.model = 'CP0018 Aerocockpit'
        AND c.length_mm = v.length_mm
  );

-- -----------------------------------------------------------------------------
-- 3. SP0064 seatpost
-- -----------------------------------------------------------------------------

UPDATE seatposts sp
SET
    offset_mm = 0,
    length_mm = 316,
    min_insertion_mm = 60,
    max_insertion_mm = 160,
    source_url = 'https://www.canyon.com/en-us/road-bikes/race-bikes/ultimate/cfr/ultimate-cfr-di2/3325.html',
    last_verified_at = NOW(),
    verified = TRUE,
    manufacturer_specs = sp.manufacturer_specs || jsonb_build_object(
        'material', 'Carbon (CF)',
        'weight_g', 70,
        'profile', 'Aerodynamic D-shape',
        'setback_mm', 0,
        'seatpost_length_mm', 316,
        'minimum_insertion_depth_mm', 60,
        'maximum_insertion_depth_mm', 160
    )
FROM brands b
WHERE sp.brand_id = b.id
  AND b.name = 'Canyon'
  AND sp.model = 'SP0064'
  AND sp.length_mm = 316;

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
    'SP0064',
    0,
    316,
    NULL,
    NULL,
    60,
    160,
    'https://www.canyon.com/en-us/road-bikes/race-bikes/ultimate/cfr/ultimate-cfr-di2/3325.html',
    NOW(),
    TRUE,
    jsonb_build_object(
        'material', 'Carbon (CF)',
        'weight_g', 70,
        'profile', 'Aerodynamic D-shape',
        'setback_mm', 0,
        'seatpost_length_mm', 316,
        'minimum_insertion_depth_mm', 60,
        'maximum_insertion_depth_mm', 160
    )
FROM brands b
WHERE b.name = 'Canyon'
  AND NOT EXISTS (
      SELECT 1
      FROM seatposts sp
      WHERE sp.brand_id = b.id
        AND sp.model = 'SP0064'
        AND sp.length_mm = 316
  );

-- -----------------------------------------------------------------------------
-- 4. Factory configuration per frame size
-- One row per size, with the stock cockpit, factory cockpit width, spacer
-- height, and seatpost.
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
    'Stock - CP0018 Aerocockpit',
    'CP0018',
    c.id,
    sp.id,
    'https://www.canyon.com/en-us/productpdf/geometry/?pid=3325&isComplexCustomization=false',
    NOW(),
    TRUE,
    'Factory cockpit and seatpost configuration for this frame size.',
    jsonb_build_object(
        'cockpit_model', c.model,
        'cockpit_length_mm', c.length_mm,
        'factory_cockpit_width_mm', v.cockpit_factory_width_mm,
        'factory_spacer_height_mm', 15,
        'seatpost_model', sp.model,
        'seatpost_length_mm', sp.length_mm
    )
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (
    VALUES
        ('2XS',  80.0, 390.0),
        ('XS',   90.0, 390.0),
        ('S',    90.0, 390.0),
        ('M',   100.0, 410.0),
        ('L',   110.0, 410.0),
        ('XL',  110.0, 410.0),
        ('2XL', 120.0, 410.0)
) AS v(size, cockpit_length_mm, cockpit_factory_width_mm)
    ON v.size = fs.size
JOIN cockpits c
    ON c.brand_id = b.id
   AND c.model = 'CP0018 Aerocockpit'
   AND c.length_mm = v.cockpit_length_mm
JOIN seatposts sp
    ON sp.brand_id = b.id
   AND sp.model = 'SP0064'
   AND sp.length_mm = 316
WHERE b.name = 'Canyon'
  AND f.model = 'Ultimate CFR'
  AND f.model_year = 2023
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
    'Factory-supplied CP0018 Aerocockpit for this frame size.',
    fc.source_url,
    NOW(),
    TRUE,
    jsonb_build_object(
        'configuration', 'CP0018 Aerocockpit',
        'cockpit_length_mm', c.length_mm,
        'factory_cockpit_width_mm', fc.manufacturer_specs->'factory_cockpit_width_mm'
    )
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
JOIN cockpits c ON c.id = fc.cockpit_id
WHERE b.name = 'Canyon'
  AND f.model = 'Ultimate CFR'
  AND f.model_year = 2023
  AND fc.configuration_name = 'Stock - CP0018 Aerocockpit'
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
    'Factory-supplied SP0064 zero-setback seatpost.',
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
  AND f.model = 'Ultimate CFR'
  AND f.model_year = 2023
  AND fc.configuration_name = 'Stock - CP0018 Aerocockpit'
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
