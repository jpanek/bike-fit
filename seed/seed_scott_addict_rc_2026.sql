-- File: seed_scott_addict_rc_2026.sql
-- Purpose: Load the Scott Addict RC: frame sizes, the Syncros stem and one-piece carbon combo cockpit, the seatposts and the factory stem and cockpit per size.
-- Loaded once for every trim that shares this geometry: Addict RC Ultimate, Pro, Team, 10, 20, 25, 30 and the framesets (pages for Ultimate, Pro, 20, 30 and the Ultimate frameset read: the geometry tables are identical)
-- Sources (read on the brand's own pages on 26 December 2026):
--   * https://www.scott-sports.com/global/en/product/scott-addict-rc-ultimate-bike?article=4233068096002
--   * https://www.scott-sports.com/global/en/product/scott-addict-rc-20-bike?article=4256858527002
--   * https://www.scott-sports.com/global/en/product/scott-addict-rc-30-bike?article=4256868522002
--     (geometry tab, every size; spec tab for the stem, bar and seatpost names). Trims checked: Ultimate, Pro, Team, 10, 20, 25, 30 and the Ultimate, Pro and Team Replica framesets (the Ultimate, Pro, RC 20, RC 30 and frameset pages printed identical geometry tables)
-- NOT PUBLISHED, left empty (default rules on the Assumptions page apply where they exist):
--   * Seatpost lengths and offsets, stem and cockpit angle and height, spacers, seatpost minimum insertion.
--   * Seat tube length: the table's 'BB center to top of seattube' is used (the page has no other seat tube figure).
--   * The page names no model year.
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

INSERT INTO brands (name) VALUES ('Scott') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'Addict RC', 2026, 'Addict', 'road', 'race',
           'https://www.scott-sports.com/global/en/products/bike-bikes-road-race-addict-rc', NOW(), FALSE, '{"geometry_source": "scott-sports.com/global product pages, ''Geometry'' tab (identical on every trim page read)", "notes": "The pages name no model year; 2026 is the current line on 26 December 2026. "}'::jsonb
    FROM brands b WHERE b.name = 'Scott'
    ON CONFLICT (brand_id, model, model_year) DO UPDATE SET
        family = EXCLUDED.family, category = EXCLUDED.category, type = EXCLUDED.type,
        source_url = EXCLUDED.source_url, manufacturer_specs = EXCLUDED.manufacturer_specs
    RETURNING id
),
size_data (size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg, seat_tube_length_mm,
           head_tube_length_mm, effective_top_tube_mm, wheelbase_mm, chainstay_length_mm,
           bottom_bracket_drop_mm) AS (
    VALUES
        ('XXS (47)', 501.3, 379.4, 71.3, 74.5, 422.5, 90, 519, 977, 410, 74),
        ('XS (49)', 512.5, 386.3, 71.8, 74.5, 442.5, 100, 528, 983.2, 410, 74),
        ('S (52)', 525.5, 391.6, 72.3, 74, 462.1, 113, 542, 988.8, 410, 73),
        ('M (54)', 543.3, 395.2, 72.8, 73.6, 482, 130, 555, 990.8, 410, 72),
        ('L (56)', 564.5, 402.6, 73.4, 73.3, 502.2, 150, 572, 999, 410, 72),
        ('XL (58)', 584.3, 406.1, 73.6, 72.8, 522.3, 170, 586, 1006.4, 410, 72),
        ('XXL (61)', 604.2, 411.3, 73.8, 72.5, 542.4, 190, 602, 1015.4, 410, 72)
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
       'https://www.scott-sports.com/global/en/products/bike-bikes-road-race-addict-rc', NOW(), FALSE,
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

-- cockpit Syncros IC-R100-SL carbon combo: one row per length.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Syncros IC-R100-SL carbon combo', v.length_mm, NULL, NULL, 'https://www.scott-sports.com/global/en/product/scott-addict-rc-ultimate-bike?article=4233068096002', NOW(), FALSE,
       '{"note": "One-piece carbon combo bar/stem; the geometry tab lists the stem length per size (80 to 120 mm). Angle and height not published: default rules apply."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (80.0, '{"one_piece": true}'::jsonb), (90.0, '{"one_piece": true}'::jsonb), (100.0, '{"one_piece": true}'::jsonb), (110.0, '{"one_piece": true}'::jsonb), (120.0, '{"one_piece": true}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Scott'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = 'Syncros IC-R100-SL carbon combo' AND s.length_mm = v.length_mm);

-- stem Syncros ST-R100-AL: one row per length.
INSERT INTO stems (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Syncros ST-R100-AL', v.length_mm, NULL, NULL, 'https://www.scott-sports.com/global/en/product/scott-addict-rc-20-bike?article=4256858527002', NOW(), FALSE,
       '{"note": "Separate alloy/carbon stem; length per size from the geometry tab. Angle and height not published: default rules apply."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (80.0, '{}'::jsonb), (90.0, '{}'::jsonb), (100.0, '{}'::jsonb), (110.0, '{}'::jsonb), (120.0, '{}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Scott'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'Syncros ST-R100-AL' AND s.length_mm = v.length_mm);

-- seatpost Syncros SP-R100-SL seatpost: one row per length. Minimum insertion not published unless stated (default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Syncros SP-R100-SL seatpost', NULL, v.length_mm, NULL, 'https://www.scott-sports.com/global/en/product/scott-addict-rc-ultimate-bike?article=4233068096002', NOW(), FALSE, '{"note": "Length and offset not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (NULL::double precision)) AS v(length_mm)
WHERE b.name = 'Scott'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'Syncros SP-R100-SL seatpost' AND s.length_mm IS NOT DISTINCT FROM v.length_mm);

-- seatpost Syncros SP-R101-CF seatpost: one row per length. Minimum insertion not published unless stated (default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Syncros SP-R101-CF seatpost', NULL, v.length_mm, NULL, 'https://www.scott-sports.com/global/en/product/scott-addict-rc-30-bike?article=4256868522002', NOW(), FALSE, '{"note": "Length and offset not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (NULL::double precision)) AS v(length_mm)
WHERE b.name = 'Scott'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'Syncros SP-R101-CF seatpost' AND s.length_mm IS NOT DISTINCT FROM v.length_mm);

-- factory configuration "Stock - Syncros ST-R100-AL" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, stem_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Syncros ST-R100-AL', 'SCOTT-STEM', pt.id, 'https://www.scott-sports.com/global/en/product/scott-addict-rc-20-bike?article=4256858527002', NOW(), FALSE, 'Factory stem length per size (geometry tab, row N ''stem length'').',
       jsonb_build_object('stem_model', pt.model, 'stem_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('XXS (47)', 80.0), ('XS (49)', 90.0), ('S (52)', 100.0), ('M (54)', 110.0), ('L (56)', 110.0), ('XL (58)', 120.0), ('XXL (61)', 120.0)) AS v(size, part_length_mm) ON v.size = fs.size
JOIN stems pt ON pt.brand_id = b.id AND pt.model = 'Syncros ST-R100-AL' AND pt.length_mm = v.part_length_mm

WHERE b.name = 'Scott' AND f.model = 'Addict RC' AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    stem_id = EXCLUDED.stem_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.stem_id, 'stock', 'Ships with this size (Stock - Syncros ST-R100-AL).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Scott' AND f.model = 'Addict RC' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Syncros ST-R100-AL' AND fc.stem_id IS NOT NULL
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- factory configuration "Stock - Syncros IC-R100-SL carbon combo" per size
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, cockpit_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Syncros IC-R100-SL carbon combo', 'SCOTT-COCKPIT', pt.id, 'https://www.scott-sports.com/global/en/product/scott-addict-rc-ultimate-bike?article=4233068096002', NOW(), FALSE, 'Cockpit length per size (the same row N).',
       jsonb_build_object('cockpit_model', pt.model, 'cockpit_length_mm', pt.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('XXS (47)', 80.0), ('XS (49)', 90.0), ('S (52)', 100.0), ('M (54)', 110.0), ('L (56)', 110.0), ('XL (58)', 120.0), ('XXL (61)', 120.0)) AS v(size, part_length_mm) ON v.size = fs.size
JOIN cockpits pt ON pt.brand_id = b.id AND pt.model = 'Syncros IC-R100-SL carbon combo' AND pt.length_mm = v.part_length_mm

WHERE b.name = 'Scott' AND f.model = 'Addict RC' AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    cockpit_id = EXCLUDED.cockpit_id, source_url = EXCLUDED.source_url, notes = EXCLUDED.notes,
    manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.cockpit_id, 'stock', 'Ships with this size (Stock - Syncros IC-R100-SL carbon combo).', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
WHERE b.name = 'Scott' AND f.model = 'Addict RC' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Syncros IC-R100-SL carbon combo' AND fc.cockpit_id IS NOT NULL
ON CONFLICT (frame_size_id, cockpit_id) WHERE frame_size_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

-- compatibility: Scott Addict RC 2026 <- Syncros ST-R100-AL: stock
INSERT INTO frame_component_fitments (frame_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the cheaper Addict RC builds; stem length per size as the geometry tab lists.', 'https://www.scott-sports.com/global/en/product/scott-addict-rc-20-bike?article=4256858527002', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Scott'
JOIN stems p ON p.model = 'Syncros ST-R100-AL'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Scott'
WHERE f.model = 'Addict RC' AND f.model_year = 2026
ON CONFLICT (frame_id, stem_id) WHERE frame_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Scott Addict RC 2026 <- Syncros IC-R100-SL carbon combo: stock
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Addict RC Ultimate and Pro.', 'https://www.scott-sports.com/global/en/product/scott-addict-rc-ultimate-bike?article=4233068096002', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Scott'
JOIN cockpits p ON p.model = 'Syncros IC-R100-SL carbon combo'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Scott'
WHERE f.model = 'Addict RC' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Scott Addict RC 2026 <- Syncros SP-R100-SL seatpost: stock
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Addict RC Ultimate, Pro and the framesets.', 'https://www.scott-sports.com/global/en/product/scott-addict-rc-ultimate-bike?article=4233068096002', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Scott'
JOIN seatposts p ON p.model = 'Syncros SP-R100-SL seatpost'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Scott'
WHERE f.model = 'Addict RC' AND f.model_year = 2026
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Scott Addict RC 2026 <- Syncros SP-R101-CF seatpost: stock
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Addict RC 20 and 30.', 'https://www.scott-sports.com/global/en/product/scott-addict-rc-30-bike?article=4256868522002', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Scott'
JOIN seatposts p ON p.model = 'Syncros SP-R101-CF seatpost'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Scott'
WHERE f.model = 'Addict RC' AND f.model_year = 2026
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

COMMIT;
