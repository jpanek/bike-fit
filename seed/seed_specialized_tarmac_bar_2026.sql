-- File: seed/seed_specialized_tarmac_bar_2026.sql
-- Purpose: Tarmac SL9 Expert page (https://www.specialized.com/us/en/tarmac-sl9-expert-shimano-ultegra-di2/p/4293531, page text read in full):
--   "Stem Roval Rapide, alloy, 4 bolt, -6 degrees; Handlebars Specialized Expert Shallow Drop, alloy, 125mm drop x 75mm reach"
--   Geometry table, sizes 44/49/52/54/56/58/61: Handlebar Width 380/380/380/380/400/420/420; Stem Length 80/80/90/100/100/110/110 (stem lengths already match the database).
--   Loads the bar (3 widths), sets it in the Tarmac SL9 factory builds and links it to the frame. Width basis is not stated on the page.
-- Rerunnable. Load after the Tarmac SL9 seed.
BEGIN;

INSERT INTO handlebars (brand_id, model, width_mm, drop_mm, reach_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Specialized Expert Shallow Drop handlebar (Tarmac SL9 Expert)', v.w, 125, 75,
       'https://www.specialized.com/us/en/tarmac-sl9-expert-shimano-ultegra-di2/p/4293531', NOW(), FALSE,
       '{"material": "Alloy", "note": "Handlebar width by size from the geometry table of the Tarmac SL9 Expert page."}'::jsonb
FROM brands b CROSS JOIN (VALUES (380.0), (400.0), (420.0)) v(w)
WHERE b.name = 'Specialized'
  AND NOT EXISTS (SELECT 1 FROM handlebars h WHERE h.brand_id = b.id AND h.model = 'Specialized Expert Shallow Drop handlebar (Tarmac SL9 Expert)' AND h.width_mm = v.w);

UPDATE factory_configurations fc SET handlebar_id = h.id
FROM frame_sizes fs, frames f, brands b, handlebars h,
     (VALUES ('44',380.0),('49',380.0),('52',380.0),('54',380.0),('56',400.0),('58',420.0),('61',420.0)) v(size, w)
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Tarmac SL9' AND b.id = f.brand_id AND b.name = 'Specialized'
  AND fc.configuration_name = 'Stock - Roval Rapide stem' AND fs.size = v.size
  AND h.brand_id = b.id AND h.model = 'Specialized Expert Shallow Drop handlebar (Tarmac SL9 Expert)' AND h.width_mm = v.w;

INSERT INTO frame_component_fitments (frame_id, handlebar_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, h.id, 'compatible', 'Ships on the Tarmac SL9 Expert.', 'https://www.specialized.com/us/en/tarmac-sl9-expert-shimano-ultegra-di2/p/4293531', NOW(), FALSE, '{}'::jsonb, 'brand_spec'
FROM frames f JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Specialized'
JOIN handlebars h ON h.model = 'Specialized Expert Shallow Drop handlebar (Tarmac SL9 Expert)' JOIN brands hb ON hb.id = h.brand_id AND hb.name = 'Specialized'
WHERE f.model = 'Tarmac SL9'
ON CONFLICT (frame_id, handlebar_id) WHERE frame_id IS NOT NULL AND handlebar_id IS NOT NULL DO NOTHING;
COMMIT;
