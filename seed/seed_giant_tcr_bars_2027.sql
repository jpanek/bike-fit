-- File: seed/seed_giant_tcr_bars_2027.sql
-- Purpose: Giant Contact SLR handlebar (2025) and the TCR Advanced Pro 2027 builds.
--   Bar page (https://www.giant-bicycles.com/ie/contact-slr-handlebar--2025-, page text read): carbon, 31.8 mm, "Width (Drop to Drop): 360 / 380 / 400 / 420 / 440mm; Width (Hood to Hood): 340 / 360 / 370 / 390 / 410mm;
--   Drop 125 mm (120 for 360/380); Reach 72 mm (68 for 360/380); Flare 11 deg (8 deg for 360/380)". Sold in Giant's own shop -> sold separately. The page names no frame, so no frame link is added.
--   Bike pages (https://www.giant-bicycles.com/ie/tcr-advanced-pro--dura-ace--2027, page text read): "Giant Contact SLR XS:420/370mm, S:420/370mm, M:440/390mm, M/L:440/390mm, L:440/390mm, XL:440/390mm"
--   and "Giant Contact SL AeroLight XS:80mm, S:90mm, M:100mm, M/L:110mm, L:110mm, XL:120mm". The 420/370 pairing on the bike page is not a pair in the bar page's own table (420 drop goes with 390 hoods): contradiction, not resolved; the first figure is used as the width.
--   Stem lengths for S-L already matched; the XL build (stem 120) was missing and is added. XS is not a frame size in the database.
-- Rerunnable.
BEGIN;
INSERT INTO handlebars (brand_id, model, width_mm, drop_mm, reach_mm, clamp_diameter_mm, flare_deg, source_url, last_verified_at, verified, manufacturer_specs, sold_separately)
SELECT b.id, 'Contact SLR handlebar (2025)', v.w, v.drop, v.reach, 31.8, v.flare, 'https://www.giant-bicycles.com/ie/contact-slr-handlebar--2025-', NOW(), FALSE,
       jsonb_build_object('material', 'Carbon', 'width_hood_to_hood_mm', v.hood, 'note', 'Width is drop to drop; weight 165 g (420 mm).'), TRUE
FROM brands b CROSS JOIN (VALUES (360.0,120.0,68.0,8.0,340),(380.0,120.0,68.0,8.0,360),(400.0,125.0,72.0,11.0,370),(420.0,125.0,72.0,11.0,390),(440.0,125.0,72.0,11.0,410)) v(w, drop, reach, flare, hood)
WHERE b.name = 'Giant'
  AND NOT EXISTS (SELECT 1 FROM handlebars h WHERE h.brand_id = b.id AND h.model = 'Contact SLR handlebar (2025)' AND h.width_mm = v.w);

INSERT INTO factory_configurations (frame_size_id, configuration_name, stem_id, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fs.id, 'Stock - Contact SL Aerolight stem', st.id, 'https://www.giant-bicycles.com/ie/tcr-advanced-pro--dura-ace--2027', NOW(), FALSE, '{}'::jsonb
FROM frame_sizes fs JOIN frames f ON f.id = fs.frame_id AND f.model = 'TCR Advanced Pro' JOIN brands b ON b.id = f.brand_id AND b.name = 'Giant'
JOIN stems st ON st.brand_id = b.id AND st.model = 'Contact SL Aerolight stem' AND st.length_mm = 120
WHERE fs.size = 'XL'
  AND NOT EXISTS (SELECT 1 FROM factory_configurations x WHERE x.frame_size_id = fs.id AND x.configuration_name = 'Stock - Contact SL Aerolight stem');

UPDATE factory_configurations fc SET handlebar_id = h.id
FROM frame_sizes fs, frames f, brands b, handlebars h,
     (VALUES ('S',420.0),('M',440.0),('ML',440.0),('L',440.0),('XL',440.0)) v(size, w)
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'TCR Advanced Pro' AND b.id = f.brand_id AND b.name = 'Giant'
  AND fs.size = v.size AND fc.configuration_name = 'Stock - Contact SL Aerolight stem'
  AND h.brand_id = b.id AND h.model = 'Contact SLR handlebar (2025)' AND h.width_mm = v.w;

INSERT INTO frame_component_fitments (frame_id, handlebar_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, h.id, 'compatible', 'Ships on TCR Advanced Pro 2027 builds with Contact SLR (bike page).', 'https://www.giant-bicycles.com/ie/tcr-advanced-pro--dura-ace--2027', NOW(), FALSE, '{}'::jsonb, 'brand_spec'
FROM frames f JOIN brands b ON b.id = f.brand_id AND b.name = 'Giant' JOIN handlebars h ON h.brand_id = b.id AND h.model = 'Contact SLR handlebar (2025)'
WHERE f.model = 'TCR Advanced Pro'
ON CONFLICT (frame_id, handlebar_id) WHERE frame_id IS NOT NULL AND handlebar_id IS NOT NULL DO NOTHING;
COMMIT;
