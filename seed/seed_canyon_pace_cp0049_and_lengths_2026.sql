-- File: seed/seed_canyon_pace_cp0049_and_lengths_2026.sql
-- Purpose: Second pass over Canyon's separate cockpits and stems, read from the product pages (page text, in a browser):
--   CP0018 T-Bar   https://www.canyon.com/en-de/gear/bike-parts/handlebars-and-stems/canyon-cp0018-t-bar/9102301.html
--       Page: stem lengths 70 to 130 mm in 10 mm steps (the first loading had 80 to 120), drops in S for 70-90 mm and L for 100-130 mm,
--       "Not interchangeable with CP0048", compatibility list by model: Aeroad, Endurace, Inflite, Ultimate (no model years).
--   CP0049 PACE Pro T-Bar   https://www.canyon.com/en-de/gear/bike-parts/handlebars-and-stems/canyon-pace-cp0049-pro-t-bar/9102380.html
--       Not loaded before. Lengths 70 to 140 mm, 195 g, "Compatible forks: FK0137-02 (Aeroad), FK0146-01 (Ultimate), FK0149-01 (Endurace)",
--       "Not interchangeable with CP0018"; compatibility list by model: Aeroad, Endurace, Grail, Inflite, Ultimate.
--   ST0035 stem    https://www.canyon.com/en-de/gear/bike-parts/handlebars-and-stems/canyon-st0035-1-14-al-road-and-gravel-stem/9102034.html
--       Length selector 50 to 120 mm (the page's detail line says 50 to 100 mm; the selector is what can be ordered), angle +/- 10 degrees,
--       31.8 mm clamp, 1 1/4" steerer. The compatibility list does not show on the page.
-- Fitments: CP0049 is linked only to the 2026 frames whose model the page names (Aeroad CFR, Ultimate CFR, Endurace CF SLX / CFR 2026). The
--       CP0018 list names models without years, so no new CP0018 link is made (Ultimate CFR 2023 stays as it was).
-- Rerunnable. Load after the other Canyon seeds.

BEGIN;

-- CP0018: 70 and 130 mm, copied from the 80 mm row (same part), with the lengths and source of the page.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT c.brand_id, c.model, v.length_mm, c.angle_deg, c.height_mm,
       'https://www.canyon.com/en-de/gear/bike-parts/handlebars-and-stems/canyon-cp0018-t-bar/9102301.html', NOW(), FALSE,
       c.manufacturer_specs || '{"available_lengths_mm": [70, 80, 90, 100, 110, 120, 130]}'::jsonb
FROM cockpits c CROSS JOIN (VALUES (70.0), (130.0)) AS v(length_mm)
WHERE c.model = 'CP0018 Aerocockpit' AND c.length_mm = 80
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = c.brand_id AND s.model = c.model AND s.length_mm = v.length_mm AND s.angle_deg IS NOT DISTINCT FROM c.angle_deg);
UPDATE cockpits SET manufacturer_specs = manufacturer_specs || '{"available_lengths_mm": [70, 80, 90, 100, 110, 120, 130]}'::jsonb
WHERE model = 'CP0018 Aerocockpit';

-- ST0035: 50 and 60 mm, copied from the 70 mm row.
INSERT INTO stems (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT s0.brand_id, s0.model, v.length_mm, s0.angle_deg, s0.height_mm,
       'https://www.canyon.com/en-de/gear/bike-parts/handlebars-and-stems/canyon-st0035-1-14-al-road-and-gravel-stem/9102034.html', NOW(), FALSE,
       s0.manufacturer_specs
FROM stems s0 CROSS JOIN (VALUES (50.0), (60.0)) AS v(length_mm)
WHERE s0.model = 'ST0035' AND s0.length_mm = 70
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = s0.brand_id AND s.model = s0.model AND s.length_mm = v.length_mm AND s.angle_deg IS NOT DISTINCT FROM s0.angle_deg);

-- CP0049 PACE Pro T-Bar: 70 to 140 mm. Angle and height are not published and not estimated: default rules apply.
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'CP0049 PACE Pro T-Bar', v.length_mm, NULL, NULL,
       'https://www.canyon.com/en-de/gear/bike-parts/handlebars-and-stems/canyon-pace-cp0049-pro-t-bar/9102380.html', NOW(), FALSE,
       '{"material": "Carbon (CF)", "weight_g": 195, "available_lengths_mm": [70, 80, 90, 100, 110, 120, 130, 140],
         "compatible_forks": "FK0137-02 (Aeroad), FK0146-01 (Ultimate), FK0149-01 (Endurace)",
         "note": "Modular PACE cockpit for performance road forks. Not interchangeable with CP0018. Angle and height not published: default rules apply."}'::jsonb
