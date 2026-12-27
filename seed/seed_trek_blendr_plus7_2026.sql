-- File: seed/seed_trek_blendr_plus7_2026.sql
-- Purpose: Trek RCS Pro Blendr stem, +7 degree version. The product page (page text read in full in a browser,
--          https://www.trekbikes.com/gb/en_GB/equipment/cycling-components/bike-stems-and-accessories/bike-stems/trek-rcs-pro-blendr-stem/p/69283/)
--          lists "-7 deg. x 60 to 130 mm" and "7 deg. x 60 to 100 mm". Only the -7 version was loaded. Adds +7 at 60, 70, 80, 90, 100 mm,
--          copied from the -7 rows (same clamp and assumptions, set by Juraj; the angle is the only difference, from the page).
--          The page names no frame. The frame link comes from seed_fits_from_builds.sql, as for the -7 rows (same product page).
-- Rerunnable. Load after the Trek seeds.

BEGIN;

INSERT INTO stems (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT s.brand_id, s.model, s.length_mm, 7, s.height_mm, s.source_url, NOW(), FALSE,
       (s.manufacturer_specs - 'angle_note') || '{"angle_note": "+7 degree version; the page lists +7 at 60 to 100 mm"}'::jsonb
FROM stems s
WHERE s.model = 'RCS Pro Blendr' AND s.angle_deg = -7 AND s.length_mm <= 100
  AND NOT EXISTS (SELECT 1 FROM stems x WHERE x.brand_id = s.brand_id AND x.model = s.model AND x.length_mm = s.length_mm AND x.angle_deg = 7);

UPDATE stems SET manufacturer_specs = manufacturer_specs || '{"angle_note": "-7 degree version; a +7 degree version (60 to 100 mm) is loaded as separate rows"}'::jsonb
WHERE model = 'RCS Pro Blendr' AND angle_deg = -7;

COMMIT;
