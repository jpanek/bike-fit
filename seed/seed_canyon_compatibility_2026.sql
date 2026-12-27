-- File: seed_canyon_compatibility_2026.sql
-- Purpose: Compatibility entries for Canyon parts, read from the compatibility lists on Canyon's own part pages
--          (canyon.com/en-de, 26 December 2026): CP0048 PACE T-Bar, SP0064, SP0095 (the separately sold zero-setback post, stored as SP0095; SP095 is the Ultimate CFR 2026's own 15 mm setback post).
-- A frame's stock entries are never downgraded. Where Canyon's page shows no compatibility list (CP0018, ST0035) or the page
-- was not found (SP0057, SP0093, SP0105), nothing is entered: not known.
-- SP0044: Canyon's shop search for 'SP0044' returns no SP0044 product (it returns the SP0064), so it is not loaded.
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

-- compatibility: Canyon Aeroad CFR 2026 <- CP0048 PACE T-Bar: compatible
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'compatible', 'Canyon''s page for the CP0048 PACE T-Bar lists Aeroad, Endurace, Endurace:ONfly, Grail, Inflite and Ultimate as compatible (stock where the bike ships with it).', 'https://www.canyon.com/en-de/gear/bike-parts/handlebars-and-stems/canyon-pace-cp0048-t-bar/9102472.html', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Canyon'
JOIN cockpits p ON p.model = 'CP0048 PACE T-Bar'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Canyon'
WHERE f.model = 'Aeroad CFR' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.basis <> 'brand_spec';

-- compatibility: Canyon Endurace CF SLX 2026 <- CP0048 PACE T-Bar: compatible
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'compatible', 'Canyon''s page for the CP0048 PACE T-Bar lists Aeroad, Endurace, Endurace:ONfly, Grail, Inflite and Ultimate as compatible (stock where the bike ships with it).', 'https://www.canyon.com/en-de/gear/bike-parts/handlebars-and-stems/canyon-pace-cp0048-t-bar/9102472.html', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Canyon'
JOIN cockpits p ON p.model = 'CP0048 PACE T-Bar'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Canyon'
WHERE f.model = 'Endurace CF SLX' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.basis <> 'brand_spec';

-- compatibility: Canyon Endurace CFR 2026 <- CP0048 PACE T-Bar: compatible
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'compatible', 'Canyon''s page for the CP0048 PACE T-Bar lists Aeroad, Endurace, Endurace:ONfly, Grail, Inflite and Ultimate as compatible (stock where the bike ships with it).', 'https://www.canyon.com/en-de/gear/bike-parts/handlebars-and-stems/canyon-pace-cp0048-t-bar/9102472.html', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Canyon'
JOIN cockpits p ON p.model = 'CP0048 PACE T-Bar'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Canyon'
WHERE f.model = 'Endurace CFR' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.basis <> 'brand_spec';

-- compatibility: Canyon Ultimate CFR 2026 <- CP0048 PACE T-Bar: compatible
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'compatible', 'Canyon''s page for the CP0048 PACE T-Bar lists Aeroad, Endurace, Endurace:ONfly, Grail, Inflite and Ultimate as compatible (stock where the bike ships with it).', 'https://www.canyon.com/en-de/gear/bike-parts/handlebars-and-stems/canyon-pace-cp0048-t-bar/9102472.html', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Canyon'
JOIN cockpits p ON p.model = 'CP0048 PACE T-Bar'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Canyon'
WHERE f.model = 'Ultimate CFR' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.basis <> 'brand_spec';

-- compatibility: Canyon Endurace CF 2026 <- CP0048 PACE T-Bar: compatible
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'compatible', 'Canyon''s page for the CP0048 PACE T-Bar lists Aeroad, Endurace, Endurace:ONfly, Grail, Inflite and Ultimate as compatible (stock where the bike ships with it).', 'https://www.canyon.com/en-de/gear/bike-parts/handlebars-and-stems/canyon-pace-cp0048-t-bar/9102472.html', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Canyon'
JOIN cockpits p ON p.model = 'CP0048 PACE T-Bar'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Canyon'
WHERE f.model = 'Endurace CF' AND f.model_year = 2026
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.basis <> 'brand_spec';

-- compatibility: Canyon Ultimate CFR 2023 <- SP0064: compatible
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'compatible', 'Canyon''s page for the SP0064: ''Compatible with all Ultimate from MY23''.', 'https://www.canyon.com/en-de/gear/bike-parts/posts-and-clamps/canyon-sp0064-cf-lightweight-seatpost/10011913.html', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Canyon'
JOIN seatposts p ON p.model = 'SP0064'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Canyon'
WHERE f.model = 'Ultimate CFR' AND f.model_year = 2023
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.basis <> 'brand_spec';

-- compatibility: Canyon Ultimate CFR 2026 <- SP0064: compatible
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'compatible', 'Canyon''s page for the SP0064: ''Compatible with all Ultimate from MY23''.', 'https://www.canyon.com/en-de/gear/bike-parts/posts-and-clamps/canyon-sp0064-cf-lightweight-seatpost/10011913.html', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Canyon'
JOIN seatposts p ON p.model = 'SP0064'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Canyon'
WHERE f.model = 'Ultimate CFR' AND f.model_year = 2026
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.basis <> 'brand_spec';

-- seatpost SP0095: one row per length. Minimum insertion not published unless stated (default rule applies).
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'SP0095', 0, v.length_mm, NULL, 'https://www.canyon.com/en-de/gear/bike-parts/posts-and-clamps/canyon-sp0095-zero-setback-seatpost/10016567.html', NOW(), FALSE, '{"shape": "aero", "note": "Canyon SP0095 Zero Setback Seatpost, sold separately (same family as the SP0094 comfort-setback post). Not the SP095 that ships on the Ultimate CFR 2026 (15 mm setback, 349 mm). Length not published on the page."}'::jsonb
FROM brands b CROSS JOIN (VALUES (NULL::double precision)) AS v(length_mm)
WHERE b.name = 'Canyon'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'SP0095' AND s.length_mm IS NOT DISTINCT FROM v.length_mm);

