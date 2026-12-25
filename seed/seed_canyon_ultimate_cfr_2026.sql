-- File: seed_canyon_ultimate_cfr_2026.sql
-- Purpose: Load the Canyon Ultimate CFR Di2 (product 4069), the newer Ultimate
--          with the CP0048 PACE T-Bar cockpit and the SP095 seatpost. It is a
--          separate bike from the 2023 Ultimate CFR (seed_canyon_ultimate_cfr_2023.sql),
--          which stays in the database.
--
-- Source (read through a summarising tool on 24 December 2026, so a one-off
-- misreading is possible):
-- https://www.canyon.com/en-sk/road-bikes/race-bikes/ultimate/cfr/ultimate-cfr-di2/4069.html
--
-- Model-year note: the page states no model year. The image file names contain
-- "2026_" and the footer says 2026, so model_year is set to 2026 (inferred).
--
-- Differences from the 2023 Ultimate:
--   * The sheet lists "Effective Stack" (o) and "Effective Reach" (p), described
--     as the distance from the bottom bracket to the hand position, the same
--     definition as the Aeroad and Endurace models. The 2023 sheet had Stack+
--     and Reach+, defined differently. Here they are stored as effective stack
--     and reach.
--   * Cockpit CP0048 PACE T-Bar (shared with the Aeroad CFR rows, which this file
--     adds only if missing). Stock length per size: 80, 90, 90, 100, 110, 110, 120.
--     The page gives the width as 390-440 mm adjustable but no factory width
--     per size, so none is stored.
--   * Seatpost SP095: setback 15 mm, length 349 mm, insertion 90 to 190 mm.
--   * Maximum spacers: 20 mm, published in Canyon's geometry PDF for this bike
--     (https://www.canyon.com/en-sk/productpdf/geometry/?pid=4069&isComplexCustomization=false),
--     not on the product page. Recorded in manufacturer_specs as max_spacer_basis.
--
-- Angle and height of the CP0048 are not published; they are the estimates in
-- seed_estimated_cockpit_geometry.sql, which is run after the bike files.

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
        2026,
        'Ultimate',
        'road',
        'race',
        'https://www.canyon.com/en-sk/road-bikes/race-bikes/ultimate/cfr/ultimate-cfr-di2/4069.html',
        NOW(),
        TRUE,
        jsonb_build_object(
            'product_name', 'Ultimate CFR Di2',
            'product_id', 4069,
            'groupset', 'Shimano Dura-Ace Di2 (R9200)',
            'frame_model_name', 'Canyon Ultimate CFR Disc',
            'frame_material', 'Carbon (CFR)',
            'frame_weight_g', 780,
            'frame_weight_size', 'M',
            'tyre_clearance_mm', 33,
            'fork_model', 'Canyon CP FK0146 CF Disc',
            'fork_steerer_diameter', '1 1/4 inch',
            'bottom_bracket', 'Shimano SM-BB92-41B, PF 86.5',
            'model_year_basis', 'Not stated on the page. Image file names contain "2026_" and the page footer says 2026.',
            'product_source', 'https://www.canyon.com/en-sk/road-bikes/race-bikes/ultimate/cfr/ultimate-cfr-di2/4069.html'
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
    effective_stack_mm,
    effective_reach_mm,
    cockpit_length_mm,
    crank_length_mm,
    disc_size,
    wheel_size
) AS (
    VALUES
        ('2XS', '≤ 166',     '627 - 727', 420.0, 516.0,  88.0, 70.0,  73.5, 410.0,  975.0, 498.0, 372.0, 720.0, 73.0, 587.0, 517.0,  80.0, 170.0, '140 / 140', '28"'),
        ('XS',  '166 - 172', '657 - 757', 450.0, 529.0, 107.0, 71.2,  73.5, 410.0,  979.0, 520.0, 378.0, 748.0, 73.0, 607.0, 535.0,  90.0, 170.0, '140 / 140', '28"'),
        ('S',   '172 - 178', '687 - 787', 480.0, 546.0, 121.0, 72.8,  73.5, 410.0,  982.0, 539.0, 390.0, 775.0, 73.0, 622.0, 548.0,  90.0, 170.0, '160 / 140', '28"'),
        ('M',   '178 - 184', '717 - 817', 510.0, 555.0, 142.0, 73.25, 73.5, 410.0,  988.0, 560.0, 393.0, 801.0, 73.0, 642.0, 563.0, 100.0, 172.5, '160 / 140', '28"'),
        ('L',   '184 - 190', '747 - 847', 540.0, 569.0, 162.0, 73.3,  73.5, 413.0, 1003.0, 580.0, 401.0, 828.0, 73.0, 663.0, 580.0, 110.0, 172.5, '160 / 140', '28"'),
        ('XL',  '190 - 196', '777 - 877', 570.0, 594.0, 188.0, 73.5,  73.5, 415.0, 1029.0, 606.0, 419.0, 851.0, 73.0, 688.0, 598.0, 110.0, 175.0, '160 / 160', '28"'),
        ('2XL', '≥ 196',     '807 - 907', 600.0, 610.0, 206.0, 73.8,  73.5, 415.0, 1042.0, 624.0, 429.0, 874.0, 73.0, 706.0, 619.0, 120.0, 175.0, '160 / 160', '28"')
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
    'https://www.canyon.com/en-sk/road-bikes/race-bikes/ultimate/cfr/ultimate-cfr-di2/4069.html',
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
        'Effective Stack in mm (o)', s.effective_stack_mm,
        'Effective Reach in mm (p)', s.effective_reach_mm,
        'max_spacer_basis', 'Published: 20 mm spacer height in Canyon''s geometry PDF, https://www.canyon.com/en-sk/productpdf/geometry/?pid=4069&isComplexCustomization=false (the product page itself does not state it).',
        'Cockpit Dimensions in mm', s.cockpit_length_mm::text || ' - [390-440]',
        'Crank Length in mm', s.crank_length_mm,
        'Chainring Size', '52/36',
        'Seat Post Length in mm', 349,
        'Maximum Seat Post Insertion Depth in mm', 190,
        'Minimum Seat Post Insertion Depth in mm', 90,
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
-- 2. CP0048 PACE T-Bar cockpit
-- The rows normally exist already (seed_canyon_aeroad_cfr_2026.sql). They are
-- added here only if missing, with the same data, so this file also loads on its
-- own. Existing rows are left as they are, so nothing the Aeroad file or the
-- estimates file set is overwritten.
-- The page lists 80 to 120 mm (one per size); the part itself is offered from
-- 70 to 140 mm (docs/data.md), so all lengths are kept.
-- -----------------------------------------------------------------------------

INSERT INTO cockpits (
    brand_id, model, length_mm, width_min_mm, width_max_mm,
    source_url, last_verified_at, verified, manufacturer_specs
)
SELECT
    b.id,
    'CP0048 PACE T-Bar',
    v.length_mm,
    390,
    440,
    'https://www.canyon.com/en-sk/road-bikes/race-bikes/ultimate/cfr/ultimate-cfr-di2/4069.html',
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
-- 3. SP095 seatpost (setback 15 mm, length 349 mm, insertion 90 to 190 mm)
-- It is linked to this frame only. Whether it also fits the 2023 Ultimate is
-- not known, so it is not linked there.
-- -----------------------------------------------------------------------------

UPDATE seatposts sp
SET
    offset_mm = 15,
    length_mm = 349,
    min_insertion_mm = 90,
    max_insertion_mm = 190,
    source_url = 'https://www.canyon.com/en-sk/road-bikes/race-bikes/ultimate/cfr/ultimate-cfr-di2/4069.html',
    last_verified_at = NOW(),
    verified = TRUE,
    manufacturer_specs = sp.manufacturer_specs || jsonb_build_object(
        'material', 'Carbon (CF)',
        'weight_g', 119,
        'setback_mm', 15,
        'seatpost_length_mm', 349,
        'minimum_insertion_depth_mm', 90,
        'maximum_insertion_depth_mm', 190,
        'saddle_clamp', 'For 7x9 oval rails',
        'adjustment', 'Independent setback and tilt adjustment (no values given)'
    )
FROM brands b
WHERE sp.brand_id = b.id
  AND b.name = 'Canyon'
  AND sp.model = 'SP095'
  AND sp.length_mm = 349;

INSERT INTO seatposts (
    brand_id, model, offset_mm, length_mm, max_extension_mm, diameter_mm,
    min_insertion_mm, max_insertion_mm,
    source_url, last_verified_at, verified, manufacturer_specs
)
SELECT
    b.id,
    'SP095',
    15,
    349,
    NULL,
    NULL,
    90,
    190,
    'https://www.canyon.com/en-sk/road-bikes/race-bikes/ultimate/cfr/ultimate-cfr-di2/4069.html',
    NOW(),
    TRUE,
    jsonb_build_object(
        'material', 'Carbon (CF)',
        'weight_g', 119,
        'setback_mm', 15,
        'seatpost_length_mm', 349,
        'minimum_insertion_depth_mm', 90,
        'maximum_insertion_depth_mm', 190,
        'saddle_clamp', 'For 7x9 oval rails',
        'adjustment', 'Independent setback and tilt adjustment (no values given)'
    )
FROM brands b
WHERE b.name = 'Canyon'
  AND NOT EXISTS (
      SELECT 1
      FROM seatposts sp
      WHERE sp.brand_id = b.id
        AND sp.model = 'SP095'
        AND sp.length_mm = 349
  );

-- -----------------------------------------------------------------------------
-- 4. Factory configuration per frame size
-- One row per size: the stock CP0048 length and the SP095 seatpost.
-- -----------------------------------------------------------------------------

INSERT INTO factory_configurations (
    frame_size_id, configuration_name, configuration_code, cockpit_id, seatpost_id,
    source_url, last_verified_at, verified, notes, manufacturer_specs
)
SELECT
    fs.id,
    'Stock - CP0048 PACE T-Bar',
    'CP0048',
    c.id,
    sp.id,
    'https://www.canyon.com/en-sk/road-bikes/race-bikes/ultimate/cfr/ultimate-cfr-di2/4069.html',
    NOW(),
    TRUE,
    'Factory cockpit and seatpost configuration for this frame size.',
    jsonb_build_object(
        'cockpit_model', c.model,
        'cockpit_length_mm', c.length_mm,
        'factory_spacer_height_mm', NULL,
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
) AS v(size, cockpit_length_mm)
    ON v.size = fs.size
JOIN cockpits c
    ON c.brand_id = b.id
   AND c.model = 'CP0048 PACE T-Bar'
   AND c.length_mm = v.cockpit_length_mm
JOIN seatposts sp
    ON sp.brand_id = b.id
   AND sp.model = 'SP095'
   AND sp.length_mm = 349
WHERE b.name = 'Canyon'
  AND f.model = 'Ultimate CFR'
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
    frame_size_id, cockpit_id, status, notes,
    source_url, last_verified_at, verified, manufacturer_specs
)
SELECT
    fc.frame_size_id,
    fc.cockpit_id,
    'stock',
    'Factory-supplied CP0048 PACE T-Bar for this frame size.',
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
  AND f.model = 'Ultimate CFR'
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
    frame_id, seatpost_id, status, notes,
    source_url, last_verified_at, verified, manufacturer_specs
)
SELECT DISTINCT
    f.id,
    fc.seatpost_id,
    'stock',
    'Factory-supplied SP095 seatpost (15 mm setback).',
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
