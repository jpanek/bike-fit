-- File: seed_estimated_cockpit_geometry.sql
-- Purpose: Set the ESTIMATED stem angle and clamp height of Canyon's two
--          integrated cockpits (CP0048, CP0018) and the ST0035 stem. Canyon publishes neither number.
--
-- These are estimates, not manufacturer data. Juraj accepted them on
-- 24 December 2026. The method, assumptions and how to judge the result are in
-- docs/cockpit-estimates.md; tools/estimate_cockpit_geometry.py repeats the fit.
-- Each affected row carries manufacturer_specs->'estimated_fields', which says
-- so and points at the method, so the numbers can be traced later.
--
-- Meaning of the two columns for these cockpits:
--   angle_deg  stem angle against the line square to the steerer. Negative
--              points the cockpit downward, as on a stem written as -6 or -17.
--   height_mm  distance from the top of the frame's head tube to the cockpit's
--              centreline at the steerer, spacers not included. That is the
--              headset cover plus the lower part of the clamp, not the full
--              clamp height.
--
-- Run this file AFTER the bike files. It can be run again at any time. A
-- cockpit row that a bike file adds later has no estimate until this file
-- runs again.

BEGIN;

UPDATE cockpits c
SET
    -- A value Juraj has changed on the Assumptions page ('user_values') is never overwritten.
    angle_deg = CASE WHEN c.manufacturer_specs->'user_values' ? 'angle_deg' THEN c.angle_deg ELSE -13 END,
    height_mm = CASE WHEN c.manufacturer_specs->'user_values' ? 'height_mm' THEN c.height_mm ELSE 43 END,
    manufacturer_specs = c.manufacturer_specs || jsonb_build_object(
        'estimated_fields', jsonb_build_object(
            'status', 'estimate, not published by Canyon',
            'set_by', 'Juraj',
            'set_on', '2026-12-24',
            'method', 'docs/cockpit-estimates.md',
            'angle_deg', jsonb_build_object(
                'value', -13,
                'basis', 'Fitted to Canyon effective stack and reach across the sizes of Aeroad CFR, Endurace CF SLX and Endurace CFR: -12.7, -12.8 and -13.1 per bike, -12.8 together, 1 sigma about 0.5. Largest error 0.9 mm.'),
            'height_mm', jsonb_build_object(
                'value', 43,
                'basis', 'Implied by effective stack at -13 degrees with 20 mm spacers fitted and the bar top taken as the end of effective stack: 42 to 44 mm for sizes S and up, 45 to 49 for 2XS and XS. Rounded to 43.',
                'meaning', 'Frame top to cockpit centreline at the steerer, spacers not included: headset cover plus lower part of the clamp, not the full clamp height.')
        )
    )
FROM brands b
WHERE c.brand_id = b.id
  AND b.name = 'Canyon'
  AND c.model = 'CP0048 PACE T-Bar';

UPDATE cockpits c
SET
    -- A value Juraj has changed on the Assumptions page ('user_values') is never overwritten.
    angle_deg = CASE WHEN c.manufacturer_specs->'user_values' ? 'angle_deg' THEN c.angle_deg ELSE -9 END,
    height_mm = CASE WHEN c.manufacturer_specs->'user_values' ? 'height_mm' THEN c.height_mm ELSE 43 END,
    manufacturer_specs = c.manufacturer_specs || jsonb_build_object(
        'estimated_fields', jsonb_build_object(
            'status', 'estimate, not published by Canyon',
            'set_by', 'Juraj',
            'set_on', '2026-12-24',
            'method', 'docs/cockpit-estimates.md',
            'angle_deg', jsonb_build_object(
                'value', -9,
                'basis', 'Fitted to the Ultimate''s own Stack+ and Reach+ across all seven sizes: -9.0 degrees (-9.8 to -8.2), largest error 0.9 mm. Only one bike, so less certain than the CP0048.'),
            'height_mm', jsonb_build_object(
                'value', 43,
                'basis', 'Borrowed from the CP0048. Not derived: the Ultimate''s Stack+ is defined differently from the effective stack of the other bikes.',
                'meaning', 'Frame top to cockpit centreline at the steerer, spacers not included.')
        )
    )
FROM brands b
WHERE c.brand_id = b.id
  AND b.name = 'Canyon'
  AND c.model = 'CP0018 Aerocockpit';

-- ST0035 stem (Endurace CF): same method, 18 mm maximum spacers, 7 sizes.
UPDATE stems s
SET
    -- A value Juraj has changed on the Assumptions page ('user_values') is never overwritten.
    angle_deg = CASE WHEN s.manufacturer_specs->'user_values' ? 'angle_deg' THEN s.angle_deg ELSE -10 END,
    height_mm = CASE WHEN s.manufacturer_specs->'user_values' ? 'height_mm' THEN s.height_mm ELSE 49 END,
    manufacturer_specs = s.manufacturer_specs || jsonb_build_object(
        'estimated_fields', jsonb_build_object(
            'status', 'estimate, not published by Canyon',
            'set_by', 'Juraj',
            'set_on', '2026-12-24',
            'method', 'docs/cockpit-estimates.md',
            'angle_deg', jsonb_build_object(
                'value', -10,
                'basis', 'Fitted to Canyon effective stack and reach across the seven sizes of the Endurace CF: -9.9 degrees (-10.3 to -9.6), largest error 0.6 mm, rounded to -10. Not a usual stem angle, and a separate handlebar adds unknowns, so less certain than the CP0048.'),
            'height_mm', jsonb_build_object(
                'value', 49,
                'basis', 'Implied by effective stack at -9.9 degrees with 18 mm spacers fitted and the bar top as the end of effective stack: 48.7 to 49.6 mm from size S up, 51 to 52 for 2XS and XS.',
                'meaning', 'Frame top to the stem clamp centreline at the steerer, spacers not included: headset cover plus lower part of the clamp.')
        )
    )
FROM brands b
WHERE s.brand_id = b.id
  AND b.name = 'Canyon'
  AND s.model = 'ST0035';

COMMIT;