FROM brands b CROSS JOIN (VALUES (70.0), (80.0), (90.0), (100.0), (110.0), (120.0), (130.0), (140.0)) AS v(length_mm)
WHERE b.name = 'Canyon'
  AND NOT EXISTS (SELECT 1 FROM cockpits s WHERE s.brand_id = b.id AND s.model = 'CP0049 PACE Pro T-Bar' AND s.length_mm = v.length_mm);

INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, p.id, 'compatible',
       'Canyon lists the fork of this model for the CP0049 (FK0137-02 Aeroad, FK0146-01 Ultimate, FK0149-01 Endurace); model years are not stated on the page, linked to the 2026 frame.',
       'https://www.canyon.com/en-de/gear/bike-parts/handlebars-and-stems/canyon-pace-cp0049-pro-t-bar/9102380.html', NOW(), FALSE, '{}'::jsonb, 'brand_page'
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Canyon'
JOIN cockpits p ON p.model = 'CP0049 PACE Pro T-Bar'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Canyon'
WHERE f.model_year = 2026 AND f.model IN ('Aeroad CFR', 'Ultimate CFR', 'Endurace CF SLX', 'Endurace CFR')
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL DO NOTHING;

-- Endurace CF (ships with the ST0035 stem): Canyon's Endurace page says "PACE Bar on Endurace CFR and CF SLX" and the CP0049 page names the fork
-- FK0149-01 only as "(Endurace)". No source ties the CF to that fork, so CP0048 and CP0049 are "not known" there: no row.
DELETE FROM frame_component_fitments x USING frames f, cockpits c
WHERE x.frame_id = f.id AND x.cockpit_id = c.id AND f.model = 'Endurace CF' AND f.model_year = 2026
  AND c.model IN ('CP0048 PACE T-Bar', 'CP0049 PACE Pro T-Bar') AND x.basis <> 'brand_spec';

-- "Not interchangeable with CP0018" (CP0049 page, CP0018 page): where the frame's fork takes the PACE T-Bar, CP0018 does not fit;
-- the other way round, the PACE T-Bars do not fit the Ultimate CFR 2023, which ships with CP0018.
INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, p.id, 'incompatible', 'Canyon: CP0018 is "not interchangeable with CP0048" / "Exchange with CP0018 not possible"; this frame takes the PACE T-Bar.',
       'https://www.canyon.com/en-de/gear/bike-parts/handlebars-and-stems/canyon-cp0018-t-bar/9102301.html', NOW(), FALSE, '{}'::jsonb, 'brand_page'
FROM frames f JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Canyon'
JOIN cockpits p ON p.model = 'CP0018 Aerocockpit' JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Canyon'
WHERE f.model_year = 2026 AND f.model IN ('Aeroad CFR', 'Ultimate CFR', 'Endurace CF SLX', 'Endurace CFR')
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url, basis = EXCLUDED.basis
WHERE frame_component_fitments.basis <> 'brand_spec';

INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, p.id, 'incompatible', 'Canyon: the PACE T-Bar is "not interchangeable with CP0018", which ships on this frame.',
       'https://www.canyon.com/en-de/gear/bike-parts/handlebars-and-stems/canyon-pace-cp0049-pro-t-bar/9102380.html', NOW(), FALSE, '{}'::jsonb, 'brand_page'
FROM frames f JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Canyon'
JOIN cockpits p ON p.model IN ('CP0048 PACE T-Bar', 'CP0049 PACE Pro T-Bar') JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Canyon'
WHERE f.model = 'Ultimate CFR' AND f.model_year = 2023
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url, basis = EXCLUDED.basis
WHERE frame_component_fitments.basis <> 'brand_spec';

-- Sold as separate products on the pages above.
UPDATE cockpits SET sold_separately = TRUE WHERE model IN ('CP0018 Aerocockpit', 'CP0049 PACE Pro T-Bar');
UPDATE stems SET sold_separately = TRUE WHERE model = 'ST0035';

COMMIT;
