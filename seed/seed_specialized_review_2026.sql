-- File: seed/seed_specialized_review_2026.sql
-- Purpose: Corrections from the second look at Specialized pages (page text read in a browser).
--   Roval Alpinist Stem page (https://www.specialized.com/us/en/roval-alpinist-stem/p/218335): "Lengths: 70, 80, 90, 100, 110, 120, 130mm",
--   "Rise: 6, 12, or 17 degree rise", clamp 31.8 mm, clamp height 40 mm. The first loading had a 60 mm length that is not on the page: removed.
--   The 12 and 17 degree rises stay unloaded (the page says "rise" while the Aethos 2 build lists "-6 degrees"; the sign convention is not settled).
--   Roval Rapide Stem: the product page found by search returns 404 (page not found), so the stem rows rest on a shop page (basis "shop") and the builds.
-- Rerunnable.

BEGIN;

DELETE FROM frame_component_fitments WHERE stem_id IN (SELECT id FROM stems WHERE model = 'Roval Alpinist stem' AND length_mm = 60
  AND brand_id = (SELECT id FROM brands WHERE name = 'Specialized'));
DELETE FROM stems WHERE model = 'Roval Alpinist stem' AND length_mm = 60
  AND brand_id = (SELECT id FROM brands WHERE name = 'Specialized');

UPDATE stems SET manufacturer_specs = manufacturer_specs || '{"note": "Sold separately in 70 to 130 mm (page: lengths 70 to 130 mm, rise 6, 12 or 17 degrees); stored at -6 degrees as on the Aethos 2 Expert build. The 12 and 17 degree versions are not loaded: the sign convention is not settled."}'::jsonb
WHERE model = 'Roval Alpinist stem' AND brand_id = (SELECT id FROM brands WHERE name = 'Specialized');

COMMIT;
