-- File: seed_canyon_endurace_cfr_2026.sql
-- Purpose: Load Canyon Endurace CFR AXS 2026 frame geometry, stock cockpit,
--          stock seatpost, factory configurations, and stock fitments.
-- Source: https://www.canyon.com/en-cz/productpdf/geometry/?pid=4435&isComplexCustomization=false
--
-- This seed is safe to rerun. It reuses existing Canyon CP0048 cockpit records
-- where available and inserts any missing component/configuration records.
-- Geometry values follow the user-provided Canyon geometry sheet.
-- Note: This endpoint lists a 73.5-degree seat tube angle for XS-XL.
--       The March 2026 press kit differs for S-XL; this seed intentionally
--       follows the geometry endpoint supplied for this load.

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
        'Endurace CFR',
        2026,
        'Endurace',
        'road',
        'endurance',
        'https://www.canyon.com/en-cz/productpdf/geometry/?pid=4435&isComplexCustomization=false',
        NOW(),
        TRUE,
        '{
            "product_name": "Endurace CFR AXS",
            "product_id": 4435,
            "groupset": "SRAM Red AXS with power meter",
            "model_year_basis": "Canyon Endurace CFR 2026 press kit",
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
    effective_stack_mm,
    effective_reach_mm,
    cockpit_dimensions,
    crank_length_mm,
    disc_size
) AS (
    VALUES
        ('2XS', '≤ 166',    '624 - 724', 432.0, 515.0,  88.0, 69.5, 72.5, 413.0,  985.0, 499.0, 375.0, 590.0, 519.0, '80 - [390-440]', 160.0, '160 / 160'),
        ('XS',  '166 - 172', '654 - 754', 462.0, 528.0, 107.0, 71.0,  73.5, 413.0,  986.0, 523.0, 381.0, 610.0, 537.0, '90 - [390-440]', 160.0, '160 / 160'),
        ('S',   '172 - 178', '684 - 784', 492.0, 550.0, 121.0, 72.8,  73.5, 413.0,  985.0, 542.0, 390.0, 625.0, 548.0, '90 - [390-440]', 165.0, '160 / 160'),
        ('M',   '178 - 184', '714 - 814', 522.0, 560.0, 142.0, 73.25, 73.5, 413.0,  990.0, 563.0, 393.0, 645.0, 563.0, '100 - [390-440]', 165.0, '160 / 160'),
        ('L',   '184 - 190', '744 - 844', 552.0, 573.0, 162.0, 73.3,  73.5, 413.0, 1003.0, 583.0, 401.0, 666.0, 580.0, '110 - [390-440]', 170.0, '160 / 160'),
        ('XL',  '≥ 190',     '774 - 874', 582.0, 599.0, 188.0, 73.5,  73.5, 415.0, 1029.0, 609.0, 419.0, 691.0, 598.0, '110 - [390-440]', 170.0, '160 / 160')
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
    'https://www.canyon.com/en-cz/productpdf/geometry/?pid=4435&isComplexCustomization=false',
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
        'Bottom Bracket Offset in mm (l)', 73,
        'Effective Stack in mm (o)', s.effective_stack_mm,
        'Effective Reach in mm (p)', s.effective_reach_mm,
        'Spacer in mm', 20,
        'Cockpit Dimensions in mm', s.cockpit_dimensions,
        'Crank Length in mm', s.crank_length_mm,
        'Chainring size', '50/37',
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
-- Reuse shared CP0048 records from other Canyon bike seeds where possible.
-- The supplied geometry sheet specifies a 390-440 mm width range.
-- -----------------------------------------------------------------------------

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
    'https://www.canyon.com/en-cz/productpdf/geometry/?pid=4435&isComplexCustomization=false',
    NOW(),
    TRUE,
    '{
        "material": "Carbon (CF)",
        "weight_g": 224,
        "width_range_mm": [390, 440],
        "drop_shape": "Classic Drops",
        "height_adjustment_range_mm": 20,
        "width_adjustment_range_mm": 50,
        "component_source": "https://d21buns5ku92am.cloudfront.net/69671/documents/62189-1775585884-canyon-presskit-endurace-cfr-2026-4fe444.pdf"
    }'::jsonb
