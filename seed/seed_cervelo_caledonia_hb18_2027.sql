-- File: seed/seed_cervelo_caledonia_hb18_2027.sql
-- Purpose: Cervélo's own Caledonia page (https://www.cervelo.com/en-eu/collections/caledonia, page text read) says the frame "supports both fully-integrated setups (with ST31/32 and HB18)
--   and our standard semi-external routing" -> HB18 fits the Caledonia (brand_page). The same page's spec data shows the stock stem "ST36 Alloy" with the lengths already loaded (48-80, 51-90, 54-100 ...) and the collection page names the generation SN162.
--   ST31 / ST32: the page names them but gives no lengths; shop.cervelo.com did not open, LVR Cycles search returned no ST31/ST32 product: not loaded.
--   LVR Cycles compatibility page (https://www.lvr-cycles.com/en/content/57-cervelo-caledonia-spare-parts-exploded-view-compatibility): SP19 post sold with a 0 mm head and a 15 mm head
--   ("SP19-ZERO-WH-B ... 0 mm", "SP19-15MM-B ... 15 mm") for the SN162 frame (the two heads already loaded), "Max stem spacer height 62 mm (including bearing top cap)".
-- Rerunnable.
BEGIN;
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, c.id, 'compatible', 'Cervélo Caledonia page: supports fully-integrated setups with ST31/32 and HB18 (frame SN162).', 'https://www.cervelo.com/en-eu/collections/caledonia', NOW(), FALSE, '{}'::jsonb, 'brand_page'
FROM frames f JOIN brands b ON b.id = f.brand_id AND b.name = 'Cervélo'
JOIN cockpits c ON c.brand_id = b.id AND c.model = 'Cervélo HB18 carbon one-piece bar/stem'
WHERE f.model = 'Caledonia'
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL DO UPDATE SET status = 'compatible', basis = 'brand_page', notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

UPDATE frames f SET manufacturer_specs = f.manufacturer_specs || '{"max_stem_spacer_mm_including_top_cap": 62, "max_stem_spacer_source": "https://www.lvr-cycles.com/en/content/57-cervelo-caledonia-spare-parts-exploded-view-compatibility"}'::jsonb
FROM brands b WHERE b.id = f.brand_id AND b.name = 'Cervélo' AND f.model = 'Caledonia';
COMMIT;
