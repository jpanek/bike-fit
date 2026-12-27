-- File: seed_fits_from_builds.sql
-- Purpose: Run after the bike files, before seed_part_fields.sql. The matching takes a part to fit a size only when it ships with that
--          size (factory_configurations) or the compatibility table says it fits. So that a part which ships with one size of a frame
--          is also offered on the other sizes of that frame, this adds the whole-frame "fits" rows:
--            1. a cockpit or stem that ships with some size of the frame fits the frame (basis brand_spec; source: that build's page)
--            2. the other lengths of that same part (same brand, same model name) that the brand lists on the part's page fit the
--               frame too (basis brand_page; source: the part's own page). Same stem, same steerer, another length.
--          Rows that already exist are left alone. Nothing here is a guess about a different part.
--
-- Safe to rerun: rows are added only if missing.

BEGIN;

-- 1. what ships with some size of the frame
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT DISTINCT ON (fs.frame_id, fc.cockpit_id) fs.frame_id, fc.cockpit_id, 'compatible',
       'Ships on size ' || fs.size || ' of this frame (' || fc.configuration_name || ').', fc.source_url, NOW(), FALSE, '{}'::jsonb, 'brand_spec'
FROM factory_configurations fc JOIN frame_sizes fs ON fs.id = fc.frame_size_id
WHERE fc.cockpit_id IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM frame_component_fitments x WHERE x.frame_id = fs.frame_id AND x.cockpit_id = fc.cockpit_id)
ORDER BY fs.frame_id, fc.cockpit_id, fs.id;
INSERT INTO frame_component_fitments (frame_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT DISTINCT ON (fs.frame_id, fc.stem_id) fs.frame_id, fc.stem_id, 'compatible',
       'Ships on size ' || fs.size || ' of this frame (' || fc.configuration_name || ').', fc.source_url, NOW(), FALSE, '{}'::jsonb, 'brand_spec'
FROM factory_configurations fc JOIN frame_sizes fs ON fs.id = fc.frame_size_id
WHERE fc.stem_id IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM frame_component_fitments x WHERE x.frame_id = fs.frame_id AND x.stem_id = fc.stem_id)
ORDER BY fs.frame_id, fc.stem_id, fs.id;

-- 2. the other lengths of the same part
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT DISTINCT ON (s.frame_id, c2.id) s.frame_id, c2.id, 'compatible',
       'Another length of ' || c2.model || ', which ships on this frame; the brand lists the lengths on the part''s page.', c2.source_url, NOW(), FALSE, '{}'::jsonb, 'brand_page'
FROM (SELECT DISTINCT fs.frame_id, c.brand_id, c.model FROM factory_configurations fc JOIN frame_sizes fs ON fs.id = fc.frame_size_id JOIN cockpits c ON c.id = fc.cockpit_id) s
JOIN cockpits c2 ON c2.brand_id = s.brand_id AND c2.model = s.model AND c2.length_mm IS NOT NULL
WHERE NOT EXISTS (SELECT 1 FROM frame_component_fitments x WHERE x.frame_id = s.frame_id AND x.cockpit_id = c2.id)
ORDER BY s.frame_id, c2.id;
INSERT INTO frame_component_fitments (frame_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT DISTINCT ON (s.frame_id, s2.id) s.frame_id, s2.id, 'compatible',
       'Another length of ' || s2.model || ', which ships on this frame; the brand lists the lengths on the part''s page.', s2.source_url, NOW(), FALSE, '{}'::jsonb, 'brand_page'
FROM (SELECT DISTINCT fs.frame_id, t.brand_id, t.model FROM factory_configurations fc JOIN frame_sizes fs ON fs.id = fc.frame_size_id JOIN stems t ON t.id = fc.stem_id) s
JOIN stems s2 ON s2.brand_id = s.brand_id AND s2.model = s.model AND s2.length_mm IS NOT NULL
WHERE NOT EXISTS (SELECT 1 FROM frame_component_fitments x WHERE x.frame_id = s.frame_id AND x.stem_id = s2.id)
ORDER BY s.frame_id, s2.id;

COMMIT;