FROM brands b
CROSS JOIN (
    VALUES (70.0), (80.0), (90.0), (100.0), (110.0), (120.0), (130.0), (140.0)
) AS v(length_mm)
WHERE b.name = 'Canyon'
  AND NOT EXISTS (
      SELECT 1
      FROM cockpits c
      WHERE c.brand_id = b.id
        AND c.model = 'CP0048 PACE T-Bar'
        AND c.length_mm = v.length_mm
  );

-- -----------------------------------------------------------------------------
-- 3. SP0093 VCLS Aero seatpost
-- -----------------------------------------------------------------------------

-- Setback note (24 Dec 2026): Canyon's spare-part page for the SP093-01 CF
--          Comfort Aero seatpost states a 10 mm setback. The geometry sheet
--          for this bike does not give an offset, so the SP093-01 page is the source.
--          CP0048 lengths: Canyon's product page lists 70-140 mm in 10 mm steps.

UPDATE seatposts sp
SET
    offset_mm = 10,
    manufacturer_specs = sp.manufacturer_specs || '{
        "setback_mm": 10,
        "setback_source": "https://www.canyon.com/en-es/gear/bike-parts/posts-and-clamps/canyon-sp093-01-cf-comfort-aero-seatpost/10016175.html"
    }'::jsonb
FROM brands b
WHERE sp.brand_id = b.id
  AND b.name = 'Canyon'
  AND sp.model = 'SP0093 VCLS Aero'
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
    'SP0093 VCLS Aero',
    10,
    310,
    NULL,
    NULL,
    66,
    166,
    'https://www.canyon.com/en-cz/productpdf/geometry/?pid=4435&isComplexCustomization=false',
    NOW(),
    TRUE,
    '{
        "material": "Carbon (CF)",
        "weight_g": 197,
        "setback_mm": 10,
        "setback_source": "https://www.canyon.com/en-es/gear/bike-parts/posts-and-clamps/canyon-sp093-01-cf-comfort-aero-seatpost/10016175.html",
        "minimum_insertion_depth_mm": 66,
        "maximum_insertion_depth_mm": 166,
        "deflection_force_n_per_mm": 125,
        "compliance_improvement_percent_vs_rigid_equivalent": 25,
        "component_source": "https://d21buns5ku92am.cloudfront.net/69671/documents/62189-1775585884-canyon-presskit-endurace-cfr-2026-4fe444.pdf"
    }'::jsonb
FROM brands b
WHERE b.name = 'Canyon'
  AND NOT EXISTS (
      SELECT 1
      FROM seatposts sp
      WHERE sp.brand_id = b.id
        AND sp.model = 'SP0093 VCLS Aero'
        AND sp.length_mm = 310
  );

-- -----------------------------------------------------------------------------
-- 4. Factory configuration per frame size
-- One row per size, containing the stock cockpit and seatpost.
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
    'https://www.canyon.com/en-cz/productpdf/geometry/?pid=4435&isComplexCustomization=false',
    NOW(),
    TRUE,
    'Factory cockpit and seatpost configuration for this frame size.',
    jsonb_build_object(
        'cockpit_model', c.model,
        'cockpit_length_mm', c.length_mm,
        'cockpit_width_range_mm', jsonb_build_array(c.width_min_mm, c.width_max_mm),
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
        ('XL',  110.0)
) AS v(size, cockpit_length_mm) ON v.size = fs.size
JOIN cockpits c
    ON c.brand_id = b.id
   AND c.model = 'CP0048 PACE T-Bar'
   AND c.length_mm = v.cockpit_length_mm
JOIN seatposts sp
    ON sp.brand_id = b.id
   AND sp.model = 'SP0093 VCLS Aero'
   AND sp.length_mm = 310
WHERE b.name = 'Canyon'
  AND f.model = 'Endurace CFR'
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
    'Factory-supplied CP0048 cockpit for this frame size.',
    fc.source_url,
    NOW(),
    TRUE,
    jsonb_build_object(
        'configuration', 'CP0048 PACE T-Bar',
        'cockpit_length_mm', c.length_mm,
        'width_min_mm', c.width_min_mm,
        'width_max_mm', c.width_max_mm
    )
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
JOIN cockpits c ON c.id = fc.cockpit_id
WHERE b.name = 'Canyon'
  AND f.model = 'Endurace CFR'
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
    'Factory-supplied SP0093 VCLS Aero seatpost.',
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
  AND f.model = 'Endurace CFR'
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
