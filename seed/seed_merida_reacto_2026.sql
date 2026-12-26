-- File: seed_merida_reacto_2026.sql
-- Purpose: Load the Merida Reacto: frame sizes, the cockpits and stems listed per size, and the factory parts per size.
-- Loaded once for every trim that shares this geometry: Reacto One, 10k, Team, Pro, 9000, 8000, 7000, 6000, 5000 and 4000 (ten pages read: identical geometry tables)
-- Sources (read on the brand's own pages on 26 December 2026):
--   * https://www.merida-bikes.com/en/bike/5927/reacto-one
--   * https://www.merida-bikes.com/en/bike/5926/reacto-team
--   * https://www.merida-bikes.com/en/bike/5928/reacto-pro
--   * https://www.merida-bikes.com/en/bike/5934/reacto-5000
--     (geometry table, every size; 'handlebar stem' and 'seat post' lines of the spec)
-- NOT PUBLISHED, left empty (default rules on the Assumptions page apply where they exist):
--   * Cockpit angle and height (stem angle -9 degrees is published only for the alloy EXPERT SL 2PII stem), seatpost length, spacers, minimum insertion; the page names no model year (2026 is the current line).
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

INSERT INTO brands (name) VALUES ('Merida') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'Reacto', 2026, 'Reacto', 'road', 'aero',
           'https://www.merida-bikes.com/en/bike/5927/reacto-one', NOW(), FALSE, '{"geometry_source": "merida-bikes.com bike pages, geometry table", "notes": ""}'::jsonb
    FROM brands b WHERE b.name = 'Merida'
    ON CONFLICT (brand_id, model, model_year) DO UPDATE SET
        family = EXCLUDED.family, category = EXCLUDED.category, type = EXCLUDED.type,
        source_url = EXCLUDED.source_url, manufacturer_specs = EXCLUDED.manufacturer_specs
    RETURNING id
),
size_data (size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg, seat_tube_length_mm,
           head_tube_length_mm, effective_top_tube_mm, wheelbase_mm, chainstay_length_mm,
           bottom_bracket_drop_mm) AS (
    VALUES
        ('3XS', 512, 373, 70.5, 75.5, 440, 100, 506, 981, 410, 70),
        ('XXS', 517, 377, 70.5, 74.5, 470, 105, 521, 987, 410, 70),
        ('XS', 529, 384, 72, 74, 500, 112, 535, 984, 410, 70),
        ('S', 542, 390, 72.5, 74, 520, 128, 545, 992, 410, 66),
        ('M', 557, 395, 73.5, 73.5, 540, 140, 560, 992, 410, 66),
        ('L', 571, 400, 73.5, 73, 560, 155, 575, 1002, 410, 66),
        ('XL', 593, 409, 74, 73, 590, 175, 590, 1011, 410, 66)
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
       'https://www.merida-bikes.com/en/bike/5927/reacto-one', NOW(), FALSE,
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

-- cockpit MERIDA TEAM CW AERO: one row per length.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'MERIDA TEAM CW AERO', v.length_mm, NULL, NULL, 'https://www.merida-bikes.com/en/bike/5927/reacto-one', NOW(), FALSE,
       '{"note": "One-piece cockpit; stem length per size from the page (90 mm 3XS-XS, 100 mm S, 110 mm M/L, 120 mm XL). Angle and height not published unless stated: default rules apply."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (90.0, '{"one_piece": true}'::jsonb), (100.0, '{"one_piece": true}'::jsonb), (110.0, '{"one_piece": true}'::jsonb), (120.0, '{"one_piece": true}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Merida'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = 'MERIDA TEAM CW AERO' AND s.length_mm = v.length_mm);

-- cockpit Vision Metron 5D ACR EVO: one row per length.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Vision Metron 5D ACR EVO', v.length_mm, NULL, NULL, 'https://www.merida-bikes.com/en/bike/5926/reacto-team', NOW(), FALSE,
       '{"note": "One-piece cockpit; stem length per size from the page (90 mm 3XS-XS, 100 mm S, 110 mm M/L, 120 mm XL). Angle and height not published unless stated: default rules apply."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (90.0, '{"one_piece": true}'::jsonb), (100.0, '{"one_piece": true}'::jsonb), (110.0, '{"one_piece": true}'::jsonb), (120.0, '{"one_piece": true}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Merida'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = 'Vision Metron 5D ACR EVO' AND s.length_mm = v.length_mm);

-- cockpit MERIDA TEAM ONE-PIECE INTEGRATED: one row per length.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'MERIDA TEAM ONE-PIECE INTEGRATED', v.length_mm, NULL, NULL, 'https://www.merida-bikes.com/en/bike/5928/reacto-pro', NOW(), FALSE,
       '{"note": "One-piece cockpit; stem length per size from the page (90 mm 3XS-XS, 100 mm S, 110 mm M/L, 120 mm XL). Angle and height not published unless stated: default rules apply."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (90.0, '{"one_piece": true}'::jsonb), (100.0, '{"one_piece": true}'::jsonb), (110.0, '{"one_piece": true}'::jsonb), (120.0, '{"one_piece": true}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Merida'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = 'MERIDA TEAM ONE-PIECE INTEGRATED' AND s.length_mm = v.length_mm);

-- stem MERIDA EXPERT SL 2PII: one row per length.
INSERT INTO stems (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'MERIDA EXPERT SL 2PII', v.length_mm, -9, NULL, 'https://www.merida-bikes.com/en/bike/5934/reacto-5000', NOW(), FALSE,
       '{"note": "Alloy stem; length per size from the page. Height not published: default rule applies."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (90.0, '{}'::jsonb), (100.0, '{}'::jsonb), (110.0, '{}'::jsonb), (120.0, '{}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Merida'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'MERIDA EXPERT SL 2PII' AND s.length_mm = v.length_mm);

-- seatpost MERIDA REACTO V S-FLEX aero seatpost, 0 mm setback: one row per length. Minimum insertion not published unless stated (default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'MERIDA REACTO V S-FLEX aero seatpost, 0 mm setback', 0, v.length_mm, NULL, 'https://www.merida-bikes.com/en/bike/5927/reacto-one', NOW(), FALSE, '{"shape": "aero", "note": "Aero shape, 0 mm setback; length not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (NULL::double precision)) AS v(length_mm)
WHERE b.name = 'Merida'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'MERIDA REACTO V S-FLEX aero seatpost, 0 mm setback' AND s.length_mm IS NOT DISTINCT FROM v.length_mm);

-- factory configuration "Stock - MERIDA TEAM CW AERO" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, cockpit_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - MERIDA TEAM CW AERO', 'MER-MERIDA-TEA', pt.id, 'https://www.merida-bikes.com/en/bike/5927/reacto-one', NOW(), FALSE, 'Cockpit length per size (page of the Reacto One and 10k).',
       jsonb_build_object('cockpit_model', pt.model, 'cockpit_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('3XS', 90.0), ('XXS', 90.0), ('XS', 90.0), ('S', 100.0), ('M', 110.0), ('L', 110.0), ('XL', 120.0)) AS v(size, part_length_mm) ON v.size = fs.size
JOIN cockpits pt ON pt.brand_id = b.id AND pt.model = 'MERIDA TEAM CW AERO' AND pt.length_mm = v.part_length_mm

WHERE b.name = 'Merida' AND f.model = 'Reacto' AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    cockpit_id = EXCLUDED.cockpit_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.cockpit_id, 'stock', 'Ships with this size (Stock - MERIDA TEAM CW AERO).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Merida' AND f.model = 'Reacto' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - MERIDA TEAM CW AERO' AND fc.cockpit_id IS NOT NULL
ON CONFLICT (frame_size_id, cockpit_id) WHERE frame_size_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- factory configuration "Stock - Vision Metron 5D ACR EVO" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, cockpit_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Vision Metron 5D ACR EVO', 'MER-VISION-MET', pt.id, 'https://www.merida-bikes.com/en/bike/5926/reacto-team', NOW(), FALSE, 'Cockpit length per size (page of the Reacto Team, 9000 and 8000).',
       jsonb_build_object('cockpit_model', pt.model, 'cockpit_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('3XS', 90.0), ('XXS', 90.0), ('XS', 90.0), ('S', 100.0), ('M', 110.0), ('L', 110.0), ('XL', 120.0)) AS v(size, part_length_mm) ON v.size = fs.size
JOIN cockpits pt ON pt.brand_id = b.id AND pt.model = 'Vision Metron 5D ACR EVO' AND pt.length_mm = v.part_length_mm

WHERE b.name = 'Merida' AND f.model = 'Reacto' AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    cockpit_id = EXCLUDED.cockpit_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.cockpit_id, 'stock', 'Ships with this size (Stock - Vision Metron 5D ACR EVO).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Merida' AND f.model = 'Reacto' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Vision Metron 5D ACR EVO' AND fc.cockpit_id IS NOT NULL
ON CONFLICT (frame_size_id, cockpit_id) WHERE frame_size_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- factory configuration "Stock - MERIDA TEAM ONE-PIECE INTEGRATED" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, cockpit_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - MERIDA TEAM ONE-PIECE INTEGRATED', 'MER-MERIDA-TEA', pt.id, 'https://www.merida-bikes.com/en/bike/5928/reacto-pro', NOW(), FALSE, 'Cockpit length per size (page of the Reacto Pro, 7000 and 6000).',
       jsonb_build_object('cockpit_model', pt.model, 'cockpit_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('3XS', 90.0), ('XXS', 90.0), ('XS', 90.0), ('S', 100.0), ('M', 110.0), ('L', 110.0), ('XL', 120.0)) AS v(size, part_length_mm) ON v.size = fs.size
JOIN cockpits pt ON pt.brand_id = b.id AND pt.model = 'MERIDA TEAM ONE-PIECE INTEGRATED' AND pt.length_mm = v.part_length_mm

WHERE b.name = 'Merida' AND f.model = 'Reacto' AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    cockpit_id = EXCLUDED.cockpit_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.cockpit_id, 'stock', 'Ships with this size (Stock - MERIDA TEAM ONE-PIECE INTEGRATED).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Merida' AND f.model = 'Reacto' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - MERIDA TEAM ONE-PIECE INTEGRATED' AND fc.cockpit_id IS NOT NULL
ON CONFLICT (frame_size_id, cockpit_id) WHERE frame_size_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- factory configuration "Stock - MERIDA EXPERT SL 2PII" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, stem_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - MERIDA EXPERT SL 2PII', 'MER-MERIDA-EXP', pt.id, 'https://www.merida-bikes.com/en/bike/5934/reacto-5000', NOW(), FALSE, 'Stem length per size (page of the Reacto 5000 and 4000).',
       jsonb_build_object('stem_model', pt.model, 'stem_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('3XS', 90.0), ('XXS', 90.0), ('XS', 90.0), ('S', 100.0), ('M', 110.0), ('L', 110.0), ('XL', 120.0)) AS v(size, part_length_mm) ON v.size = fs.size
JOIN stems pt ON pt.brand_id = b.id AND pt.model = 'MERIDA EXPERT SL 2PII' AND pt.length_mm = v.part_length_mm

WHERE b.name = 'Merida' AND f.model = 'Reacto' AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    stem_id = EXCLUDED.stem_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.stem_id, 'stock', 'Ships with this size (Stock - MERIDA EXPERT SL 2PII).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Merida' AND f.model = 'Reacto' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - MERIDA EXPERT SL 2PII' AND fc.stem_id IS NOT NULL
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- compatibility: Merida Reacto 2026 <- MERIDA TEAM CW AERO: stock
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Reacto One and 10k.', 'https://www.merida-bikes.com/en/bike/5927/reacto-one', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Merida'
JOIN cockpits p ON p.model = 'MERIDA TEAM CW AERO'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Merida'
WHERE f.model = 'Reacto' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Merida Reacto 2026 <- Vision Metron 5D ACR EVO: stock
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Reacto Team, 9000 and 8000.', 'https://www.merida-bikes.com/en/bike/5926/reacto-team', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Merida'
JOIN cockpits p ON p.model = 'Vision Metron 5D ACR EVO'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Merida'
WHERE f.model = 'Reacto' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Merida Reacto 2026 <- MERIDA TEAM ONE-PIECE INTEGRATED: stock
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Reacto Pro, 7000 and 6000.', 'https://www.merida-bikes.com/en/bike/5928/reacto-pro', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Merida'
JOIN cockpits p ON p.model = 'MERIDA TEAM ONE-PIECE INTEGRATED'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Merida'
WHERE f.model = 'Reacto' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Merida Reacto 2026 <- MERIDA EXPERT SL 2PII: stock
INSERT INTO frame_component_fitments (frame_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Reacto 5000 and 4000.', 'https://www.merida-bikes.com/en/bike/5934/reacto-5000', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Merida'
JOIN stems p ON p.model = 'MERIDA EXPERT SL 2PII'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Merida'
WHERE f.model = 'Reacto' AND f.model_year = 2026
ON CONFLICT (frame_id, stem_id) WHERE frame_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Merida Reacto 2026 <- MERIDA REACTO V S-FLEX aero seatpost, 0 mm setback: stock
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on every Reacto (all ten Reacto pages read).', 'https://www.merida-bikes.com/en/bike/5927/reacto-one', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Merida'
JOIN seatposts p ON p.model = 'MERIDA REACTO V S-FLEX aero seatpost, 0 mm setback'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Merida'
WHERE f.model = 'Reacto' AND f.model_year = 2026
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

COMMIT;
