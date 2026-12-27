-- File: seed/seed_stock_reference_2026.sql
-- Purpose: which build is shown as the stock bike where a size has two or more builds (factory_configurations.is_reference; at most one per size).
-- Rule: the build the frame's own source page describes; where that page covers several builds (a lineup page), one build for the whole frame, the same for all sizes.
--   Bianchi Oltre: oltre-rc-new page -> Reparto Corse integrated handlebar build (https://bianchi.com/products/oltre-rc-new-2)
--   Cannondale SuperSix EVO Gen 5: the frame's source is the LAB71 page -> SystemBar Road build
--   Cube Attain C:62: the source is the Attain lineup page (several builds): the Race build (1131300), the one already shown first
--   Cube Litening Aero C:68X: the source is the Litening lineup page; build page 1133300 names the Race and Pro cockpit -> that build
--   Merida Reacto: source is the Reacto One page -> TEAM CW AERO build; Merida Scultura: source is the Scultura 10K page -> TEAM ONE-PIECE build
--   Scott Addict RC and Foil RC: the source is a lineup page; the top build is used for the whole frame (Addict RC Ultimate: IC-R100-SL combo; Foil RC Pro: Creston iC SL Aero combo)
-- Rerunnable. Loaded last (after the builds exist).
BEGIN;
UPDATE factory_configurations fc SET is_reference = FALSE
FROM frame_sizes fs, frames f
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND fc.is_reference
  AND (f.brand_id, f.model) IN (SELECT b.id, v.model FROM brands b JOIN (VALUES ('Bianchi','Oltre'),('Cannondale','SuperSix EVO Gen 5'),('Cube','Attain C:62'),('Cube','Litening Aero C:68X'),('Merida','Reacto'),('Merida','Scultura'),('Scott','Addict RC'),('Scott','Foil RC')) v(brand, model) ON v.brand = b.name);

UPDATE factory_configurations fc SET is_reference = TRUE
FROM frame_sizes fs, frames f, brands b, (VALUES
  ('Bianchi','Oltre','Stock - Bianchi Reparto Corse integrated handlebar (Oltre)'),
  ('Cannondale','SuperSix EVO Gen 5','Stock - Cannondale SystemBar Road (SuperSix EVO LAB71)'),
  ('Cube','Attain C:62','Stock - Race stem'),
  ('Cube','Litening Aero C:68X','Stock - Race and Pro cockpit'),
  ('Merida','Reacto','Stock - MERIDA TEAM CW AERO'),
  ('Merida','Scultura','Stock - MERIDA TEAM ONE-PIECE'),
  ('Scott','Addict RC','Stock - Syncros IC-R100-SL carbon combo'),
  ('Scott','Foil RC','Stock - Syncros Creston iC SL Aero carbon combo')
) v(brand, model, cfg)
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND b.id = f.brand_id AND b.name = v.brand AND f.model = v.model AND fc.configuration_name = v.cfg;
COMMIT;
