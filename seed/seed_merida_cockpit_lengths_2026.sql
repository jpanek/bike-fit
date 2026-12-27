-- File: seed_merida_cockpit_lengths_2026.sql
-- Purpose: Merida parts sold separately that no bike read ships with: TEAM CW 1P cockpit 130 and 140 mm (the spare parts tab of the
--          Reacto One, Team, Pro and 5000 pages lists 380/400/420 mm wide x 90 to 140 mm), the TEAM SL 1P cockpit 90 to 130 mm
--          (merida-bikes.com accessory page), the EXPERT SL 2P stem 80 mm (accessory page: 80 to 120 mm, -9 degrees).
--          Both cockpits are marked as fitting the Reacto, not as stock. Read 27 December 2026.
-- Not loaded: the TEAM SL stem (+/- 6 degrees, sign unknown), Merida's other stems and bars (no frame page lists them as fitting).
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

-- cockpit MERIDA TEAM CW AERO: one row per length.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'MERIDA TEAM CW AERO', v.length_mm, NULL, NULL, 'https://www.merida-bikes.com/en-au/bike/5927/reacto-one', NOW(), FALSE,
       '{"note": "One-piece cockpit (spare part ''TEAM CW 1P cockpit 2027'' on the Reacto pages, 380/400/420 mm wide, 90 to 140 mm long). 130 and 140 mm ship on no stock bike read: sold separately. Angle and height not published: default rules apply."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (130.0, '{"one_piece": true, "sold_separately": true}'::jsonb), (140.0, '{"one_piece": true, "sold_separately": true}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Merida'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = 'MERIDA TEAM CW AERO' AND s.length_mm = v.length_mm);

-- cockpit MERIDA TEAM SL 1P: one row per length.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'MERIDA TEAM SL 1P', v.length_mm, NULL, NULL, 'https://www.merida-bikes.com/en/accessory/1501/team-sl-1p-cockpit-road', NOW(), FALSE,
       '{"note": "One-piece cockpit sold as an accessory, 400/420/440 mm wide, drop 125 mm, reach 75 mm, flare 2 degrees, carbon, 280 g. Listed as ''TEAM SL 1P cockpit 2022'' in the spare parts of the Reacto pages. Angle and height not published: default rules apply."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (90.0, '{"one_piece": true, "sold_separately": true, "widths_mm": [400, 420, 440]}'::jsonb), (100.0, '{"one_piece": true, "sold_separately": true, "widths_mm": [400, 420, 440]}'::jsonb), (110.0, '{"one_piece": true, "sold_separately": true, "widths_mm": [400, 420, 440]}'::jsonb), (120.0, '{"one_piece": true, "sold_separately": true, "widths_mm": [400, 420, 440]}'::jsonb), (130.0, '{"one_piece": true, "sold_separately": true, "widths_mm": [400, 420, 440]}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Merida'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = 'MERIDA TEAM SL 1P' AND s.length_mm = v.length_mm);

-- stem MERIDA EXPERT SL 2PII: one row per length.
INSERT INTO stems (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'MERIDA EXPERT SL 2PII', v.length_mm, -9, NULL, 'https://www.merida-bikes.com/en/accessory/1670/merida-expert-sl-2p-negativ', NOW(), FALSE,
       '{"note": "Alloy stem, -9 degrees, 80 to 120 mm on Merida''s accessory page (EXPERT SL 2P negativ); 80 mm ships on no bike read: sold separately. Height not published: default rule applies."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (80.0, '{"sold_separately": true}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Merida'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'MERIDA EXPERT SL 2PII' AND s.length_mm = v.length_mm);

-- compatibility: Merida Reacto 2026 <- MERIDA TEAM CW AERO: compatible
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'compatible', 'Listed as a spare part of the Reacto One, Team, Pro and 5000 pages (''TEAM CW 1P cockpit 2027'': 380/400/420 mm wide, 90 to 140 mm long). 130 and 140 mm do not ship on a bike.', 'https://www.merida-bikes.com/en-au/bike/5927/reacto-one', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Merida'
JOIN cockpits p ON p.model = 'MERIDA TEAM CW AERO'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Merida'
WHERE f.model = 'Reacto' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.basis <> 'brand_spec';

-- MERIDA TEAM SL 1P on the Reacto: not known. The Reacto One spare parts show a "TEAM SL 1P cockpit 2022" tab whose size table is
-- "see separate table" (not on the page); accessory 1501 (https://www.merida-bikes.com/en/accessory/1501/team-sl-1p-cockpit-road, 90-130 mm x
-- 400/420/440 mm, 15 variants, page read in full) names no frame or year, and a second accessory, 1740, has other sizes. Nothing shows that 1501 is
-- the 2022 cockpit of the spare parts list, so the earlier "fits" row is removed.
DELETE FROM frame_component_fitments x USING frames f, cockpits c
WHERE x.frame_id = f.id AND x.cockpit_id = c.id AND f.model = 'Reacto' AND f.model_year = 2026
  AND c.model = 'MERIDA TEAM SL 1P' AND x.basis <> 'brand_spec';

-- widths of the TEAM CW 1P cockpit 2027 (spare parts of the Reacto One page, read in full): 380, 400 and 420 mm, 90 to 140 mm long.
INSERT INTO cockpit_widths (cockpit_id, width_mm, width_basis, source_url)
SELECT c.id, w.width_mm, NULL, 'https://www.merida-bikes.com/en-gb/bike/5927/reacto-one'
FROM cockpits c JOIN brands b ON b.id = c.brand_id AND b.name = 'Merida'
CROSS JOIN (VALUES (380), (400), (420)) AS w(width_mm)
WHERE c.model = 'MERIDA TEAM CW AERO'
ON CONFLICT (cockpit_id, width_mm, width_basis) DO NOTHING;

COMMIT;
