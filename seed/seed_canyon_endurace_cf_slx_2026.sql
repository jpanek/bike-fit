-- File: seed_canyon_endurace_cf_slx_2026.sql
-- Purpose: Load the 2026 Canyon Endurace CF SLX frame, sizes, stock CP0048
--          cockpit, SP0093 seatpost, factory configurations, and stock fitments.
-- Source geometry: https://www.canyon.com/en-us/productpdf/geometry/?pid=4431
-- Representative build: Endurace CF SLX 7 AXS (SRAM Rival AXS).
--
-- This seed is safe to rerun. It reuses existing Canyon CP0048 and SP0093
-- component records where possible, and updates the frame/size/configuration/
-- fitment records for this frame model and model year.
--
-- SLX 2XL stack: see data note below. A third-party site (BikeInsights) lists 652 mm,
--          which fits the 739 mm effective stack; Canyon's own page says 622 mm.
-- Setback note (24 Dec 2026): Canyon's spare-part page for the SP093-01 CF
--          Comfort Aero seatpost states a 10 mm setback. The geometry sheet
--          for this bike does not give an offset, so the SP093-01 page is the source.
--          CP0048 lengths: Canyon's product page lists 70-140 mm in 10 mm steps.
--
-- Data note: Canyon's online geometry table currently reports Stack = 622 mm
-- for size 2XL. This is inconsistent with its size progression and Effective
-- Stack value, but is preserved verbatim from the source rather than guessed.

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
        'Endurace CF SLX',
        2026,
        'Endurace',
        'road',
        'endurance',
        'https://www.canyon.com/en-us/productpdf/geometry/?pid=4431',
        NOW(),
        TRUE,
        '{
            "product_name": "Endurace CF SLX 7 AXS",
            "product_id": 4431,
            "groupset": "SRAM Rival AXS",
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
    cockpit_length_mm,
    crank_length_mm
) AS (
    VALUES
        ('2XS', '≤ 165',    '624 - 724', 432.0, 533.0, 103.0, 70.3, 73.5, 418.0,  999.0, 524.0, 378.0, 734.0, 611.0, 502.0,  70.0, 160.0),
        ('XS',  '165 - 171', '654 - 754', 462.0, 544.0, 123.0, 71.0,  73.5, 418.0, 1005.0, 545.0, 383.0, 763.0, 632.0, 518.0,  80.0, 160.0),
        ('S',   '171 - 178', '684 - 784', 492.0, 553.0, 141.0, 71.8,  73.5, 418.0, 1008.0, 565.0, 386.0, 788.0, 650.0, 533.0,  90.0, 165.0),
        ('M',   '178 - 185', '714 - 814', 522.0, 562.0, 161.0, 72.5,  73.5, 418.0, 1009.0, 586.0, 388.0, 815.0, 671.0, 546.0, 100.0, 165.0),
        ('L',   '185 - 192', '744 - 844', 552.0, 577.0, 183.0, 72.5,  73.5, 418.0, 1025.0, 608.0, 397.0, 840.0, 693.0, 565.0, 110.0, 170.0),
        ('XL',  '192 - 198', '774 - 874', 582.0, 593.0, 208.0, 72.8,  73.5, 418.0, 1039.0, 633.0, 405.0, 867.0, 719.0, 584.0, 120.0, 170.0),
        ('2XL', '≥ 198',     '804 - 904', 612.0, 608.0, 229.0, 72.8,  73.5, 418.0, 1054.0, 622.0, 415.0, 891.0, 739.0, 603.0, 130.0, 170.0)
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
    'https://www.canyon.com/en-us/productpdf/geometry/?pid=4431',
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
        'Spacer in mm', 20,
        'Cockpit Dimensions in mm',
            s.cockpit_length_mm::text || ' - [390-440]',
        'Crank Length in mm', s.crank_length_mm,
        'Chainring size', '48/35',
        'Seat Post Length in mm', 310,
        'Maximum Seat Post Insertion Depth in mm', 166,
        'Minimum Seat Post Insertion Depth in mm', 66,
        'Wheel Size', '28"',
        'Disc Size in mm', '160 / 160',
        'Stack data note',
            CASE WHEN s.size = '2XL'
                 THEN 'Canyon source reports 622 mm; value preserved verbatim although it appears inconsistent with the size progression.'
                 ELSE NULL END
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
-- The cockpit body is shared; Compact Drops are recorded on each factory
-- configuration because the drop-bar shape is a separate fit configuration.
-- -----------------------------------------------------------------------------

UPDATE cockpits c
SET
    width_min_mm = 390,
    width_max_mm = 440,
    source_url = 'https://www.canyon.com/en-us/productpdf/geometry/?pid=4431',
    last_verified_at = NOW(),
    verified = TRUE,
    manufacturer_specs = c.manufacturer_specs || '{
        "material": "Carbon (CF)",
        "weight_g": 224,
        "width_adjustment_range_mm": 50,
        "height_adjustment_range_mm": 20,
        "adjustment_positions_total": 12
    }'::jsonb
