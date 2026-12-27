-- File: seed/seed_syncros_ic_r100_sl_2026.sql
-- Purpose: Syncros IC-R100-SL cockpit product page (https://www.syncros.com/global/en/product/syncros-ic-r100-sl-380mm-cockpit?article=4234350135212, page text read in full):
--   "Size 80/90/100/110/120 mm; ... Compact Bend 75mm/125mm Reach/Drop, 6 deg Flare; ANGLE -11; COMPATIBLE BIKE MODEL SCOTT Addict RC MY25, SCOTT Addict MY26, SCOTT Fastlane MY26";
--   the store lists separate products for 360, 380, 400 and 420 mm widths (each with all five lengths). Width basis is not stated.
--   -> every length is sold in all four widths; the part is on the Syncros store (dealer purchase), so sold separately; the page names the Addict RC (MY25, MY26) as compatible.
-- Rerunnable.
BEGIN;
INSERT INTO cockpit_widths (cockpit_id, width_mm, width_basis, source_url)
SELECT c.id, w.w, NULL, 'https://www.syncros.com/global/en/product/syncros-ic-r100-sl-380mm-cockpit?article=4234350135212'
FROM cockpits c JOIN brands b ON b.id = c.brand_id AND b.name = 'Scott' CROSS JOIN (VALUES (360),(380),(400),(420)) w(w)
WHERE c.model = 'Syncros IC-R100-SL carbon combo'
ON CONFLICT (cockpit_id, width_mm, width_basis) DO NOTHING;

UPDATE cockpits c SET sold_separately = TRUE
FROM brands b WHERE b.id = c.brand_id AND b.name = 'Scott' AND c.model = 'Syncros IC-R100-SL carbon combo';

INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, c.id, 'compatible', 'Syncros page: compatible bike model SCOTT Addict RC MY25, Addict MY26.', 'https://www.syncros.com/global/en/product/syncros-ic-r100-sl-380mm-cockpit?article=4234350135212', NOW(), FALSE, '{}'::jsonb, 'brand_page'
FROM frames f JOIN brands b ON b.id = f.brand_id AND b.name = 'Scott' JOIN cockpits c ON c.brand_id = b.id AND c.model = 'Syncros IC-R100-SL carbon combo'
WHERE f.model = 'Addict RC' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL DO UPDATE SET basis = 'brand_page', source_url = EXCLUDED.source_url, notes = EXCLUDED.notes;
COMMIT;
