-- File: seed/seed_builds_seatposts_2026.sql
-- Purpose: the seatposts that were missing on builds, each read from the brand's build page (page text), plus the reason where a build really has none to set:
--  * Cannondale SuperSix EVO LAB71 (https://www.cannondale.com/en-eu/bikes/road/race/supersix-evo/supersix-evo-lab71-smu): "Seatpost Cannondale C1 Aero 40 Carbon V2, Ti Hardware, 365mm, 0mm offset (44-54cm), 15mm offset (56-61cm)".
--  * Scott Addict RC Ultimate (https://www.scott-sports.com/global/en/product/scott-addict-rc-ultimate-bike?article=4233068096002): Seatpost "Syncros SP-R100-SL"; Addict RC 20 and 30 pages: "Syncros SP-R101-CF".
--  * Scott Foil RC Pro and Foil RC 20: Seatpost "Syncros Duncan SL Aero CFT" on both.
--  * Syncros Duncan SL D-Shape posts (20 mm and 5 mm offset, 400 mm, 7x7 / 7x9 mm carbon rails; product codes 275439 / 275438) are stated for "Addict RC, Addict Gravel, Addict eRIDE" without a model year: loaded as parts, fit to our Addict RC 2026 = not known (generation not shown).
--  * Giant TCR Advanced Pro: the page lists "Giant Variant, composite, -5/+15mm offset" without saying which size gets which offset, so no single post can be set per build.
--  * Trek Madone SL Gen 8: seat mast with a mast cap (the caps are loaded as their own part), no post.
-- Rerunnable.
BEGIN;
UPDATE factory_configurations fc SET seatpost_id = sp.id,
  notes = regexp_replace(COALESCE(fc.notes, ''), ' ?Seatpost not read[^.]*\.', '') || ' Seatpost per size from the LAB71 page.'
FROM frame_sizes fs, frames f, brands b, seatposts sp, (VALUES ('44',0),('48',0),('50',0),('52',0),('54',0),('56',15),('58',15),('61',15)) v(size, off)
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND b.id = f.brand_id AND b.name = 'Cannondale' AND f.model LIKE 'SuperSix%' AND fs.size = v.size
  AND fc.configuration_name LIKE '%SystemBar%' AND sp.brand_id = b.id AND sp.model LIKE 'C1 Aero 40 Carbon V2%' AND sp.offset_mm = v.off;

UPDATE factory_configurations fc SET seatpost_id = sp.id, notes = regexp_replace(COALESCE(fc.notes, ''), ' ?Seatpost not read[^.]*\.', '') || ' Seatpost per the Scott build page.'
FROM frame_sizes fs, frames f, seatposts sp
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Addict RC'
  AND ((fc.configuration_name LIKE '%IC-R100-SL%' AND sp.model = 'Syncros SP-R100-SL seatpost') OR (fc.configuration_name LIKE '%ST-R100-AL%' AND sp.model = 'Syncros SP-R101-CF seatpost'));

UPDATE factory_configurations fc SET seatpost_id = sp.id, notes = regexp_replace(COALESCE(fc.notes, ''), ' ?Seatpost not read[^.]*\.', '') || ' Seatpost per the Scott build page.'
FROM frame_sizes fs, frames f, seatposts sp
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Foil RC' AND sp.model = 'Syncros Duncan SL Aero CFT seatpost';

UPDATE factory_configurations fc SET notes = regexp_replace(COALESCE(fc.notes, ''), ' ?Seatpost not read[^.]*\.', '') || ' No single post: the page lists the Giant Variant with -5/+15 mm offset and does not say which size gets which.'
FROM frame_sizes fs, frames f WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model LIKE 'TCR%' AND fc.seatpost_id IS NULL AND COALESCE(fc.notes, '') NOT LIKE '%No single post%';

UPDATE factory_configurations fc SET notes = regexp_replace(COALESCE(fc.notes, ''), ' ?Seatpost not read[^.]*\.', '') || ' No seatpost: the Madone has a seat mast with a mast cap (separate part).'
FROM frame_sizes fs, frames f WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model LIKE 'Madone%' AND fc.seatpost_id IS NULL AND COALESCE(fc.notes, '') NOT LIKE '%seat mast%';

UPDATE factory_configurations fc SET notes = regexp_replace(COALESCE(fc.notes, ''), ' ?Seatpost not read[^.]*\.', '')
WHERE fc.notes LIKE '%Seatpost not read%';

INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, source_url, last_verified_at, verified, manufacturer_specs, sold_separately)
SELECT b.id, v.model, v.off, 400, v.url, NOW(), FALSE, v.specs::jsonb, TRUE
FROM brands b, (VALUES
 ('Syncros Duncan SL D-Shape seatpost, 20 mm offset', 20, 'https://www.scott-sports.com/ca/en/product/syncros-duncan-sl-d-shape-seatpost-20mm-offset', '{"part_code": "275439", "rails": "7x7 mm, 7x9 mm carbon rails (adapter included)", "compatible_bikes_on_page": "Addict RC, Addict Gravel, Addict eRIDE", "note": "No model year on the page: fit to our Addict RC 2026 not known."}'),
 ('Syncros Duncan SL D-Shape seatpost, 5 mm offset', 5, 'https://www.scott-sports.com/ca/en/product/syncros-duncan-sl-d-shape-seatpost-5mm-offset', '{"part_code": "275438", "rails": "7x7 mm, 7x9 mm carbon rails (adapter included)", "compatible_bikes_on_page": "Addict RC, Addict Gravel, Addict eRIDE", "note": "No model year on the page: fit to our Addict RC 2026 not known."}')
) v(model, off, url, specs)
WHERE b.name = 'Scott'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = v.model);
COMMIT;
