-- File: seed/seed_bianchi_specialissima_widths_2027.sql
-- Purpose: Specialissima RC page (https://bianchi.com/products/specialissima-rc-2027, page text read in full):
--   "integrated handlebar, for Acros ICR system drop 125mm, reach 80mm Size: 90/380 (47-50 cm); 100/380 (53 cm); 110/400 (55-57 cm); 120/420 (59 cm)"
--   -> length/width per size. Lengths and the seatpost lines (280/300/300/350, offsets 0/0/0/20) already match the database; widths are added here. Width basis not stated.
-- Rerunnable.
BEGIN;
UPDATE factory_configurations fc SET cockpit_width_mm = v.w
FROM frame_sizes fs, frames f, (VALUES ('47',380),('50',380),('53',380),('55',400),('57',400),('59',420)) v(size, w)
WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model = 'Specialissima' AND fs.size = v.size AND fc.cockpit_id IS NOT NULL;

INSERT INTO cockpit_widths (cockpit_id, width_mm, width_basis, source_url)
SELECT c.id, v.w, NULL, 'https://bianchi.com/products/specialissima-rc-2027'
FROM cockpits c JOIN brands b ON b.id = c.brand_id AND b.name = 'Bianchi'
JOIN (VALUES (90.0,380),(100.0,380),(110.0,400),(120.0,420)) v(l, w) ON v.l = c.length_mm
WHERE c.model = 'Bianchi Reparto Corse integrated handlebar (Specialissima, Acros ICR)'
ON CONFLICT (cockpit_id, width_mm, width_basis) DO NOTHING;
COMMIT;
