-- File: seed/seed_cube_litening_aero_post_0mm_2026.sql
-- Purpose: CUBE Seatpost Litening Aero 0mm Setback (https://www.cube.eu/sk-sk/cube-seatpost-litening-aero-0mm-setback/12996, page text read in full):
--   "Compatible with CUBE Litening Aero starting from MY27", 0 mm setback, carbon, aero profile, Ritchey 1-bolt, sizes 380 mm / 430 mm, 115 g / 135 g.
--   Loaded as a separate part (sold separately). NOT linked to our Litening Aero C:68X 2026: the page says "from MY27", our frame is labelled 2026,
--   and the page does not say whether it is the post that ships on the builds, so the answer stays "not known".
--   The 25 mm setback post was not found on the shop (search by name returned only the 0 mm post).
-- Rerunnable.

BEGIN;

INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs, sold_separately)
SELECT b.id, 'CUBE Litening Aero seatpost 0 mm setback (accessory 12996)', 0, v.length_mm, NULL,
       'https://www.cube.eu/sk-sk/cube-seatpost-litening-aero-0mm-setback/12996', NOW(), FALSE,
       '{"shape": "aero", "item_no": "12996", "weight_g": 115, "note": "Page: compatible with CUBE Litening Aero starting from MY27; 0 mm setback; Ritchey 1-bolt; sizes 380 mm / 430 mm (115 g / 135 g)."}'::jsonb, TRUE
FROM brands b CROSS JOIN (VALUES (380.0), (430.0)) AS v(length_mm)
WHERE b.name = 'Cube'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'CUBE Litening Aero seatpost 0 mm setback (accessory 12996)' AND s.length_mm = v.length_mm);

COMMIT;
