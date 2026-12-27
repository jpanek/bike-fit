-- File: seed/seed_merida_reacto_widths_2026.sql
-- Purpose: the Reacto spec tables (page text of #specifications read for 10K, One, Team, Pro, 9000, 8000, 7000, 6000, 5000; URLs https://www.merida-bikes.com/en/bike/<id>/reacto-<name>):
--   Merida lists a one-piece cockpit on two lines, "handlebar X ... widths" and "handlebar stem Y ... lengths": TEAM CW 1P = TEAM CW AERO (10K, One), TEAM SL 1P INTEGRATED = TEAM ONE-PIECE INTEGRATED (Pro 5928, 7000, 6000),
--   TEAM SL 1P = TEAM ONE-PIECE (Scultura 10K), Vision Metron 5D ACR EVO on both lines (Team, 9000, 8000). The spare-parts list calls the part "H-BAR STEM MERIDA TEAM CW 1P cockpit <width> / <length>",
--   which shows the two lines are one part. The rows keep the stem-line name; the handlebar-line name is recorded in the notes. The stem-line TEAM ONE-PIECE is NOT the accessory "TEAM SL 1P COCKPIT Road" (1501):
--   that has other widths (400/420/440) and lengths (90-130), so it stays a separate part ("not known" for the Reacto).
--   Every build: bar width 380 (sizes 3S-XXS-XS-S), 400 (M, L), 420 (XL), stem 90/90/90/100/110/110/120. Reacto 5000 has a separate alloy bar "MERIDA EXPERT CW" (same widths) with the 2-piece stem EXPERT SL 2PII.
--   Width basis is not stated. Rerunnable.
BEGIN;
UPDATE factory_configurations fc SET cockpit_width_mm = v.w
FROM frame_sizes fs, frames f, (VALUES ('3XS',380),('XXS',380),('XS',380),('S',380),('M',400),('L',400),('XL',420)) v(size, w)
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Reacto' AND fs.size = v.size AND fc.cockpit_id IS NOT NULL AND fc.cockpit_width_mm IS NULL;

INSERT INTO cockpit_widths (cockpit_id, width_mm, width_basis, source_url)
SELECT c.id, v.w, NULL, c.source_url
FROM cockpits c JOIN brands b ON b.id = c.brand_id AND b.name = 'Merida'
JOIN (VALUES (90.0,380),(100.0,380),(110.0,400),(120.0,420)) v(l, w) ON v.l = c.length_mm
WHERE c.model IN ('MERIDA TEAM ONE-PIECE INTEGRATED', 'MERIDA TEAM ONE-PIECE', 'Vision Metron 5D ACR EVO')
ON CONFLICT (cockpit_id, width_mm, width_basis) DO NOTHING;

UPDATE cockpits c SET manufacturer_specs = c.manufacturer_specs || '{"alias_on_bike_pages": "TEAM SL 1P INTEGRATED"}'::jsonb
FROM brands b WHERE b.id = c.brand_id AND b.name = 'Merida' AND c.model = 'MERIDA TEAM ONE-PIECE INTEGRATED';
UPDATE cockpits c SET manufacturer_specs = c.manufacturer_specs || '{"alias_on_bike_pages": "TEAM SL 1P"}'::jsonb
FROM brands b WHERE b.id = c.brand_id AND b.name = 'Merida' AND c.model = 'MERIDA TEAM ONE-PIECE';
UPDATE cockpits c SET manufacturer_specs = c.manufacturer_specs || '{"alias_on_bike_pages": "TEAM CW 1P"}'::jsonb
FROM brands b WHERE b.id = c.brand_id AND b.name = 'Merida' AND c.model = 'MERIDA TEAM CW AERO';

INSERT INTO handlebars (brand_id, model, width_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'MERIDA EXPERT CW handlebar (Reacto 5000)', v.w, 'https://www.merida-bikes.com/en/bike/5934/reacto-5000', NOW(), FALSE, '{"material": "Aluminium"}'::jsonb
FROM brands b CROSS JOIN (VALUES (380.0),(400.0),(420.0)) v(w)
WHERE b.name = 'Merida' AND NOT EXISTS (SELECT 1 FROM handlebars h WHERE h.brand_id = b.id AND h.model = 'MERIDA EXPERT CW handlebar (Reacto 5000)' AND h.width_mm = v.w);

UPDATE factory_configurations fc SET handlebar_id = h.id
FROM frame_sizes fs, frames f, brands b, stems st, handlebars h,
     (VALUES ('3XS',380.0),('XXS',380.0),('XS',380.0),('S',380.0),('M',400.0),('L',400.0),('XL',420.0)) v(size, w)
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Reacto' AND b.id = f.brand_id AND b.name = 'Merida'
  AND fs.size = v.size AND st.id = fc.stem_id AND st.model = 'MERIDA EXPERT SL 2PII'
  AND h.brand_id = b.id AND h.model = 'MERIDA EXPERT CW handlebar (Reacto 5000)' AND h.width_mm = v.w;

INSERT INTO frame_component_fitments (frame_id, handlebar_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, h.id, 'compatible', 'Ships on the Reacto 5000.', h.source_url, NOW(), FALSE, '{}'::jsonb, 'brand_spec'
FROM frames f JOIN brands b ON b.id = f.brand_id AND b.name = 'Merida' JOIN handlebars h ON h.brand_id = b.id AND h.model = 'MERIDA EXPERT CW handlebar (Reacto 5000)'
WHERE f.model = 'Reacto'
ON CONFLICT (frame_id, handlebar_id) WHERE frame_id IS NOT NULL AND handlebar_id IS NOT NULL DO NOTHING;
COMMIT;
