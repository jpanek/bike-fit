-- File: seed_giant_stems_2026.sql
-- Purpose: Add the Giant Contact SL and SLR AeroLight stems (70-140 mm) and their compatibility entries for the TCR Advanced Pro.
-- Sources (Giant's own pages, read 26 December 2026): the two stem pages (length list, -10 degrees, stack height) and the
--          TCR Advanced Pro spec pages (which trim ships which stem). Giant has no one-piece cockpit on this frame.
-- NOT LOADED: the Contact SL AeroLight Zero Degree stem ('compatible with Advanced Pro & Advanced SL MY25+ TCR'): its
--          page lists no lengths.
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

-- stem Contact SL Aerolight stem: one row per length.
INSERT INTO stems (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Contact SL Aerolight stem', v.length_mm, -10, NULL, 'https://www.giant-bicycles.com/ie/contact-sl-aerolight-stem-2024', NOW(), FALSE,
       '{"clamp_diameter_mm": 31.8, "stack_height_mm": 40, "note": "Alloy; 70 to 140 mm as published. Only for OverDrive Aero steerers."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (70.0, '{}'::jsonb), (80.0, '{}'::jsonb), (90.0, '{}'::jsonb), (100.0, '{}'::jsonb), (110.0, '{}'::jsonb), (120.0, '{}'::jsonb), (130.0, '{}'::jsonb), (140.0, '{}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Giant'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'Contact SL Aerolight stem' AND s.length_mm = v.length_mm);

-- stem Contact SLR Aerolight stem: one row per length.
INSERT INTO stems (brand_id, model, length_mm, angle_deg, height_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Contact SLR Aerolight stem', v.length_mm, -10, NULL, 'https://www.giant-bicycles.com/ie/contact-slr-aerolight-stem-2024', NOW(), FALSE,
       '{"clamp_diameter_mm": 31.8, "stack_height_mm": 44, "note": "Composite; 70 to 140 mm as published. Only for OverDrive Aero steerers."}'::jsonb || v.extra
FROM brands b CROSS JOIN (VALUES (70.0, '{}'::jsonb), (80.0, '{}'::jsonb), (90.0, '{}'::jsonb), (100.0, '{}'::jsonb), (110.0, '{}'::jsonb), (120.0, '{}'::jsonb), (130.0, '{}'::jsonb), (140.0, '{}'::jsonb)) AS v(length_mm, extra)
WHERE b.name = 'Giant'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'Contact SLR Aerolight stem' AND s.length_mm = v.length_mm);

-- compatibility: Giant TCR Advanced Pro 2027 <- Contact SL Aerolight stem: stock
INSERT INTO frame_component_fitments (frame_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the TCR Advanced Pro 1-Di2; sold separately 70-140 mm.', 'https://www.giant-bicycles.com/ie/tcr-advanced-pro-1-di2-2027', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Giant'
JOIN stems p ON p.model = 'Contact SL Aerolight stem'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Giant'
WHERE f.model = 'TCR Advanced Pro' AND f.model_year = 2027
ON CONFLICT (frame_id, stem_id) WHERE frame_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

-- compatibility: Giant TCR Advanced Pro 2027 <- Contact SLR Aerolight stem: stock
INSERT INTO frame_component_fitments (frame_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, p.id, 'stock', 'Ships on the TCR Advanced Pro 0, Dura-Ace and 0 AXS (Contact SLR / AeroLight); sold separately 70-140 mm.', 'https://www.giant-bicycles.com/ie/tcr-advanced-pro-0-di2-2027', NOW(), FALSE, '{}'::jsonb
FROM frames f
JOIN brands fb ON fb.id = f.brand_id AND fb.name = 'Giant'
JOIN stems p ON p.model = 'Contact SLR Aerolight stem'
JOIN brands pb ON pb.id = p.brand_id AND pb.name = 'Giant'
WHERE f.model = 'TCR Advanced Pro' AND f.model_year = 2027
ON CONFLICT (frame_id, stem_id) WHERE frame_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url
WHERE frame_component_fitments.status <> 'stock' OR EXCLUDED.status = 'stock';

COMMIT;
