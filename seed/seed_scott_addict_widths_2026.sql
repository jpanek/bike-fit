-- File: seed/seed_scott_addict_widths_2026.sql
-- Purpose: The Addict RC Ultimate page (page text read in full in a browser, Geometry tab,
--   https://www.scott-sports.com/global/en/product/scott-addict-rc-ultimate-bike?article=4233068096002) lists per size XXS to XXL:
--   stem length 80/90/100/110/110/120/120 mm (matches what was loaded) and handlebar width 360/380/380/400/400/400/420 mm.
--   Sets the factory bar width on each build. What the width measures (hoods or drops) is not stated, so the basis stays empty.
--   The page also names "Syncros IC-R100-SL, Carbon combo" as the handlebar and "Syncros SP-R100-SL" as the seatpost.
-- Rerunnable. Load after seed_scott_addict_rc_2026.sql.

BEGIN;

UPDATE factory_configurations fc SET cockpit_width_mm = v.width_mm
FROM frame_sizes fs, frames f, (VALUES ('XXS (47)', 360), ('XS (49)', 380), ('S (52)', 380), ('M (54)', 400), ('L (56)', 400), ('XL (58)', 400), ('XXL (61)', 420)) AS v(size, width_mm)
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Addict RC' AND f.model_year = 2026 AND fs.size = v.size
  AND fc.cockpit_id IN (SELECT id FROM cockpits WHERE model = 'Syncros IC-R100-SL carbon combo');

INSERT INTO cockpit_widths (cockpit_id, width_mm, width_basis, source_url)
SELECT c.id, w.width_mm, NULL, 'https://www.scott-sports.com/global/en/product/scott-addict-rc-ultimate-bike?article=4233068096002'
FROM cockpits c CROSS JOIN (VALUES (360), (380), (400), (420)) AS w(width_mm)
WHERE c.model = 'Syncros IC-R100-SL carbon combo'
  AND EXISTS (SELECT 1 FROM factory_configurations fc WHERE fc.cockpit_id = c.id AND fc.cockpit_width_mm = w.width_mm)
ON CONFLICT (cockpit_id, width_mm, width_basis) DO NOTHING;

COMMIT;
