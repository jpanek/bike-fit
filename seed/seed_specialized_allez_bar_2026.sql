-- File: seed/seed_specialized_allez_bar_2026.sql
-- Purpose: Allez Comp page (https://www.specialized.com/us/en/allez-comp-shimano-105/p/4221810, page text read in full):
--   "Handlebars Specialized Shallow Drop, 6061, 70x125mm, 31.8mm clamp"; geometry table sizes 44-61: Handlebar Width 360/380/400/420/420/440/440,
--   Stem Length 70/80/90/100/100/110/110 (stems already match). Loads the bar, sets it in the Allez builds, links it to the frame. Width basis not stated.
-- Rerunnable.
BEGIN;
INSERT INTO handlebars (brand_id, model, width_mm, drop_mm, reach_mm, clamp_diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Specialized Shallow Drop handlebar (Allez)', v.w, 125, 70, 31.8, 'https://www.specialized.com/us/en/allez-comp-shimano-105/p/4221810', NOW(), FALSE,
       '{"material": "6061 alloy", "note": "Width by size from the geometry table of the Allez Comp page."}'::jsonb
FROM brands b CROSS JOIN (VALUES (360.0),(380.0),(400.0),(420.0),(440.0)) v(w)
WHERE b.name = 'Specialized'
  AND NOT EXISTS (SELECT 1 FROM handlebars h WHERE h.brand_id = b.id AND h.model = 'Specialized Shallow Drop handlebar (Allez)' AND h.width_mm = v.w);

UPDATE factory_configurations fc SET handlebar_id = h.id
FROM frame_sizes fs, frames f, brands b, handlebars h,
     (VALUES ('44',360.0),('49',380.0),('52',400.0),('54',420.0),('56',420.0),('58',440.0),('61',440.0)) v(size, w)
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Allez' AND b.id = f.brand_id AND b.name = 'Specialized'
  AND fs.size = v.size
  AND h.brand_id = b.id AND h.model = 'Specialized Shallow Drop handlebar (Allez)' AND h.width_mm = v.w;

INSERT INTO frame_component_fitments (frame_id, handlebar_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, h.id, 'compatible', 'Ships on the Allez Comp.', 'https://www.specialized.com/us/en/allez-comp-shimano-105/p/4221810', NOW(), FALSE, '{}'::jsonb, 'brand_spec'
FROM frames f JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Specialized'
JOIN handlebars h ON h.model = 'Specialized Shallow Drop handlebar (Allez)' JOIN brands hb ON hb.id = h.brand_id AND hb.name = 'Specialized'
WHERE f.model = 'Allez'
ON CONFLICT (frame_id, handlebar_id) WHERE frame_id IS NOT NULL AND handlebar_id IS NOT NULL DO NOTHING;
COMMIT;
