-- File: seed/seed_giant_stems_review_2027.sql
-- Purpose: Giant Contact stems, from the Giant Ireland shop pages (page text read):
--   contact-sl-aerolight-stem-2024: "Length: 70/80/90/100/110/120/130/140mm, Angle: -10°" (text above says "eight lengths from 80mm to 140mm": contradiction, the spec line lists 70-140, kept).
--   contact-slr-aerolight-stem-2024: same two lines, same contradiction. contact-sl-aerolight-plus15--stem-2025: 75/85/95/105 mm, +15°, alloy.
--   All on sale in Giant's own shop -> sold separately. The pages name only the steerer ("OverDrive Aero") and the bar ("current generation Contact Aero / D-Fuse"), not a frame, so no new fit is added.
--   The Zero Degree stem page ("Compatible with Advanced Pro & Advanced SL MY25+ TCR") lists no lengths and is not loaded.
-- Rerunnable.
BEGIN;

UPDATE stems SET sold_separately = TRUE
WHERE brand_id = (SELECT id FROM brands WHERE name = 'Giant') AND model IN ('Contact SL Aerolight stem', 'Contact SLR Aerolight stem');

INSERT INTO stems (brand_id, model, length_mm, angle_deg, source_url, last_verified_at, verified, manufacturer_specs, sold_separately)
SELECT b.id, 'Contact SL AeroLight +15 stem', v.l, 15,
       'https://www.giant-bicycles.com/ie/contact-sl-aerolight-plus15--stem-2025', NOW(), FALSE,
       '{"material": "alloy", "weight_g": 163, "clamp_mm": 31.8, "note": "Page: 75/85/95/105 mm, +15 deg, OverDrive Aero steerer only, fits current generation Contact Aero or D-Fuse handlebars."}'::jsonb, TRUE
FROM brands b CROSS JOIN (VALUES (75.0), (85.0), (95.0), (105.0)) v(l)
WHERE b.name = 'Giant'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'Contact SL AeroLight +15 stem' AND s.length_mm = v.l AND s.angle_deg = 15);

COMMIT;
