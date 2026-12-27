-- File: seed/seed_trek_domane_gen5_faq_2026.sql
-- Purpose: Trek's Domane SL and SLR Gen 5 FAQ (https://www.trekbikes.com/us/en_US/FAQ/domane-carbon-gen5/, page text read):
--   "Is the new 27.2 round seatpost available in multiple sizes? No, it's available in one length (330mm), with two offset options (5mm and 25mm). When used on this generation of Domane, those offsets translate to 0mm and 20mm."
--   "What is the maximum seatpost length I can run in each frame size? 400mm for every size."  "... an aero option like the Trek Aero RSL Road Integrated Barstem found on Madone."
-- Which offset the calculation uses: the setback on this frame, because that is what moves the saddle: 0 mm (nominal 5) and 20 mm (nominal 25). The Bontrager RSL post of the Domane SLR 7 (nominal 5 mm) is therefore 0 mm.
-- The SL 5 build page lists "Bontrager carbon seatpost ... 8 mm offset, 330 mm" (id kept as is): the FAQ gives only 5 and 25, so the 8 mm is Trek's number for that build's post and the stock build keeps it; the two numbers are not reconciled by Trek.
-- Rerunnable.
BEGIN;
UPDATE seatposts s SET offset_mm = 0, length_mm = 330, sold_separately = COALESCE(s.sold_separately, TRUE),
  manufacturer_specs = s.manufacturer_specs || '{"nominal_offset_mm": 5, "note": "Trek FAQ: one length (330 mm), offsets 5 and 25 mm nominal, which on the Domane Gen 5 are 0 and 20 mm setback. Stored as the setback on this frame."}'::jsonb
FROM brands b WHERE b.id = s.brand_id AND b.name = 'Trek' AND s.model = 'Bontrager RSL carbon 27.2 mm seatpost, 5 mm offset';

INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs, sold_separately)
SELECT b.id, 'Bontrager RSL carbon 27.2 mm seatpost, 25 mm offset', 20, 330, 27.2, 'https://www.trekbikes.com/us/en_US/FAQ/domane-carbon-gen5/', NOW(), FALSE,
  '{"nominal_offset_mm": 25, "note": "Trek FAQ: one length (330 mm), offsets 5 and 25 mm nominal, which on the Domane Gen 5 are 0 and 20 mm setback. Stored as the setback on this frame."}'::jsonb, NULL
FROM brands b WHERE b.name = 'Trek'
ON CONFLICT (brand_id, model, length_mm, offset_mm, diameter_mm) DO NOTHING;

UPDATE seatposts s SET diameter_mm = 27.2 FROM brands b WHERE b.id = s.brand_id AND b.name = 'Trek' AND s.model = 'Bontrager RSL carbon 27.2 mm seatpost, 5 mm offset' AND s.diameter_mm IS NULL;

INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, s.id, 'compatible', 'Trek Domane Gen 5 FAQ: the 27.2 round post comes in 330 mm with 5 or 25 mm offset (0 / 20 mm setback on this frame); maximum post length 400 mm in every size.',
       'https://www.trekbikes.com/us/en_US/FAQ/domane-carbon-gen5/', NOW(), FALSE, '{}'::jsonb, 'brand_page'
FROM frames f JOIN brands b ON b.id = f.brand_id AND b.name = 'Trek' JOIN seatposts s ON s.brand_id = b.id AND s.model LIKE 'Bontrager RSL carbon 27.2 mm seatpost%'
WHERE f.model = 'Domane Gen 5'
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = 'compatible', basis = 'brand_page', notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

UPDATE frames f SET manufacturer_specs = f.manufacturer_specs || '{"max_seatpost_length_mm": 400, "max_seatpost_length_source": "https://www.trekbikes.com/us/en_US/FAQ/domane-carbon-gen5/"}'::jsonb
FROM brands b WHERE b.id = f.brand_id AND b.name = 'Trek' AND f.model = 'Domane Gen 5';

UPDATE frame_component_fitments x SET notes = x.notes || ' Trek Domane Gen 5 FAQ also says the Aero RSL Road Integrated Barstem found on Madone can be used.'
FROM frames f, cockpits c WHERE f.id = x.frame_id AND c.id = x.cockpit_id AND f.model = 'Domane Gen 5' AND c.model = 'Trek Aero RSL Road integrated handlebar/stem' AND x.notes NOT LIKE '%FAQ%';
COMMIT;
