-- File: seed/seed_bianchi_oltre_race_bar_2026.sql
-- Purpose: Oltre Race page (https://bianchi.com/products/oltre-race-2, page text read in full):
--   "Handlebar Velomann Aero Compact, alloy 6061 diam. 31.8mm, reach 74mm, drop 116mm, Size: 400mm-47/53cm, 420mm-55/59cm, 440m-61cm".
--   The page lists sizes 47, 53 / 55, 59 / 61 only; sizes 44, 50 and 57 are not named, so no width is set on those builds (not guessed from a range).
--   Stem lengths (80/90/90/100/110/110/120/120) and seatpost lengths (250/300/300/350...) on the page already match the database.
-- Rerunnable. Load after seed_bianchi_oltre_race_2026.sql.
BEGIN;
INSERT INTO handlebars (brand_id, model, width_mm, drop_mm, reach_mm, clamp_diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Velomann Aero Compact handlebar (Oltre Race)', v.w, 116, 74, 31.8, 'https://bianchi.com/products/oltre-race-2', NOW(), FALSE,
       '{"material": "Alloy 6061", "note": "Page: 400 mm on 47/53, 420 mm on 55/59, 440 mm on 61."}'::jsonb
FROM brands b CROSS JOIN (VALUES (400.0),(420.0),(440.0)) v(w)
WHERE b.name = 'Bianchi'
  AND NOT EXISTS (SELECT 1 FROM handlebars h WHERE h.brand_id = b.id AND h.model = 'Velomann Aero Compact handlebar (Oltre Race)' AND h.width_mm = v.w);

UPDATE factory_configurations fc SET handlebar_id = h.id
FROM frame_sizes fs, frames f, brands b, handlebars h,
     (VALUES ('47',400.0),('53',400.0),('55',420.0),('59',420.0),('61',440.0)) v(size, w)
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Oltre Race' AND b.id = f.brand_id AND b.name = 'Bianchi'
  AND fs.size = v.size AND h.brand_id = b.id AND h.model = 'Velomann Aero Compact handlebar (Oltre Race)' AND h.width_mm = v.w;

INSERT INTO frame_component_fitments (frame_id, handlebar_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, h.id, 'compatible', 'Ships on the Oltre Race.', 'https://bianchi.com/products/oltre-race-2', NOW(), FALSE, '{}'::jsonb, 'brand_spec'
FROM frames f JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Bianchi'
JOIN handlebars h ON h.brand_id = fb.id AND h.model = 'Velomann Aero Compact handlebar (Oltre Race)'
WHERE f.model = 'Oltre Race'
ON CONFLICT (frame_id, handlebar_id) WHERE frame_id IS NOT NULL AND handlebar_id IS NOT NULL DO NOTHING;
COMMIT;
