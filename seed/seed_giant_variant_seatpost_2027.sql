-- File: seed/seed_giant_variant_seatpost_2027.sql
-- Purpose: Giant Variant Seatpost for 2024+ TCR (https://www.giant-bicycles.com/ie/variant-seatpost-for-2024plus-tcr-2024, page text read in full):
--   "Compatible with model year 2024 and on TCR frames", "Not compatible with pre-model year 2024 TCR and Langma frames",
--   195 g, "Length (from bottom to rail center): 375mm", "Offset: -5/+15", "Minimum Seatpost Insertion Length: 80mm", aero shaping, carbon.
--   The offset is -5 or +15 mm (the head is turned round); stored as two rows. Sold as a spare part (item 150000154).
-- Linked to the TCR Advanced Pro 2027 on the strength of that sentence (model year 2027 is "2024 and on").
-- Rerunnable. Load after the Giant seeds.

BEGIN;

INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, min_insertion_mm, source_url, last_verified_at, verified, manufacturer_specs, sold_separately)
SELECT b.id, 'Giant Variant seatpost for 2024+ TCR', v.offset_mm, 375, NULL, 80,
       'https://www.giant-bicycles.com/ie/variant-seatpost-for-2024plus-tcr-2024', NOW(), FALSE,
       '{"shape": "aero", "weight_g": 195, "item_no": "150000154", "length_meaning": "bottom to rail centre", "note": "Offset -5 or +15 mm (page: Offset -5/+15); two rows. Not compatible with pre-model year 2024 TCR and Langma frames."}'::jsonb,
       TRUE
FROM brands b CROSS JOIN (VALUES (-5.0), (15.0)) AS v(offset_mm)
WHERE b.name = 'Giant'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'Giant Variant seatpost for 2024+ TCR' AND s.offset_mm = v.offset_mm);

INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, p.id, 'compatible', 'Giant: "Compatible with model year 2024 and on TCR frames".',
       'https://www.giant-bicycles.com/ie/variant-seatpost-for-2024plus-tcr-2024', NOW(), FALSE, '{}'::jsonb, 'brand_page'
FROM frames f JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Giant'
JOIN seatposts p ON p.model = 'Giant Variant seatpost for 2024+ TCR' JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Giant'
WHERE f.model = 'TCR Advanced Pro' AND f.model_year = 2027
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL DO NOTHING;

COMMIT;
