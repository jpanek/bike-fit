-- File: seed_part_fields.sql
-- Purpose: Run after every bike file. Turns what the bike files keep in manufacturer_specs into real columns and rows:
--   * sold_separately (parts.sold_separately; empty = not known) from the old JSON keys sold_separately / sold_separately_only
--   * part_code (the brand's own code: CP0048, SP0095, HB18 ...) for Canyon and Cervélo
--   * cockpit_widths, one row per orderable width, from the width lists in the JSON, and the width a size ships with
--   * fitments.basis: how we know (a shop, a person, a spare parts list, a build spec); the default is the brand's own page
-- Only fills what is empty and never overwrites a value; the JSON keys it uses are removed once copied.
--
-- Safe to rerun.

BEGIN;

-- sold separately
UPDATE stems       SET sold_separately = TRUE WHERE sold_separately IS NULL AND (manufacturer_specs->>'sold_separately' = 'true' OR manufacturer_specs->>'sold_separately_only' = 'true');
UPDATE cockpits    SET sold_separately = TRUE WHERE sold_separately IS NULL AND (manufacturer_specs->>'sold_separately' = 'true' OR manufacturer_specs->>'sold_separately_only' = 'true');
UPDATE handlebars  SET sold_separately = TRUE WHERE sold_separately IS NULL AND (manufacturer_specs->>'sold_separately' = 'true' OR manufacturer_specs->>'sold_separately_only' = 'true');
UPDATE seatposts   SET sold_separately = TRUE WHERE sold_separately IS NULL AND (manufacturer_specs->>'sold_separately' = 'true' OR manufacturer_specs->>'sold_separately_only' = 'true');
UPDATE stems       SET manufacturer_specs = manufacturer_specs - 'sold_separately' - 'sold_separately_only' WHERE manufacturer_specs ?| ARRAY['sold_separately', 'sold_separately_only'];
UPDATE cockpits    SET manufacturer_specs = manufacturer_specs - 'sold_separately' - 'sold_separately_only' WHERE manufacturer_specs ?| ARRAY['sold_separately', 'sold_separately_only'];
UPDATE handlebars  SET manufacturer_specs = manufacturer_specs - 'sold_separately' - 'sold_separately_only' WHERE manufacturer_specs ?| ARRAY['sold_separately', 'sold_separately_only'];
UPDATE seatposts   SET manufacturer_specs = manufacturer_specs - 'sold_separately' - 'sold_separately_only' WHERE manufacturer_specs ?| ARRAY['sold_separately', 'sold_separately_only'];

-- the brand's own code, read from the part's name (Canyon: ST0035, CP0048, SP095; Cervélo: HB18, ST36, SP19)
UPDATE stems      t SET part_code = (regexp_match(t.model, '\m([A-Z]{2}[0-9]{2,4})\M'))[1] FROM brands b WHERE b.id = t.brand_id AND b.name IN ('Canyon', 'Cervélo') AND t.part_code IS NULL AND t.model ~ '\m[A-Z]{2}[0-9]{2,4}\M';
UPDATE cockpits   t SET part_code = (regexp_match(t.model, '\m([A-Z]{2}[0-9]{2,4})\M'))[1] FROM brands b WHERE b.id = t.brand_id AND b.name IN ('Canyon', 'Cervélo') AND t.part_code IS NULL AND t.model ~ '\m[A-Z]{2}[0-9]{2,4}\M';
UPDATE handlebars t SET part_code = (regexp_match(t.model, '\m([A-Z]{2}[0-9]{2,4})\M'))[1] FROM brands b WHERE b.id = t.brand_id AND b.name IN ('Canyon', 'Cervélo') AND t.part_code IS NULL AND t.model ~ '\m[A-Z]{2}[0-9]{2,4}\M';
UPDATE seatposts  t SET part_code = (regexp_match(t.model, '\m([A-Z]{2}[0-9]{2,4})\M'))[1] FROM brands b WHERE b.id = t.brand_id AND b.name IN ('Canyon', 'Cervélo') AND t.part_code IS NULL AND t.model ~ '\m[A-Z]{2}[0-9]{2,4}\M';

-- widths of a cockpit: one row per width. Which measure the number is (drops, hoods) is stored only where the source says.
INSERT INTO cockpit_widths (cockpit_id, width_mm, width_basis, source_url)
SELECT c.id, w.v::double precision, CASE k.key WHEN 'drop_widths_mm' THEN 'drops' END, c.source_url
FROM cockpits c
CROSS JOIN (VALUES ('width_options_mm'), ('bar_widths_mm'), ('widths_mm'), ('drop_widths_mm')) AS k(key)
CROSS JOIN LATERAL jsonb_array_elements_text(CASE WHEN jsonb_typeof(c.manufacturer_specs->k.key) = 'array' THEN c.manufacturer_specs->k.key ELSE '[]'::jsonb END) AS w(v)
ON CONFLICT (cockpit_id, width_mm, width_basis) DO NOTHING;
INSERT INTO cockpit_widths (cockpit_id, width_mm, source_url)
SELECT c.id, (c.manufacturer_specs->>'bar_width_mm')::double precision, c.source_url
FROM cockpits c WHERE c.manufacturer_specs->>'bar_width_mm' ~ '^[0-9.]+$'
ON CONFLICT (cockpit_id, width_mm, width_basis) DO NOTHING;
UPDATE cockpits SET manufacturer_specs = manufacturer_specs - 'width_options_mm' - 'bar_widths_mm' - 'widths_mm' - 'drop_widths_mm' - 'bar_width_mm'
WHERE manufacturer_specs ?| ARRAY['width_options_mm', 'bar_widths_mm', 'widths_mm', 'drop_widths_mm', 'bar_width_mm'];

-- the width that ships with a size: from the build's own record, or the cockpit's only width
UPDATE factory_configurations fc SET cockpit_width_mm = (fc.manufacturer_specs->>'factory_cockpit_width_mm')::double precision
WHERE fc.cockpit_width_mm IS NULL AND fc.manufacturer_specs->>'factory_cockpit_width_mm' ~ '^[0-9.]+$';
UPDATE factory_configurations fc SET cockpit_width_mm = w.width_mm
FROM (SELECT cockpit_id, min(width_mm) AS width_mm FROM cockpit_widths GROUP BY cockpit_id HAVING count(*) = 1) w
WHERE fc.cockpit_id = w.cockpit_id AND fc.cockpit_width_mm IS NULL;

-- how we know each answer (only rows still on the default)
UPDATE frame_component_fitments SET basis = 'shop'             WHERE basis = 'brand_page' AND source_url ~* '(^|//)(www\.)?steedcycles\.com';
UPDATE frame_component_fitments SET basis = 'person'           WHERE basis = 'brand_page' AND notes ILIKE '%Juraj confirms%';
UPDATE frame_component_fitments SET basis = 'spare_parts_list' WHERE basis = 'brand_page' AND notes ILIKE '%spare part%';
UPDATE frame_component_fitments SET basis = 'brand_spec'       WHERE basis = 'brand_page' AND notes ILIKE 'Ships on%';

COMMIT;
