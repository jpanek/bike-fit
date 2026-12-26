-- File: seed_bianchi_oltre_2026.sql
-- Purpose: Load the Bianchi Oltre: frame sizes, the cockpits/stems and seatposts listed per size, and the factory parts per size.
-- Loaded once for every trim that shares this geometry: Oltre RC, Pro, Comp (carbon, 'new' line), the founder and team editions and the framesets (the carbon Oltre pages read: one geometry table)
-- Sources (read on the brand's own pages on 26 December 2026):
--   * https://bianchi.com/products/oltre-rc-new
--   * https://bianchi.com/products/oltre-rc-new-2
--   * https://bianchi.com/products/oltre-pro
--   * https://bianchi.com/products/oltre-comp-3
--     (geometry table and drawing legend; 'Cockpit/Stem', 'Handlebar' and 'Seatpost' lines of the spec)
-- NOT PUBLISHED, left empty (default rules on the Assumptions page apply where they exist):
--   * Cockpit and stem angle and height, spacers, seatpost minimum insertion; the page names no model year (2026 is the current line).
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

INSERT INTO brands (name) VALUES ('Bianchi') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'Oltre', 2026, 'Oltre', 'road', 'aero',
           'https://bianchi.com/products/oltre-rc-new', NOW(), FALSE, '{"geometry_source": "bianchi.com product page, geometry table (columns A seat tube, B1 top tube, C chainstay, D BB drop, E head tube, G seat angle, G1 head angle, X reach, Y stack, WB; letters read on the page''s drawing)", "notes": "The Oltre Comp ships with a separate Velomann Aero alloy stem instead of the integrated bar."}'::jsonb
    FROM brands b WHERE b.name = 'Bianchi'
    ON CONFLICT (brand_id, model, model_year) DO UPDATE SET
        family = EXCLUDED.family, category = EXCLUDED.category, type = EXCLUDED.type,
        source_url = EXCLUDED.source_url, manufacturer_specs = EXCLUDED.manufacturer_specs
    RETURNING id
),
size_data (size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg, seat_tube_length_mm,
           head_tube_length_mm, effective_top_tube_mm, wheelbase_mm, chainstay_length_mm,
           bottom_bracket_drop_mm) AS (
    VALUES
        ('47', 470, 385, 70.5, 74.5, 450, 83, 515, 982, 410, 58),
        ('50', 478, 392, 71.5, 74.5, 480, 88, 525, 983, 410, 58),
        ('53', 504, 393, 72, 74, 510, 103, 536, 984, 410, 68),
        ('55', 520, 397, 72.5, 73.5, 530, 118, 550, 988, 410, 68),
        ('57', 536, 402, 73, 73.5, 550, 133, 560, 996, 412, 68),
        ('59', 555, 406, 73, 73, 570, 153, 575, 1005, 412, 68)
),
nc (size, reason) AS (VALUES ('', ''))
INSERT INTO frame_sizes (frame_id, size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg,
                         seat_tube_length_mm, head_tube_length_mm, effective_top_tube_mm, wheelbase_mm,
                         chainstay_length_mm, bottom_bracket_drop_mm,
                         source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, s.size, s.stack_mm::double precision, s.reach_mm::double precision, s.head_tube_angle_deg::double precision,
       s.seat_tube_angle_deg::double precision, s.seat_tube_length_mm::double precision, s.head_tube_length_mm::double precision,
       s.effective_top_tube_mm::double precision, s.wheelbase_mm::double precision, s.chainstay_length_mm::double precision,
       s.bottom_bracket_drop_mm::double precision,
       'https://bianchi.com/products/oltre-rc-new', NOW(), FALSE,
       '{}'::jsonb
         || COALESCE((SELECT jsonb_build_object('not_calculated', nc.reason) FROM nc WHERE nc.size = s.size), '{}'::jsonb)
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

-- cockpit Bianchi Reparto Corse integrated handlebar (Oltre): one row per length.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Bianchi Reparto Corse integrated handlebar (Oltre)', v.length_mm, NULL, NULL, 'https://bianchi.com/products/oltre-rc-new-2', NOW(), FALSE,
       '{"drop_mm": 125, "reach_mm": 80, "note": "Reparto Corse one-piece carbon handlebar/stem; stem length and bar width per size as the page says (90/400 mm sizes 47-50, 100/420 mm 53, 110/420 mm 55-57, 120/440 mm 59). Angle and height not published: default rules apply."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (90.0, '{"one_piece": true}'::jsonb), (100.0, '{"one_piece": true}'::jsonb), (110.0, '{"one_piece": true}'::jsonb), (120.0, '{"one_piece": true}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Bianchi'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = 'Bianchi Reparto Corse integrated handlebar (Oltre)' AND s.length_mm = v.length_mm);

-- stem Velomann Aero stem (Oltre Comp): one row per length.
INSERT INTO stems (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Velomann Aero stem (Oltre Comp)', v.length_mm, NULL, NULL, 'https://bianchi.com/products/oltre-comp-3', NOW(), FALSE,
       '{"note": "Alloy stem; length per size from the page. Height not published: default rule applies."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (90.0, '{}'::jsonb), (100.0, '{}'::jsonb), (110.0, '{}'::jsonb), (120.0, '{}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Bianchi'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'Velomann Aero stem (Oltre Comp)' AND s.length_mm = v.length_mm);

-- seatpost Bianchi Oltre seatpost, 20 mm offset: one row per length. Minimum insertion not published unless stated (default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Bianchi Oltre seatpost, 20 mm offset', 20, v.length_mm, NULL, 'https://bianchi.com/products/oltre-rc-new-2', NOW(), FALSE, '{"shape": "aero", "note": "Aero seatpost; length per size from the page. Minimum insertion not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (280.0), (300.0), (350.0)) AS v(length_mm)
WHERE b.name = 'Bianchi'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'Bianchi Oltre seatpost, 20 mm offset' AND s.length_mm IS NOT DISTINCT FROM v.length_mm);

-- factory configuration "Stock - Bianchi Reparto Corse integrated handlebar (Oltre)" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, cockpit_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Bianchi Reparto Corse integrated handlebar (Oltre)', 'BI-OLTR-INT', pt.id, sp.id, 'https://bianchi.com/products/oltre-rc-new-2', NOW(), FALSE, 'Cockpit length per size (the Oltre RC and Pro).',
       jsonb_build_object('cockpit_model', pt.model, 'cockpit_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('47', 90.0, 280::double precision, 'Bianchi Oltre seatpost, 20 mm offset'), ('50', 90.0, 300::double precision, 'Bianchi Oltre seatpost, 20 mm offset'), ('53', 100.0, 300::double precision, 'Bianchi Oltre seatpost, 20 mm offset'), ('55', 110.0, 300::double precision, 'Bianchi Oltre seatpost, 20 mm offset'), ('57', 110.0, 350::double precision, 'Bianchi Oltre seatpost, 20 mm offset'), ('59', 120.0, 350::double precision, 'Bianchi Oltre seatpost, 20 mm offset')) AS v(size, part_length_mm, post_length_mm, post_model) ON v.size = fs.size
JOIN cockpits pt ON pt.brand_id = b.id AND pt.model = 'Bianchi Reparto Corse integrated handlebar (Oltre)' AND pt.length_mm = v.part_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = v.post_model AND sp.length_mm IS NOT DISTINCT FROM v.post_length_mm
WHERE b.name = 'Bianchi' AND f.model = 'Oltre' AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    cockpit_id = EXCLUDED.cockpit_id, seatpost_id = EXCLUDED.seatpost_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.cockpit_id, 'stock', 'Ships with this size (Stock - Bianchi Reparto Corse integrated handlebar (Oltre)).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Bianchi' AND f.model = 'Oltre' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Bianchi Reparto Corse integrated handlebar (Oltre)' AND fc.cockpit_id IS NOT NULL
ON CONFLICT (frame_size_id, cockpit_id) WHERE frame_size_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

INSERT INTO frame_component_fitments (frame_size_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.seatpost_id, 'stock', 'Ships with this size (Stock - Bianchi Reparto Corse integrated handlebar (Oltre)).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Bianchi' AND f.model = 'Oltre' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Bianchi Reparto Corse integrated handlebar (Oltre)' AND fc.seatpost_id IS NOT NULL
ON CONFLICT (frame_size_id, seatpost_id) WHERE frame_size_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- factory configuration "Stock - Velomann Aero stem (Oltre Comp)" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, stem_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Velomann Aero stem (Oltre Comp)', 'BI-OLTR-STEM', pt.id, sp.id, 'https://bianchi.com/products/oltre-comp-3', NOW(), FALSE, 'Stem length per size (the Oltre Comp).',
       jsonb_build_object('stem_model', pt.model, 'stem_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('47', 90.0, 280::double precision, 'Bianchi Oltre seatpost, 20 mm offset'), ('50', 90.0, 300::double precision, 'Bianchi Oltre seatpost, 20 mm offset'), ('53', 100.0, 300::double precision, 'Bianchi Oltre seatpost, 20 mm offset'), ('55', 110.0, 300::double precision, 'Bianchi Oltre seatpost, 20 mm offset'), ('57', 110.0, 350::double precision, 'Bianchi Oltre seatpost, 20 mm offset'), ('59', 120.0, 350::double precision, 'Bianchi Oltre seatpost, 20 mm offset')) AS v(size, part_length_mm, post_length_mm, post_model) ON v.size = fs.size
JOIN stems pt ON pt.brand_id = b.id AND pt.model = 'Velomann Aero stem (Oltre Comp)' AND pt.length_mm = v.part_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = v.post_model AND sp.length_mm IS NOT DISTINCT FROM v.post_length_mm
WHERE b.name = 'Bianchi' AND f.model = 'Oltre' AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    stem_id = EXCLUDED.stem_id, seatpost_id = EXCLUDED.seatpost_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.stem_id, 'stock', 'Ships with this size (Stock - Velomann Aero stem (Oltre Comp)).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Bianchi' AND f.model = 'Oltre' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Velomann Aero stem (Oltre Comp)' AND fc.stem_id IS NOT NULL
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

INSERT INTO frame_component_fitments (frame_size_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.seatpost_id, 'stock', 'Ships with this size (Stock - Velomann Aero stem (Oltre Comp)).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Bianchi' AND f.model = 'Oltre' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Velomann Aero stem (Oltre Comp)' AND fc.seatpost_id IS NOT NULL
ON CONFLICT (frame_size_id, seatpost_id) WHERE frame_size_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- compatibility: Bianchi Oltre 2026 <- Bianchi Reparto Corse integrated handlebar (Oltre): stock
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Oltre RC and Pro.', 'https://bianchi.com/products/oltre-rc-new-2', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Bianchi'
JOIN cockpits p ON p.model = 'Bianchi Reparto Corse integrated handlebar (Oltre)'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Bianchi'
WHERE f.model = 'Oltre' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Bianchi Oltre 2026 <- Velomann Aero stem (Oltre Comp): stock
INSERT INTO frame_component_fitments (frame_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Oltre Comp.', 'https://bianchi.com/products/oltre-comp-3', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Bianchi'
JOIN stems p ON p.model = 'Velomann Aero stem (Oltre Comp)'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Bianchi'
WHERE f.model = 'Oltre' AND f.model_year = 2026
ON CONFLICT (frame_id, stem_id) WHERE frame_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Bianchi Oltre 2026 <- Bianchi Oltre seatpost, 20 mm offset: stock
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships with the sizes that list it on the page ([280, 300, 350] mm).', 'https://bianchi.com/products/oltre-rc-new-2', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Bianchi'
JOIN seatposts p ON p.model = 'Bianchi Oltre seatpost, 20 mm offset'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Bianchi'
WHERE f.model = 'Oltre' AND f.model_year = 2026
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

COMMIT;
