-- File: seed/seed_scott_syncros_posts_2026.sql
-- Purpose: Syncros's own part pages (https://www.scott-sports.com/global/en/product/<slug>, page text read, "Compatible Bike Model" line):
--   syncros-sp-r100-sl-0mm-off-seatpost / -15mm-off-: D-Shape, 400 mm, offset 0 or 15 mm, "SCOTT Addict GR MY22, SCOTT Addict RC MY25, SCOTT Addict MY26, SCOTT Fastlane MY26"
--   syncros-sp-r101-cf-0mm-off-seatpost / -15mm-off-: D-Shape, 400 mm, offset 0 or 15 mm, same bike line, rear light cover
--   syncros-duncan-sl-aero-seatpost-0mm-offset / -15mm-offset and syncros-duncan-sl-aero-cft-seatpost-15mm-offset: Aero D-Shape, 380 mm, "SCOTT Foil MY23, Plasma TT" (the CFT comes in 15 mm only)
-- The build pages name only "Syncros SP-R100-SL", "SP-R101-CF", "Duncan SL Aero CFT" without the offset, so on the builds: length is set (400 / 400 / 380; the same for every variant),
--   the offset stays empty for SP-R100-SL and SP-R101-CF (two variants, no size says which) and is 15 mm for the CFT (the only offset Syncros sells).
-- The offset variants are added as parts, sold separately, and fit the frames by the generation rule (MY25/MY26 Addict RC; MY23 Foil = the Foil RC generation).
-- Rerunnable.
BEGIN;
-- naming: where a part comes in several offsets the offset is in the name (as for the Cannondale and Giant posts), so one part page edit never touches the other offsets
UPDATE seatposts s SET model = s.model || ', ' || s.offset_mm::int || ' mm offset'
FROM brands b WHERE b.id = s.brand_id AND b.name = 'Scott' AND s.offset_mm IS NOT NULL AND s.model IN ('Syncros SP-R100-SL seatpost', 'Syncros SP-R101-CF seatpost', 'Syncros Duncan SL Aero seatpost', 'Syncros Duncan SL D-Shape seatpost');
UPDATE seatposts s SET length_mm = 400, manufacturer_specs = s.manufacturer_specs || '{"note": "Build pages name the post without its offset; Syncros sells 0 and 15 mm, 400 mm long, for Addict RC MY25 / Addict MY26 (part pages). Offset per size not stated, left empty."}'::jsonb
FROM brands b WHERE b.id = s.brand_id AND b.name = 'Scott' AND s.model IN ('Syncros SP-R100-SL seatpost', 'Syncros SP-R101-CF seatpost') AND s.offset_mm IS NULL AND s.length_mm IS NULL;

UPDATE seatposts s SET length_mm = 380, offset_mm = 15, manufacturer_specs = s.manufacturer_specs || '{"note": "Syncros part page: Duncan SL Aero CFT 380 mm, 15 mm offset only; for Foil MY23, Plasma TT."}'::jsonb
FROM brands b WHERE b.id = s.brand_id AND b.name = 'Scott' AND s.model = 'Syncros Duncan SL Aero CFT seatpost' AND s.offset_mm IS NULL AND s.length_mm IS NULL;

INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, source_url, last_verified_at, verified, manufacturer_specs, sold_separately)
SELECT b.id, v.model, v.off, v.len, 'https://www.scott-sports.com/global/en/product/' || v.slug, NOW(), FALSE,
       jsonb_build_object('compatible_bikes_on_page', v.bikes, 'shape', v.shape), TRUE
FROM brands b, (VALUES
 ('Syncros SP-R100-SL seatpost, 0 mm offset', 0, 400, 'syncros-sp-r100-sl-0mm-off-seatpost', 'SCOTT Addict GR MY22, SCOTT Addict RC MY25, SCOTT Addict MY26, SCOTT Fastlane MY26', 'D-shape'),
 ('Syncros SP-R100-SL seatpost, 15 mm offset', 15, 400, 'syncros-sp-r100-sl-15mm-off-seatpost', 'SCOTT Addict GR MY22, SCOTT Addict RC MY25, SCOTT Addict MY26, SCOTT Fastlane MY26', 'D-shape'),
 ('Syncros SP-R101-CF seatpost, 0 mm offset', 0, 400, 'syncros-sp-r101-cf-0mm-off-seatpost', 'SCOTT Addict GR MY22, SCOTT Addict RC MY25, SCOTT Addict MY26, SCOTT Fastlane MY26', 'D-shape'),
 ('Syncros SP-R101-CF seatpost, 15 mm offset', 15, 400, 'syncros-sp-r101-cf-15mm-off-seatpost', 'SCOTT Addict GR MY22, SCOTT Addict RC MY25, SCOTT Addict MY26, SCOTT Fastlane MY26', 'D-shape'),
 ('Syncros Duncan SL Aero seatpost, 0 mm offset', 0, 380, 'syncros-duncan-sl-aero-seatpost-0mm-offset', 'SCOTT Foil MY23, Plasma TT', 'aero'),
 ('Syncros Duncan SL Aero seatpost, 15 mm offset', 15, 380, 'syncros-duncan-sl-aero-seatpost-15mm-offset', 'SCOTT Foil MY23, Plasma TT', 'aero')
) v(model, off, len, slug, bikes, shape)
WHERE b.name = 'Scott'
ON CONFLICT (brand_id, model, length_mm, offset_mm, diameter_mm) DO NOTHING;

INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, s.id, 'compatible',
       'Syncros part page: compatible bike model ' || (s.manufacturer_specs->>'compatible_bikes_on_page') || ' (the generation of the ' || f.model || ' 2026).',
       s.source_url, NOW(), FALSE, '{}'::jsonb, 'brand_page'
FROM seatposts s JOIN brands b ON b.id = s.brand_id AND b.name = 'Scott' JOIN frames f ON f.brand_id = b.id
WHERE s.source_url LIKE 'https://www.scott-sports.com/global/en/product/syncros-%'
  AND ((f.model = 'Addict RC' AND s.model LIKE 'Syncros SP-R10%-% mm offset')
    OR (f.model = 'Foil RC' AND s.model LIKE 'Syncros Duncan SL Aero seatpost, % mm offset'))
  AND s.manufacturer_specs ? 'compatible_bikes_on_page'
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = 'compatible', basis = 'brand_page', notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;
COMMIT;