-- compatibility: Canyon Ultimate CFR 2026 <- SP0095: compatible
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'compatible', 'Canyon''s page for the SP0095 Zero Setback Seatpost lists Grail, Inflite and Ultimate.', 'https://www.canyon.com/en-de/gear/bike-parts/posts-and-clamps/canyon-sp0095-zero-setback-seatpost/10016567.html', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Canyon'
JOIN seatposts p ON p.model = 'SP0095'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Canyon'
WHERE f.model = 'Ultimate CFR' AND f.model_year = 2026
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.basis <> 'brand_spec';

-- compatibility: Canyon Ultimate CFR 2023 <- SP0095: compatible
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'compatible', 'Canyon''s page for the SP0095 Zero Setback Seatpost lists Grail, Inflite and Ultimate.', 'https://www.canyon.com/en-de/gear/bike-parts/posts-and-clamps/canyon-sp0095-zero-setback-seatpost/10016567.html', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Canyon'
JOIN seatposts p ON p.model = 'SP0095'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Canyon'
WHERE f.model = 'Ultimate CFR' AND f.model_year = 2023
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.basis <> 'brand_spec';

-- compatibility: Canyon Aeroad CFR 2026 <- SP0095: incompatible
INSERT INTO frame_component_fitments (frame_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'incompatible', 'Canyon''s compatibility list for the SP0095 names Grail, Inflite and Ultimate, not Aeroad; Juraj confirms it does not fit the Aeroad CFR.', 'https://www.canyon.com/en-de/gear/bike-parts/posts-and-clamps/canyon-sp0095-zero-setback-seatpost/10016567.html', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Canyon'
JOIN seatposts p ON p.model = 'SP0095'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Canyon'
WHERE f.model = 'Aeroad CFR' AND f.model_year = 2026
ON CONFLICT (frame_id, seatpost_id) WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.basis <> 'brand_spec';

-- Correction: an earlier version of this file linked the SP0095 page to the SP095 record (the Ultimate CFR 2026's own post).


-- Where the CP0048 widths come from (kept so the 390/415/440 mm can be checked again): the PACE bar page and the product page.
UPDATE cockpits c SET manufacturer_specs = c.manufacturer_specs || jsonb_build_object(
    'width_options_source', 'https://www.canyon.com/en-cy/road-bikes/pace-bar/',
    'cockpit_product_source', 'https://www.canyon.com/en-us/gear/components/handlebars-and-stems/canyon-cp0048-pace-t-bar/9102266.html',
    'geometry_sheet_width_range_mm', jsonb_build_array(390, 440))
FROM brands b WHERE b.id = c.brand_id AND b.name = 'Canyon' AND c.model = 'CP0048 PACE T-Bar' AND c.length_mm BETWEEN 80 AND 120
  AND NOT (c.manufacturer_specs ? 'width_options_source');

COMMIT;
