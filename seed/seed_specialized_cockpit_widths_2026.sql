-- File: seed/seed_specialized_cockpit_widths_2026.sql
-- Purpose: Roval Alpinist Cockpit II and Roval Rapide Cockpit product pages (page text read in full, 2026-12-27):
--   Technical Specifications: "Width - Hoods (c-c) 380mm, 400mm, 420mm, 440mm" (Alpinist II drops 396-456; Rapide drops 390-450).
--   The size pickers list length x width pairs; the loaded pairs match them exactly (Alpinist II 80-130, Rapide 75-135), so the widths are hoods widths.
-- Rerunnable. Load AFTER seed_part_fields.sql (that seed turns the width lists in the part JSON into rows without a basis).
BEGIN;
UPDATE cockpit_widths w SET width_basis = 'hoods'
FROM cockpits c JOIN brands b ON b.id = c.brand_id
WHERE w.cockpit_id = c.id AND b.name = 'Specialized' AND c.model IN ('Roval Alpinist Cockpit II', 'Roval Rapide Cockpit')
  AND w.width_basis IS NULL
  AND NOT EXISTS (SELECT 1 FROM cockpit_widths x WHERE x.cockpit_id = w.cockpit_id AND x.width_mm = w.width_mm AND x.width_basis = 'hoods');
DELETE FROM cockpit_widths w USING cockpits c JOIN brands b ON b.id = c.brand_id
WHERE w.cockpit_id = c.id AND b.name = 'Specialized' AND c.model IN ('Roval Alpinist Cockpit II', 'Roval Rapide Cockpit')
  AND w.width_basis IS NULL AND EXISTS (SELECT 1 FROM cockpit_widths x WHERE x.cockpit_id = w.cockpit_id AND x.width_mm = w.width_mm AND x.width_basis = 'hoods');
COMMIT;
