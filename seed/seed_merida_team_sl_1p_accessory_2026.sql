-- File: seed/seed_merida_team_sl_1p_accessory_2026.sql
-- Purpose: Merida accessory 1740 "TEAM SL 1P COCKPIT Road" (https://www.merida-bikes.com/en-gb/accessory/1740-2536/team-sl-1p-cockpit-road, page text read):
--   lengths 90/100/110 mm x widths 380/400/420 mm (nine item numbers), drop 125, reach 75, flare 2 deg, carbon, "Wireless gearing compatible only", approx. 320 g (100 x 420).
--   Merida's Scultura 10K bike page lists the handlebar "MERIDA TEAM SL 1P" in 380/400/420 and the stem "MERIDA TEAM ONE-PIECE": same name, same widths -> the Scultura cockpit TEAM ONE-PIECE is sold separately in 90/100/110 (all nine combinations).
--   The 120 mm length (XL) is not on the accessory page: sold separately NOT shown for 120. The Reacto "INTEGRATED" cockpit has the same widths but another name (with Smart Mount) and the accessory page does not name the Reacto: not known whether it is the same part.
--   Accessory 1501 "TEAM SL 1P cockpit Road" (400/420/440 x 90-130) stays a separate part. Rerunnable.
BEGIN;
UPDATE cockpits c SET sold_separately = TRUE, manufacturer_specs = c.manufacturer_specs || '{"accessory_1740": "TEAM SL 1P COCKPIT Road: 90/100/110 x 380/400/420, drop 125, reach 75, flare 2 deg, wireless gearing only"}'::jsonb
FROM brands b WHERE b.id = c.brand_id AND b.name = 'Merida' AND c.model = 'MERIDA TEAM ONE-PIECE' AND c.length_mm IN (90, 100, 110);

INSERT INTO cockpit_widths (cockpit_id, width_mm, width_basis, source_url)
SELECT c.id, w.w, NULL, 'https://www.merida-bikes.com/en-gb/accessory/1740-2536/team-sl-1p-cockpit-road'
FROM cockpits c JOIN brands b ON b.id = c.brand_id AND b.name = 'Merida' CROSS JOIN (VALUES (380),(400),(420)) w(w)
WHERE c.model = 'MERIDA TEAM ONE-PIECE' AND c.length_mm IN (90, 100, 110)
ON CONFLICT (cockpit_id, width_mm, width_basis) DO NOTHING;
COMMIT;
