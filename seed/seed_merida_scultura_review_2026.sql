-- File: seed/seed_merida_scultura_review_2026.sql
-- Purpose: Merida Scultura spec tables (page text of #specifications read in full):
--   10K (https://www.merida-bikes.com/en/bike/6559/scultura-10k): handlebar MERIDA TEAM SL 1P 380 (3S-XXS-XS-S) 400 (M-L) 420 (XL); stem MERIDA TEAM ONE-PIECE 90/100/110/120; seat post MERIDA TEAM SL II 27.2 mm, 0 mm setback.
--   Team (https://www.merida-bikes.com/en/bike/6560/scultura-team): Vision Metron 5D ACR EVO, 380 (XXS-XS-S) 400 (M-L) 420 (XL); stem lengths as 10K; seat post MERIDA TEAM SL II 27.2, 0 mm.
--   6000 (https://www.merida-bikes.com/en/bike/6564/scultura-6000): handlebar MERIDA EXPERT SL II alu 380 (3S-XXS-XS-S) 400 (M-L) 420 (XL); stem FSA SMR-II -10 deg 90/100/110/120; seat post MERIDA EXPERT SL 27.2, 0 mm setback.
--   Stem lengths in the database already match all three. The pages give no seatpost length, so the posts are loaded without a length. Width basis is not stated.
-- Rerunnable. Load after seed_merida_scultura_2026.sql.
BEGIN;

UPDATE factory_configurations fc SET cockpit_width_mm = v.w
FROM frame_sizes fs, frames f, cockpits c, (VALUES ('3XS',380),('XXS',380),('XS',380),('S',380),('M',400),('L',400),('XL',420)) v(size, w)
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Scultura' AND fs.size = v.size
  AND c.id = fc.cockpit_id AND c.model IN ('MERIDA TEAM ONE-PIECE', 'Vision Metron 5D ACR EVO')
  AND NOT (c.model = 'Vision Metron 5D ACR EVO' AND fs.size = '3XS');

INSERT INTO handlebars (brand_id, model, width_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'MERIDA EXPERT SL II handlebar (Scultura 6000)', v.w, 'https://www.merida-bikes.com/en/bike/6564/scultura-6000', NOW(), FALSE, '{"material": "Aluminium"}'::jsonb
FROM brands b CROSS JOIN (VALUES (380.0),(400.0),(420.0)) v(w)
WHERE b.name = 'Merida'
  AND NOT EXISTS (SELECT 1 FROM handlebars h WHERE h.brand_id = b.id AND h.model = 'MERIDA EXPERT SL II handlebar (Scultura 6000)' AND h.width_mm = v.w);

UPDATE factory_configurations fc SET handlebar_id = h.id
FROM frame_sizes fs, frames f, brands b, stems st, handlebars h,
     (VALUES ('3XS',380.0),('XXS',380.0),('XS',380.0),('S',380.0),('M',400.0),('L',400.0),('XL',420.0)) v(size, w)
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Scultura' AND b.id = f.brand_id AND b.name = 'Merida'
  AND fs.size = v.size AND st.id = fc.stem_id AND st.model = 'FSA SMR-II'
  AND h.brand_id = b.id AND h.model = 'MERIDA EXPERT SL II handlebar (Scultura 6000)' AND h.width_mm = v.w;

INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, x.model, 0, NULL, 27.2, x.url, NOW(), FALSE, '{"note": "Page: 27.2 mm diameter, 0 mm setback, carbon; no length given."}'::jsonb
FROM brands b CROSS JOIN (VALUES
  ('MERIDA TEAM SL II seatpost 27.2 mm, 0 mm setback', 'https://www.merida-bikes.com/en/bike/6559/scultura-10k'),
  ('MERIDA EXPERT SL seatpost 27.2 mm, 0 mm setback', 'https://www.merida-bikes.com/en/bike/6564/scultura-6000')) x(model, url)
WHERE b.name = 'Merida'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = x.model);

UPDATE factory_configurations fc SET seatpost_id = sp.id
FROM frame_sizes fs, frames f, brands b, seatposts sp, cockpits c
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Scultura' AND b.id = f.brand_id AND b.name = 'Merida'
  AND c.id = fc.cockpit_id AND sp.brand_id = b.id AND sp.model = 'MERIDA TEAM SL II seatpost 27.2 mm, 0 mm setback';
UPDATE factory_configurations fc SET seatpost_id = sp.id
FROM frame_sizes fs, frames f, brands b, seatposts sp, stems st
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Scultura' AND b.id = f.brand_id AND b.name = 'Merida'
  AND st.id = fc.stem_id AND st.model = 'FSA SMR-II' AND sp.brand_id = b.id AND sp.model = 'MERIDA EXPERT SL seatpost 27.2 mm, 0 mm setback';

INSERT INTO frame_component_fitments (frame_id, handlebar_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, h.id, NULL, 'compatible', 'Ships on the Scultura 6000.', h.source_url, NOW(), FALSE, '{}'::jsonb, 'brand_spec'
FROM frames f JOIN brands b ON b.id = f.brand_id AND b.name = 'Merida' JOIN handlebars h ON h.brand_id = b.id AND h.model = 'MERIDA EXPERT SL II handlebar (Scultura 6000)'
WHERE f.model = 'Scultura'
ON CONFLICT (frame_id, handlebar_id) WHERE frame_id IS NOT NULL AND handlebar_id IS NOT NULL DO NOTHING;
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, sp.id, 'compatible', 'Ships on a Scultura build.', sp.source_url, NOW(), FALSE, '{}'::jsonb, 'brand_spec'
FROM frames f JOIN brands b ON b.id = f.brand_id AND b.name = 'Merida' JOIN seatposts sp ON sp.brand_id = b.id AND sp.model IN ('MERIDA TEAM SL II seatpost 27.2 mm, 0 mm setback', 'MERIDA EXPERT SL seatpost 27.2 mm, 0 mm setback')
WHERE f.model = 'Scultura'
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL DO NOTHING;
COMMIT;
