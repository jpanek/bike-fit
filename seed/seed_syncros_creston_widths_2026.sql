-- File: seed/seed_syncros_creston_widths_2026.sql
-- Purpose: Syncros Creston iC SL Aero, one product page per width (page text read, https://www.syncros.com/global/en/product/syncros-creston-ic-sl-aero-<width>mm-integrated-cockpit, and the Sprint 360 page):
--   360 Sprint: 80, 90, 100, 110, 120, 130 mm | 380: 70, 80, 90, 100, 110 | 400: 80-130 | 420: 90-130 | 440: 110, 120, 130, 140.
--   All: "Compact Bend 75mm/125mm Reach/Drop", angle -10 deg, "COMPATIBLE BIKE MODEL SCOTT Foil MY23", "Exclusive on the new SCOTT Foil".
--   Generation rule used for every brand: a part counts as fitting when the brand's own pages show it is the same frame generation. Scott's Foil RC Pro 2026 page ships this very cockpit
--   and the Syncros page says it was developed for the Foil (MY23 generation), so it fits the Foil RC 2026 (brand_page); the generation is in the note.
--   Adds lengths 70, 130, 140 and the width options per length; marks sold separately (Syncros store). Width basis is not stated on the page.
-- Rerunnable. Load after the Scott Foil seed.
BEGIN;
INSERT INTO cockpits (brand_id, model, length_mm, angle_deg, drop_mm, reach_mm, flare_deg, source_url, last_verified_at, verified, manufacturer_specs, sold_separately)
SELECT b.id, 'Syncros Creston iC SL Aero carbon combo', v.l, -10, 125, 75, NULL, 'https://www.syncros.com/global/en/product/syncros-creston-ic-sl-aero-380mm-integrated-cockpit', NOW(), FALSE,
       '{"one_piece": true, "note": "Syncros store: one page per width; lengths 70-140 mm across widths 360-440 mm."}'::jsonb, TRUE
FROM brands b CROSS JOIN (VALUES (70.0),(130.0),(140.0)) v(l)
WHERE b.name = 'Scott'
  AND NOT EXISTS (SELECT 1 FROM cockpits c WHERE c.brand_id = b.id AND c.model = 'Syncros Creston iC SL Aero carbon combo' AND c.length_mm = v.l);

UPDATE cockpits c SET sold_separately = TRUE, angle_deg = COALESCE(c.angle_deg, -10), drop_mm = COALESCE(c.drop_mm, 125), reach_mm = COALESCE(c.reach_mm, 75)
FROM brands b WHERE b.id = c.brand_id AND b.name = 'Scott' AND c.model = 'Syncros Creston iC SL Aero carbon combo';

INSERT INTO cockpit_widths (cockpit_id, width_mm, width_basis, source_url)
SELECT c.id, v.w, NULL, 'https://www.syncros.com/global/en/product/syncros-creston-ic-sl-aero-380mm-integrated-cockpit'
FROM cockpits c JOIN brands b ON b.id = c.brand_id AND b.name = 'Scott'
JOIN (VALUES (70,380),(80,360),(80,380),(80,400),(90,360),(90,380),(90,400),(90,420),(100,360),(100,380),(100,400),(100,420),
             (110,360),(110,380),(110,400),(110,420),(110,440),(120,360),(120,400),(120,420),(120,440),(130,360),(130,400),(130,420),(130,440),(140,440)) v(l, w) ON v.l = c.length_mm
WHERE c.model = 'Syncros Creston iC SL Aero carbon combo'
ON CONFLICT (cockpit_id, width_mm, width_basis) DO NOTHING;

INSERT INTO frame_component_fitments (frame_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, c.id, 'compatible', 'Syncros page: compatible with SCOTT Foil MY23 (the generation of the Foil RC 2026, which ships this cockpit).', 'https://www.syncros.com/global/en/product/syncros-creston-ic-sl-aero-380mm-integrated-cockpit', NOW(), FALSE, '{}'::jsonb, 'brand_page'
FROM frames f JOIN brands b ON b.id = f.brand_id AND b.name = 'Scott' JOIN cockpits c ON c.brand_id = b.id AND c.model = 'Syncros Creston iC SL Aero carbon combo'
WHERE f.model = 'Foil RC'
ON CONFLICT (frame_id, cockpit_id) WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL DO UPDATE SET basis = 'brand_page', source_url = EXCLUDED.source_url, notes = EXCLUDED.notes;
COMMIT;
