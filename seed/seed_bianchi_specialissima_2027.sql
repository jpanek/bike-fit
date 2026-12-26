-- File: seed_bianchi_specialissima_2027.sql
-- Purpose: Load the Bianchi Specialissima: frame sizes, the cockpits/stems and seatposts listed per size, and the factory parts per size.
-- Loaded once for every trim that shares this geometry: Specialissima RC, Pro, Comp, the Tour de France, Pantani and Founder editions and the RC and Pro framesets (all fifteen pages of the collection read: one geometry table)
-- Sources (read on the brand's own pages on 26 December 2026):
--   * https://bianchi.com/products/specialissima-rc-2027
--   * https://bianchi.com/products/specialissima-2027-2
--   * https://bianchi.com/products/specialissima-pro-2027
--   * https://bianchi.com/products/specialissima-tour-de-france
--   * https://bianchi.com/products/specialissima-rc-pantani
--     (geometry table and drawing legend; 'Cockpit/Stem', 'Handlebar' and 'Seatpost' lines of the spec)
-- NOT PUBLISHED, left empty (default rules on the Assumptions page apply where they exist):
--   * Cockpit angle and height, spacers, seatpost minimum insertion.
--   * 'Specialissima RC 2027': the page names 2027 in its address; model year taken from it.
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

INSERT INTO brands (name) VALUES ('Bianchi') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'Specialissima', 2027, 'Specialissima', 'road', 'race',
           'https://bianchi.com/products/specialissima-rc-2027', NOW(), FALSE, '{"geometry_source": "bianchi.com product page, geometry table (columns A seat tube, B1 top tube, C chainstay, D BB drop, E head tube, G seat angle, G1 head angle, X reach, Y stack, WB; letters read on the page''s drawing)", "notes": "The Pantani and Founder editions list a 20 mm offset post in 280/300/350 mm lengths (not the 0 mm post); not loaded separately."}'::jsonb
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
        ('47', 486, 379, 70.5, 74.5, 420, 100, 514, 982, 410, 58),
        ('50', 494, 387, 71.5, 74.5, 450, 105, 524, 983, 410, 58),
        ('53', 520, 386, 72, 74, 480, 120, 535, 984, 410, 68),
        ('55', 536, 391, 72.5, 73.5, 500, 135, 550, 988, 410, 68),
        ('57', 552, 397, 73, 73.5, 520, 150, 560, 996, 412, 68),
        ('59', 571, 400, 73, 73, 540, 170, 575, 1005, 412, 68)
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
       'https://bianchi.com/products/specialissima-rc-2027', NOW(), FALSE,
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

-- cockpit Bianchi Reparto Corse integrated handlebar (Specialissima, Acros ICR): one row per length.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Bianchi Reparto Corse integrated handlebar (Specialissima, Acros ICR)', v.length_mm, NULL, NULL, 'https://bianchi.com/products/specialissima-rc-2027', NOW(), FALSE,
       '{"drop_mm": 125, "reach_mm": 80, "note": "Reparto Corse one-piece carbon handlebar/stem; stem length and bar width per size as the page says (90/380 mm sizes 47-50, 100/380 mm 53, 110/400 mm 55-57, 120/420 mm 59). Angle and height not published: default rules apply."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (90.0, '{"one_piece": true}'::jsonb), (100.0, '{"one_piece": true}'::jsonb), (110.0, '{"one_piece": true}'::jsonb), (120.0, '{"one_piece": true}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Bianchi'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = 'Bianchi Reparto Corse integrated handlebar (Specialissima, Acros ICR)' AND s.length_mm = v.length_mm);

-- seatpost Bianchi Specialissima seatpost, 0 mm offset: one row per length. Minimum insertion not published unless stated (default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Bianchi Specialissima seatpost, 0 mm offset', 0, v.length_mm, NULL, 'https://bianchi.com/products/specialissima-rc-2027', NOW(), FALSE, '{"shape": "aero", "note": "Aero seatpost; length per size from the page. Minimum insertion not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (280.0), (300.0)) AS v(length_mm)
WHERE b.name = 'Bianchi'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'Bianchi Specialissima seatpost, 0 mm offset' AND s.length_mm IS NOT DISTINCT FROM v.length_mm);

-- seatpost Bianchi Specialissima seatpost, 20 mm offset: one row per length. Minimum insertion not published unless stated (default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Bianchi Specialissima seatpost, 20 mm offset', 20, v.length_mm, NULL, 'https://bianchi.com/products/specialissima-rc-2027', NOW(), FALSE, '{"shape": "aero", "note": "Aero seatpost; length per size from the page. Minimum insertion not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (350.0)) AS v(length_mm)
WHERE b.name = 'Bianchi'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'Bianchi Specialissima seatpost, 20 mm offset' AND s.length_mm IS NOT DISTINCT FROM v.length_mm);

-- factory configuration "Stock - Bianchi Reparto Corse integrated handlebar (Specialissima, Acros ICR)" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, cockpit_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Bianchi Reparto Corse integrated handlebar (Specialissima, Acros ICR)', 'BI-SPEC-INT', pt.id, sp.id, 'https://bianchi.com/products/specialissima-rc-2027', NOW(), FALSE, 'Cockpit length per size (the Specialissima RC, Pro and Comp (and the special editions)).',
       jsonb_build_object('cockpit_model', pt.model, 'cockpit_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('47', 90.0, 280::double precision, 'Bianchi Specialissima seatpost, 0 mm offset'), ('50', 90.0, 300::double precision, 'Bianchi Specialissima seatpost, 0 mm offset'), ('53', 100.0, 300::double precision, 'Bianchi Specialissima seatpost, 0 mm offset'), ('55', 110.0, 350::double precision, 'Bianchi Specialissima seatpost, 20 mm offset'), ('57', 110.0, 350::double precision, 'Bianchi Specialissima seatpost, 20 mm offset'), ('59', 120.0, 350::double precision, 'Bianchi Specialissima seatpost, 20 mm offset')) AS v(size, part_length_mm, post_length_mm, post_model) ON v.size = fs.size
JOIN cockpits pt ON pt.brand_id = b.id AND pt.model = 'Bianchi Reparto Corse integrated handlebar (Specialissima, Acros ICR)' AND pt.length_mm = v.part_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = v.post_model AND sp.length_mm IS NOT DISTINCT FROM v.post_length_mm
WHERE b.name = 'Bianchi' AND f.model = 'Specialissima' AND f.model_year = 2027
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    cockpit_id = EXCLUDED.cockpit_id, seatpost_id = EXCLUDED.seatpost_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.cockpit_id, 'stock', 'Ships with this size (Stock - Bianchi Reparto Corse integrated handlebar (Specialissima, Acros ICR)).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Bianchi' AND f.model = 'Specialissima' AND f.model_year = 2027
  AND fc.configuration_name = 'Stock - Bianchi Reparto Corse integrated handlebar (Specialissima, Acros ICR)' AND fc.cockpit_id IS NOT NULL
ON CONFLICT (frame_size_id, cockpit_id) WHERE frame_size_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

INSERT INTO frame_component_fitments (frame_size_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.seatpost_id, 'stock', 'Ships with this size (Stock - Bianchi Reparto Corse integrated handlebar (Specialissima, Acros ICR)).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Bianchi' AND f.model = 'Specialissima' AND f.model_year = 2027
  AND fc.configuration_name = 'Stock - Bianchi Reparto Corse integrated handlebar (Specialissima, Acros ICR)' AND fc.seatpost_id IS NOT NULL
ON CONFLICT (frame_size_id, seatpost_id) WHERE frame_size_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- compatibility: Bianchi Specialissima 2027 <- Bianchi Reparto Corse integrated handlebar (Specialissima, Acros ICR): stock
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Specialissima RC, Pro and Comp (and the special editions).', 'https://bianchi.com/products/specialissima-rc-2027', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Bianchi'
JOIN cockpits p ON p.model = 'Bianchi Reparto Corse integrated handlebar (Specialissima, Acros ICR)'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Bianchi'
WHERE f.model = 'Specialissima' AND f.model_year = 2027
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Bianchi Specialissima 2027 <- Bianchi Specialissima seatpost, 0 mm offset: stock
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships with the sizes that list it on the page ([280, 300] mm).', 'https://bianchi.com/products/specialissima-rc-2027', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Bianchi'
JOIN seatposts p ON p.model = 'Bianchi Specialissima seatpost, 0 mm offset'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Bianchi'
WHERE f.model = 'Specialissima' AND f.model_year = 2027
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Bianchi Specialissima 2027 <- Bianchi Specialissima seatpost, 20 mm offset: stock
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships with the sizes that list it on the page ([350] mm).', 'https://bianchi.com/products/specialissima-rc-2027', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Bianchi'
JOIN seatposts p ON p.model = 'Bianchi Specialissima seatpost, 20 mm offset'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Bianchi'
WHERE f.model = 'Specialissima' AND f.model_year = 2027
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

COMMIT;
