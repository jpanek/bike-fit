-- File: seed/seed_parts_review_notes_2026.sql
-- Purpose: things the automatic check (scripts/check_parts.py) found and that are settled here, each with its reason.
--  * Merida Reacto: every Reacto build page read (10K, One, Team, Pro, 9000, 8000, 7000, 6000, 5000) lists "seat post MERIDA REACTO V S-FLEX Aero Shape 0mm setback", so it is set in every Reacto build.
--  * Builds whose seatpost was not read get a note saying so (Scott Addict RC and Foil RC, Cannondale SuperSix EVO LAB71, Giant TCR XL): the page text read for them did not give the seatpost.
--  * Roval Rapide cockpit: Specialized lists only the lengths 75, 90, 100, 110, 115, 120, 125, 135 (no 80 / 85): the page's size picker, not a gap in our data.
--  * Canyon SP095 and SP0095 are two codes Canyon uses on different pages (SP095: Ultimate CFR 2026 bike page; SP0095: Aeroad); no source shows they are the same part, so they stay separate.
-- Rerunnable. Load after the builds exist.
BEGIN;
UPDATE factory_configurations fc SET seatpost_id = sp.id
FROM frame_sizes fs, frames f, brands b, seatposts sp
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Reacto' AND b.id = f.brand_id AND b.name = 'Merida'
  AND sp.brand_id = b.id AND sp.model = 'MERIDA REACTO V S-FLEX aero seatpost, 0 mm setback' AND fc.seatpost_id IS NULL;

UPDATE factory_configurations fc SET notes = COALESCE(fc.notes || ' ', '') || 'Seatpost not read for this build (the page text read did not give it).'
WHERE fc.seatpost_id IS NULL AND (fc.stem_id IS NOT NULL OR fc.cockpit_id IS NOT NULL)
  AND COALESCE(fc.notes, '') NOT LIKE '%Seatpost not read%';

UPDATE cockpits c SET manufacturer_specs = c.manufacturer_specs || '{"explained": "Specialized lists only these lengths on the product page."}'::jsonb
FROM brands b WHERE b.id = c.brand_id AND b.name = 'Specialized' AND c.model = 'Roval Rapide Cockpit';

UPDATE seatposts s SET manufacturer_specs = s.manufacturer_specs || '{"explained": "Canyon uses SP095 on the Ultimate CFR 2026 bike page and SP0095 for the Aeroad; no source shows the two are one part, so they are kept apart."}'::jsonb
FROM brands b WHERE b.id = s.brand_id AND b.name = 'Canyon' AND s.model IN ('SP095', 'SP0095');
-- Scultura Team (Vision Metron) is sold from size XXS (Merida's Team page): the 3XS Vision build carries no width.
UPDATE factory_configurations fc SET cockpit_width_mm = NULL
FROM frame_sizes fs, frames f, cockpits c
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Scultura' AND fs.size = '3XS' AND c.id = fc.cockpit_id AND c.model = 'Vision Metron 5D ACR EVO';
COMMIT;
