-- File: seed/seed_trek_domane_comp_riser_2027.sql
-- Purpose: Domane SL 5 Gen 5 page (https://www.trekbikes.com/gb/en_GB/bikes/road-bikes/performance-road-bikes/domane/f/F221/domane-sl-5-gen-5/77555/5347955, page text read in full):
--   "Handlebar Size: XS Bontrager Comp Riser, alloy, 20 mm rise, 31.8, 70 mm reach, 36 cm width; S 38 cm; M, ML 40 cm; L, XL 42 cm"
--   "Stem XS Trek RCS Pro -7 deg 80 mm; S 90; M 100; ML, L 110; XL 120" and "Seatpost Bontrager carbon, 27.2 mm, 8 mm offset, 330 mm length": already match the database.
--   Loads the Comp Riser bar (36/38/40/42 cm), sets it in the Domane builds, links it to the frame. Drop is not stated. The same page's other builds list "Bontrager Pro Riser, OCLV Carbon" and
--   "Trek Aero RSL Road integrated bar/stem" without sizes in the list view; those are not loaded here.
-- Rerunnable.
BEGIN;
INSERT INTO handlebars (brand_id, model, width_mm, reach_mm, clamp_diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Bontrager Comp Riser handlebar (Domane SL 5)', v.w, 70, 31.8,
       'https://www.trekbikes.com/gb/en_GB/bikes/road-bikes/performance-road-bikes/domane/f/F221/domane-sl-5-gen-5/77555/5347955', NOW(), FALSE,
       '{"material": "Alloy", "rise_mm": 20, "note": "Page: XS 36 cm, S 38 cm, M/ML 40 cm, L/XL 42 cm."}'::jsonb
FROM brands b CROSS JOIN (VALUES (360.0),(380.0),(400.0),(420.0)) v(w)
WHERE b.name = 'Trek'
  AND NOT EXISTS (SELECT 1 FROM handlebars h WHERE h.brand_id = b.id AND h.model = 'Bontrager Comp Riser handlebar (Domane SL 5)' AND h.width_mm = v.w);

UPDATE factory_configurations fc SET handlebar_id = h.id
FROM frame_sizes fs, frames f, brands b, handlebars h,
     (VALUES ('XS',360.0),('S',380.0),('M',400.0),('ML',400.0),('L',420.0),('XL',420.0)) v(size, w)
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Domane Gen 5' AND b.id = f.brand_id AND b.name = 'Trek'
  AND fs.size = v.size AND h.brand_id = b.id AND h.model = 'Bontrager Comp Riser handlebar (Domane SL 5)' AND h.width_mm = v.w;

INSERT INTO frame_component_fitments (frame_id, handlebar_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, h.id, 'compatible', 'Ships on the Domane SL 5 Gen 5.', h.source_url, NOW(), FALSE, '{}'::jsonb, 'brand_spec'
FROM frames f JOIN brands b ON b.id = f.brand_id AND b.name = 'Trek' JOIN handlebars h ON h.brand_id = b.id AND h.model = 'Bontrager Comp Riser handlebar (Domane SL 5)'
WHERE f.model = 'Domane Gen 5'
ON CONFLICT (frame_id, handlebar_id) WHERE frame_id IS NOT NULL AND handlebar_id IS NOT NULL DO NOTHING;
COMMIT;
