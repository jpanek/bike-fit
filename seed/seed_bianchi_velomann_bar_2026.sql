-- File: seed/seed_bianchi_velomann_bar_2026.sql
-- Purpose: The Oltre Comp page (page text read in full in a browser, https://bianchi.com/products/oltre-comp-3) lists a separate bar next to the stem:
--   "Velomann Aero Compact handlebar, alloy, diameter 31.8 mm, reach 74 mm, drop 116 mm. Size: 400 mm (47-53 cm); 420 mm (55-59 cm)".
--   Loads the two widths as handlebars, sets the bar in the Oltre Comp factory builds, and links the bar to the Oltre.
--   The Oltre Race page lists other widths and was not re-read in this pass; they are not loaded.
-- Rerunnable. Load after seed_bianchi_oltre_2026.sql.

BEGIN;

INSERT INTO handlebars (brand_id, model, width_mm, drop_mm, reach_mm, clamp_diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Velomann Aero Compact handlebar (Oltre Comp)', v.width_mm, 116, 74, 31.8, 'https://bianchi.com/products/oltre-comp-3', NOW(), FALSE,
       '{"material": "Alloy", "note": "Separate bar used with the Velomann Aero stem on the Oltre Comp: width 400 mm on sizes 47-53, 420 mm on 55-59."}'::jsonb
FROM brands b CROSS JOIN (VALUES (400.0), (420.0)) AS v(width_mm)
WHERE b.name = 'Bianchi'
  AND NOT EXISTS (SELECT 1 FROM handlebars h WHERE h.brand_id = b.id AND h.model = 'Velomann Aero Compact handlebar (Oltre Comp)' AND h.width_mm = v.width_mm);

UPDATE factory_configurations fc SET handlebar_id = h.id
FROM frame_sizes fs, frames f, brands b, handlebars h,
     (VALUES ('47', 400.0), ('50', 400.0), ('53', 400.0), ('55', 420.0), ('57', 420.0), ('59', 420.0)) AS v(size, width_mm)
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Oltre' AND f.model_year = 2026 AND b.id = f.brand_id AND b.name = 'Bianchi'
  AND fc.configuration_name = 'Stock - Velomann Aero stem (Oltre Comp)' AND fs.size = v.size
  AND h.brand_id = b.id AND h.model = 'Velomann Aero Compact handlebar (Oltre Comp)' AND h.width_mm = v.width_mm;

INSERT INTO frame_component_fitments (frame_id, handlebar_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, h.id, 'compatible', 'Ships on the Oltre Comp.', 'https://bianchi.com/products/oltre-comp-3', NOW(), FALSE, '{}'::jsonb, 'brand_spec'
FROM frames f JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Bianchi'
JOIN handlebars h ON h.model = 'Velomann Aero Compact handlebar (Oltre Comp)' JOIN brands hb ON hb.id = h.brand_id AND hb.name = 'Bianchi'
WHERE f.model = 'Oltre' AND f.model_year = 2026
ON CONFLICT (frame_id, handlebar_id) WHERE frame_id IS NOT NULL AND handlebar_id IS NOT NULL DO NOTHING;

COMMIT;
