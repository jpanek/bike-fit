-- File: seed_trek_cockpits_2026.sql
-- Purpose: Add Trek's one-piece Aero RSL Road integrated handlebar/stem (70-130 mm), the Domane SLR 7 seatpost,
--          and their compatibility entries.
-- Sources (Trek's own pages, read 26 December 2026): the Aero RSL Road integrated handlebar/stem page (sizes,
--          'Compatible with Madone Gen 8, Checkmate SLR and Checkpoint SL Gen 3'); the Domane SLR 7 Gen 5 page
--          (seatpost, and the SLR 9's integrated bar/stem).
-- NOT PUBLISHED: stem angle and height of the Aero RSL cockpit (default rules); seatpost length (the seatpost is loaded
--          without a length, the saddle height check is skipped for it).
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

-- cockpit Trek Aero RSL Road integrated handlebar/stem: one row per length.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Trek Aero RSL Road integrated handlebar/stem', v.length_mm, NULL, NULL, 'https://www.trekbikes.com/gb/en_GB/equipment/cycling-components/bike-stems-and-accessories/integrated-handlebar/stems/trek-aero-rsl-road-integrated-handlebar/stem/p/48049/?colorCode=black_grey', NOW(), FALSE,
       '{"flare_deg": 6, "note": "One-piece OCLV carbon bar/stem, 70-130 mm in drop widths 380-440 mm (hood width 3 cm narrower). Angle and height not published: default rules apply. Electronic shifting only."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (70.0, '{"one_piece": true, "drop_widths_mm": [400]}'::jsonb), (80.0, '{"one_piece": true, "drop_widths_mm": [380, 400, 420]}'::jsonb), (90.0, '{"one_piece": true, "drop_widths_mm": [380, 400, 420]}'::jsonb), (100.0, '{"one_piece": true, "drop_widths_mm": [380, 400, 420, 440]}'::jsonb), (110.0, '{"one_piece": true, "drop_widths_mm": [380, 400, 420, 440]}'::jsonb), (120.0, '{"one_piece": true, "drop_widths_mm": [380, 400, 420, 440]}'::jsonb), (130.0, '{"one_piece": true, "drop_widths_mm": [400, 420]}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Trek'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = 'Trek Aero RSL Road integrated handlebar/stem' AND s.length_mm = v.length_mm);

-- seatpost Bontrager RSL carbon 27.2 mm seatpost, 5 mm offset: one row per length. Minimum insertion not published unless stated (default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Bontrager RSL carbon 27.2 mm seatpost, 5 mm offset', 5, v.length_mm, 27.2, 'https://www.trekbikes.com/gb/en_GB/bikes/road-bikes/performance-road-bikes/domane/f/F221/domane-slr-7-gen-5/79925/5349938', NOW(), FALSE, '{"shape": "round", "note": "Shipped on the Domane SLR 7 (Gen 5); length not published on the page, so the saddle height is not checked with this post."}'::jsonb
FROM brands b CROSS JOIN (VALUES (NULL::double precision)) AS v(length_mm)
WHERE b.name = 'Trek'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'Bontrager RSL carbon 27.2 mm seatpost, 5 mm offset' AND s.length_mm IS NOT DISTINCT FROM v.length_mm);

-- compatibility: Trek Domane Gen 5 2027 <- Trek Aero RSL Road integrated handlebar/stem: stock
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Domane SLR 9 Gen 5 (Trek Aero RSL Road integrated handlebar/stem); also sold separately.', 'https://www.trekbikes.com/gb/en_GB/bikes/road-bikes/performance-road-bikes/domane/f/F221/domane-slr-7-gen-5/79925/5349938', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Trek'
JOIN cockpits p ON p.model = 'Trek Aero RSL Road integrated handlebar/stem'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Trek'
WHERE f.model = 'Domane Gen 5' AND f.model_year = 2027
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Trek Madone SL Gen 8 2025 <- Trek Aero RSL Road integrated handlebar/stem: compatible
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'compatible', 'Trek''s page: compatible with Madone Gen 8 (requires additional parts).', 'https://www.trekbikes.com/gb/en_GB/equipment/cycling-components/bike-stems-and-accessories/integrated-handlebar/stems/trek-aero-rsl-road-integrated-handlebar/stem/p/48049/?colorCode=black_grey', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Trek'
JOIN cockpits p ON p.model = 'Trek Aero RSL Road integrated handlebar/stem'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Trek'
WHERE f.model = 'Madone SL Gen 8' AND f.model_year = 2025
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Trek Domane Gen 5 2027 <- Bontrager RSL carbon 27.2 mm seatpost, 5 mm offset: stock
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the Domane SLR 7 Gen 5.', 'https://www.trekbikes.com/gb/en_GB/bikes/road-bikes/performance-road-bikes/domane/f/F221/domane-slr-7-gen-5/79925/5349938', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Trek'
JOIN seatposts p ON p.model = 'Bontrager RSL carbon 27.2 mm seatpost, 5 mm offset'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Trek'
WHERE f.model = 'Domane Gen 5' AND f.model_year = 2027
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

COMMIT;
