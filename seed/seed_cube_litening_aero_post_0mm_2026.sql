-- File: seed/seed_cube_litening_aero_post_0mm_2026.sql
-- Purpose: CUBE Seatpost Litening Aero 0mm Setback (https://www.cube.eu/sk-sk/cube-seatpost-litening-aero-0mm-setback/12996, page text read in full):
--   "Compatible with CUBE Litening Aero starting from MY27", 0 mm setback, carbon, aero profile, Ritchey 1-bolt, sizes 380 mm / 430 mm, 115 g / 135 g.
--   Loaded as a separate part (sold separately). Generation rule: Cube's info portal for the Litening Aero C:68X Race build (1133300) carries the 2027 operating instructions and the post page says
--   "from MY27", so the brand shows it is the generation of our frame (labelled 2026 in the database, a 2027-model bike per Cube): fits, basis brand_page, generation in the note.
--   Whether it is the same part as the stock post (380/430 aero post) is not shown, so the two stay separate parts.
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

INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, sp.id, 'compatible', 'Cube accessory page: compatible with CUBE Litening Aero starting from MY27 (Cube lists the Litening Aero C:68X build 1133300 with 2027 documents).', sp.source_url, NOW(), FALSE, '{}'::jsonb, 'brand_page'
FROM frames f JOIN brands b ON b.id = f.brand_id AND b.name = 'Cube' JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = 'CUBE Litening Aero seatpost 0 mm setback (accessory 12996)'
WHERE f.model = 'Litening Aero C:68X'
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL DO NOTHING;
COMMIT;
