-- File: seed/seed_trek_review_2026.sql
-- Purpose: review of Trek parts against Trek's own pages (page text read).
--  1. RCS Pro Blendr on the Madone SL Gen 8. Trek's part page (https://www.trekbikes.com/gb/en_GB/equipment/cycling-components/bike-stems-and-accessories/bike-stems/trek-rcs-pro-blendr-stem/p/69283/) names
--     no frame ("fits seamlessly with the headset top cap ... Blendr compatibility"); a shop named only the 2023 Domane. The stock stem per size on our Madone rows comes from a third-party
--     page (bikeinsights), not from a Trek build page, and Trek's Madone Gen 8 builds read on trekbikes.com list the Aero RSL integrated bar/stem on SLR 9, SLR 7 and SL 7 (SL 6 / SL 5 build lines not read per size).
--     The fits for the other lengths and the +7 deg version are set in seed_trek_madone_faq_2026.sql from Trek's Madone Gen 8 FAQ (RCS Pro = "the current RCS Pro Blendr stem (included with Madone SL Gen 8)").
--  2. Trek Aero RSL Road integrated bar/stem, per-size widths from the Madone SLR 9 Gen 8 build page
--     (https://www.trekbikes.com/gb/en_GB/bikes/road-bikes/performance-road-bikes/madone/f/F213/madone-slr-9-gen-8/46707/5320730), "Handlebar/stem (integrated)":
--     XS 35 cm control width / 38 cm drop width / 80 mm stem; S 37/40/90; M 39/42/90; ML, L 39/42/100; XL 41/44/110. Control width is stored as hoods, drop width as drops.
-- Rerunnable.
BEGIN;
UPDATE factory_configurations fc SET notes = COALESCE(fc.notes || ' ', '') || 'Stock stem per size from a third-party page (bikeinsights), not a Trek build page.'
FROM frame_sizes fs, frames f WHERE fc.frame_size_id = fs.id AND fs.frame_id = f.id AND f.model LIKE 'Madone%' AND fc.configuration_name LIKE 'Stock - RCS Pro Blendr%'
  AND COALESCE(fc.notes, '') NOT LIKE '%third-party%';

INSERT INTO cockpit_widths (cockpit_id, width_mm, width_basis, source_url)
SELECT c.id, v.w, v.basis, 'https://www.trekbikes.com/gb/en_GB/bikes/road-bikes/performance-road-bikes/madone/f/F213/madone-slr-9-gen-8/46707/5320730'
FROM cockpits c JOIN brands b ON b.id = c.brand_id AND b.name = 'Trek'
JOIN (VALUES (80.0,350,'hoods'),(80.0,380,'drops'),(90.0,370,'hoods'),(90.0,390,'hoods'),(90.0,400,'drops'),(90.0,420,'drops'),
             (100.0,390,'hoods'),(100.0,420,'drops'),(110.0,410,'hoods'),(110.0,440,'drops')) v(l, w, basis) ON v.l = c.length_mm
WHERE c.model = 'Trek Aero RSL Road integrated handlebar/stem'
ON CONFLICT (cockpit_id, width_mm, width_basis) DO NOTHING;
COMMIT;