FROM brands b
WHERE c.brand_id = b.id
  AND b.name = 'Canyon'
  AND c.model = 'CP0048 PACE T-Bar';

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
    'https://www.canyon.com/en-us/productpdf/geometry/?pid=4431',
    NOW(),
    TRUE,
    '{
        "material": "Carbon (CF)",
        "weight_g": 224,
        "width_adjustment_range_mm": 50,
        "height_adjustment_range_mm": 20,
        "adjustment_positions_total": 12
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
-- 3. SP0093 VCLS Aero seatpost
-- -----------------------------------------------------------------------------

UPDATE seatposts sp
SET
    offset_mm = 10,
    length_mm = 310,
    min_insertion_mm = 66,
    max_insertion_mm = 166,
    source_url = 'https://www.canyon.com/en-cz/road-bikes/endurance-bikes/endurace/cf-slx/endurace-cf-slx-7-axs/4431.html',
    last_verified_at = NOW(),
    verified = TRUE,
    manufacturer_specs = sp.manufacturer_specs || '{
        "material": "Carbon (CF)",
        "weight_g": 197,
        "setback_mm": 10,
        "setback_source": "https://www.canyon.com/en-es/gear/bike-parts/posts-and-clamps/canyon-sp093-01-cf-comfort-aero-seatpost/10016175.html",
        "minimum_insertion_depth_mm": 66,
        "maximum_insertion_depth_mm": 166
    }'::jsonb
FROM brands b
WHERE sp.brand_id = b.id
  AND b.name = 'Canyon'
  AND sp.model = 'SP0093 VCLS Aero';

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
    'https://www.canyon.com/en-cz/road-bikes/endurance-bikes/endurace/cf-slx/endurace-cf-slx-7-axs/4431.html',
    NOW(),
    TRUE,
    '{
        "material": "Carbon (CF)",
        "weight_g": 197,
        "setback_mm": 10,
        "setback_source": "https://www.canyon.com/en-es/gear/bike-parts/posts-and-clamps/canyon-sp093-01-cf-comfort-aero-seatpost/10016175.html",
        "minimum_insertion_depth_mm": 66,
        "maximum_insertion_depth_mm": 166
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
    'Stock - CP0048 PACE T-Bar Compact Drops',
    'CP0048-COMPACT',
    c.id,
    sp.id,
    'https://www.canyon.com/en-us/productpdf/geometry/?pid=4431',
    NOW(),
    TRUE,
    'Factory CP0048 cockpit with Compact Drops and SP0093 VCLS Aero seatpost.',
    jsonb_build_object(
        'cockpit_model', c.model,
        'cockpit_length_mm', c.length_mm,
        'cockpit_width_min_mm', c.width_min_mm,
        'cockpit_width_max_mm', c.width_max_mm,
        'drop_shape', 'Compact Drops',
        'drop_bar_weight_g', 190,
        'seatpost_model', sp.model,
        'seatpost_length_mm', sp.length_mm
    )
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (
    VALUES
        ('2XS',  70.0),
        ('XS',   80.0),
        ('S',    90.0),
        ('M',   100.0),
        ('L',   110.0),
        ('XL',  120.0),
        ('2XL', 130.0)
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
  AND f.model = 'Endurace CF SLX'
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
    'Factory-supplied CP0048 PACE T-Bar with Compact Drops.',
    fc.source_url,
    NOW(),
    TRUE,
    fc.manufacturer_specs
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Canyon'
  AND f.model = 'Endurace CF SLX'
  AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - CP0048 PACE T-Bar Compact Drops'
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
        'length_mm', sp.length_mm,
        'min_insertion_mm', sp.min_insertion_mm,
        'max_insertion_mm', sp.max_insertion_mm
    )
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
JOIN seatposts sp ON sp.id = fc.seatpost_id
WHERE b.name = 'Canyon'
  AND f.model = 'Endurace CF SLX'
  AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - CP0048 PACE T-Bar Compact Drops'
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
