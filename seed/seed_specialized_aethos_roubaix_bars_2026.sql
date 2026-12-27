-- File: seed/seed_specialized_aethos_roubaix_bars_2026.sql
-- Purpose: separate bars on two Specialized builds (page text read; the stem lengths per size on both pages already match the database):
--   Aethos 2 Expert (https://www.specialized.com/us/en/aethos-2-expert-shimano-ultegra-di2/p/4294984): "Handlebars Roval Alpinist Carbon Handlebar, 125mm drop, 75mm reach";
--     Handlebar Width by size 49/52/54/56/58/61 = 380/400/400/420/420/440.
--   Roubaix SL8 Comp (https://www.specialized.com/us/en/roubaix-sl8-comp-shimano-105-di2/p/4296285): "Handlebars Specialized Hover Comp, Alloy, 125mm Drop, 75mm Reach w/Di2 Hole";
--     Handlebar Width by size 44/49/52/54/56/58/61/64 = 360/380/400/420/420/440/440/440.
-- Width basis is not stated on either page. Rerunnable.
BEGIN;

INSERT INTO handlebars (brand_id, model, width_mm, drop_mm, reach_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, x.model, x.w, 125, 75, x.url, NOW(), FALSE, x.spec::jsonb
FROM brands b CROSS JOIN (VALUES
  ('Roval Alpinist Carbon Handlebar (Aethos 2)', 380.0, 'https://www.specialized.com/us/en/aethos-2-expert-shimano-ultegra-di2/p/4294984', '{"material": "Carbon"}'),
  ('Roval Alpinist Carbon Handlebar (Aethos 2)', 400.0, 'https://www.specialized.com/us/en/aethos-2-expert-shimano-ultegra-di2/p/4294984', '{"material": "Carbon"}'),
  ('Roval Alpinist Carbon Handlebar (Aethos 2)', 420.0, 'https://www.specialized.com/us/en/aethos-2-expert-shimano-ultegra-di2/p/4294984', '{"material": "Carbon"}'),
  ('Roval Alpinist Carbon Handlebar (Aethos 2)', 440.0, 'https://www.specialized.com/us/en/aethos-2-expert-shimano-ultegra-di2/p/4294984', '{"material": "Carbon"}'),
  ('Specialized Hover Comp handlebar (Roubaix SL8)', 360.0, 'https://www.specialized.com/us/en/roubaix-sl8-comp-shimano-105-di2/p/4296285', '{"material": "Alloy", "note": "With Di2 hole"}'),
  ('Specialized Hover Comp handlebar (Roubaix SL8)', 380.0, 'https://www.specialized.com/us/en/roubaix-sl8-comp-shimano-105-di2/p/4296285', '{"material": "Alloy", "note": "With Di2 hole"}'),
  ('Specialized Hover Comp handlebar (Roubaix SL8)', 400.0, 'https://www.specialized.com/us/en/roubaix-sl8-comp-shimano-105-di2/p/4296285', '{"material": "Alloy", "note": "With Di2 hole"}'),
  ('Specialized Hover Comp handlebar (Roubaix SL8)', 420.0, 'https://www.specialized.com/us/en/roubaix-sl8-comp-shimano-105-di2/p/4296285', '{"material": "Alloy", "note": "With Di2 hole"}'),
  ('Specialized Hover Comp handlebar (Roubaix SL8)', 440.0, 'https://www.specialized.com/us/en/roubaix-sl8-comp-shimano-105-di2/p/4296285', '{"material": "Alloy", "note": "With Di2 hole"}')
) AS x(model, w, url, spec)
WHERE b.name = 'Specialized'
  AND NOT EXISTS (SELECT 1 FROM handlebars h WHERE h.brand_id = b.id AND h.model = x.model AND h.width_mm = x.w);

UPDATE factory_configurations fc SET handlebar_id = h.id
FROM frame_sizes fs, frames f, brands b, handlebars h,
     (VALUES ('Aethos 2','49',380.0,'Roval Alpinist Carbon Handlebar (Aethos 2)'),('Aethos 2','52',400.0,'Roval Alpinist Carbon Handlebar (Aethos 2)'),
             ('Aethos 2','54',400.0,'Roval Alpinist Carbon Handlebar (Aethos 2)'),('Aethos 2','56',420.0,'Roval Alpinist Carbon Handlebar (Aethos 2)'),
             ('Aethos 2','58',420.0,'Roval Alpinist Carbon Handlebar (Aethos 2)'),('Aethos 2','61',440.0,'Roval Alpinist Carbon Handlebar (Aethos 2)'),
             ('Roubaix SL8','44',360.0,'Specialized Hover Comp handlebar (Roubaix SL8)'),('Roubaix SL8','49',380.0,'Specialized Hover Comp handlebar (Roubaix SL8)'),
             ('Roubaix SL8','52',400.0,'Specialized Hover Comp handlebar (Roubaix SL8)'),('Roubaix SL8','54',420.0,'Specialized Hover Comp handlebar (Roubaix SL8)'),
             ('Roubaix SL8','56',420.0,'Specialized Hover Comp handlebar (Roubaix SL8)'),('Roubaix SL8','58',440.0,'Specialized Hover Comp handlebar (Roubaix SL8)'),
             ('Roubaix SL8','61',440.0,'Specialized Hover Comp handlebar (Roubaix SL8)'),('Roubaix SL8','64',440.0,'Specialized Hover Comp handlebar (Roubaix SL8)')) v(model, size, w, hm)
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = v.model AND b.id = f.brand_id AND b.name = 'Specialized'
  AND fs.size = v.size AND h.brand_id = b.id AND h.model = v.hm AND h.width_mm = v.w;

INSERT INTO frame_component_fitments (frame_id, handlebar_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, h.id, 'compatible', 'Ships on the build.', h.source_url, NOW(), FALSE, '{}'::jsonb, 'brand_spec'
FROM frames f JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Specialized'
JOIN handlebars h ON h.brand_id = fb.id
WHERE (f.model = 'Aethos 2' AND h.model = 'Roval Alpinist Carbon Handlebar (Aethos 2)') OR (f.model = 'Roubaix SL8' AND h.model = 'Specialized Hover Comp handlebar (Roubaix SL8)')
ON CONFLICT (frame_id, handlebar_id) WHERE frame_id IS NOT NULL AND handlebar_id IS NOT NULL DO NOTHING;
COMMIT;
