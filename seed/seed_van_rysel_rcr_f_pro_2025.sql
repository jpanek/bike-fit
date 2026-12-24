-- File: seed_van_rysel_rcr_f_pro_2025.sql
-- Purpose: Load the Van Rysel RCR-F Pro (2025; Decathlon also calls the newer one RCR-F2 Pro):
--          frame sizes XXS to XL, the one-piece Deda x VR RCR-F cockpits and the carbon aero seatposts,
--          with the factory cockpit and seatpost per size.
-- Sources (checked against each other while loading):
--   * Frame numbers: Rennrad-News test https://www.rennrad-news.de/news/van-rysel-rcr-f-aero-rennrad-test-info-preis
--     (reach, stack, head and seat angles, top tube, head tube, seat tube, chainstay, wheelbase, BB drop).
--     Bike Insights has the same numbers (from decathlon.de):
--     https://bikeinsights.com/bikes/67e6da5a194e4a001af90be2-van-rysel-rcr-f?version=2025&build=pro-inferno
--     Every value agrees, including the head tube angles (71/72/73/73/73/73) and seat tube angles.
--   * Cockpit: "Das einteilige Aero-Cockpit stammt von Deda" (Rennrad-News): one piece, so no stem
--     height default is allowed. Lengths 70/80/90/100/110/120 mm (XXS to XL) and bar widths
--     400/400/420/420/440/440 mm: https://www.decathlonpro.fr/rcr-f2-force-axs-pwr-grey-flow-id-8977196.html
--     and Bike Insights.
--   * Seatpost: same Decathlon page: "Tige de selle RCR-F Carbone offset -15mm", lengths XXS 268,
--     XS 314, S 330, M 352, L 400, XL 410 mm. The "-15" is read as a setback of 15 mm (behind the
--     shaft). It is the brand's own aero post (shape "aero").
--
-- NOT PUBLISHED, left empty:
--   * Cockpit angle: the default rule applies (-6 degrees).
--   * Spacers (maximum and as shipped): the default rule applies (30 mm).
-- NOT PUBLISHED, no default exists, so the bike stays out of the matches and is listed under
--   "Needs measuring" on the Assumptions page:
--   * Cockpit height (frame top to the cockpit centre at the steerer): a one-piece cockpit never
--     gets a default.
--   * Seatpost minimum insertion: an aero post gets no insertion default.
-- Only the stock cockpit lengths are loaded: nothing found says which others are sold for this bike.
--
-- Safe to rerun: rows are updated or inserted if missing. A value changed on the Assumptions page
-- (manufacturer_specs->'user_values') is never overwritten.

BEGIN;

INSERT INTO brands (name) VALUES ('Van Rysel') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'RCR-F Pro', 2025, 'RCR-F', 'road', 'aero',
           'https://www.rennrad-news.de/news/van-rysel-rcr-f-aero-rennrad-test-info-preis', NOW(), FALSE,
           '{"product_name": "RCR-F Pro (Decathlon also: RCR-F2 Pro)",
             "geometry_source": "rennrad-news.de, the same numbers on bikeinsights.com",
             "notes": "One-piece Deda x VR RCR-F cockpit; carbon aero seatpost with 15 mm setback."}'::jsonb
    FROM brands b WHERE b.name = 'Van Rysel'
    ON CONFLICT (brand_id, model, model_year) DO UPDATE SET
        family = EXCLUDED.family, category = EXCLUDED.category, type = EXCLUDED.type,
        source_url = EXCLUDED.source_url, manufacturer_specs = EXCLUDED.manufacturer_specs
    RETURNING id
),
size_data (size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg, seat_tube_length_mm,
           head_tube_length_mm, effective_top_tube_mm, wheelbase_mm, chainstay_length_mm,
           bottom_bracket_drop_mm) AS (
    VALUES
        ('XXS', 498, 382, 71.0, 75.5, 457, 92, 513, 980, 410, 73),
        ('XS', 504, 386, 72.0, 74.0, 467, 97, 531, 978, 410, 70),
        ('S', 520, 389, 73.0, 74.0, 477, 114, 540, 979, 410, 67),
        ('M', 535, 392, 73.0, 73.5, 487, 130, 552, 986, 410, 67),
        ('L', 561, 399, 73.0, 73.5, 518, 157, 566, 1002, 410, 67),
        ('XL', 585, 412, 73.0, 73.5, 547, 182, 587, 1022, 410, 67)
)
INSERT INTO frame_sizes (frame_id, size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg,
                         seat_tube_length_mm, head_tube_length_mm, effective_top_tube_mm, wheelbase_mm,
                         chainstay_length_mm, bottom_bracket_drop_mm,
                         source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, s.size, s.stack_mm, s.reach_mm, s.head_tube_angle_deg, s.seat_tube_angle_deg,
       s.seat_tube_length_mm, s.head_tube_length_mm, s.effective_top_tube_mm, s.wheelbase_mm,
       s.chainstay_length_mm, s.bottom_bracket_drop_mm,
       'https://www.rennrad-news.de/news/van-rysel-rcr-f-aero-rennrad-test-info-preis', NOW(), FALSE,
       '{"spacer_note": "Spacer information not found: the default rule applies."}'::jsonb
FROM frame_row f CROSS JOIN size_data s
ON CONFLICT (frame_id, size) DO UPDATE SET
    stack_mm = EXCLUDED.stack_mm, reach_mm = EXCLUDED.reach_mm,
    head_tube_angle_deg = EXCLUDED.head_tube_angle_deg, seat_tube_angle_deg = EXCLUDED.seat_tube_angle_deg,
    seat_tube_length_mm = EXCLUDED.seat_tube_length_mm, head_tube_length_mm = EXCLUDED.head_tube_length_mm,
    effective_top_tube_mm = EXCLUDED.effective_top_tube_mm, wheelbase_mm = EXCLUDED.wheelbase_mm,
    chainstay_length_mm = EXCLUDED.chainstay_length_mm, bottom_bracket_drop_mm = EXCLUDED.bottom_bracket_drop_mm,
    source_url = EXCLUDED.source_url;

-- One-piece Deda x VR RCR-F cockpit, one row per length. Angle and height are not published (empty).
INSERT INTO cockpits (brand_id, model, length_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Deda x VR RCR-F', v.length_mm,
       'https://www.decathlonpro.fr/rcr-f2-force-axs-pwr-grey-flow-id-8977196.html', NOW(), FALSE,
       jsonb_build_object('one_piece', true, 'bar_width_mm', v.width_mm,
                          'note', 'Angle and height not published. Height has no default (one-piece cockpit).')
FROM brands b
CROSS JOIN (VALUES (70.0, 400.0), (80.0, 400.0), (90.0, 420.0), (100.0, 420.0), (110.0, 440.0), (120.0, 440.0)) AS v(length_mm, width_mm)
WHERE b.name = 'Van Rysel'
  AND NOT EXISTS (SELECT 1 FROM cockpits c WHERE c.brand_id = b.id AND c.model = 'Deda x VR RCR-F' AND c.length_mm = v.length_mm);

-- Carbon aero seatpost, one row per length. Setback 15 mm ("offset -15mm" on Decathlon's page);
-- minimum insertion not published and no default for an aero post: needs measuring.
INSERT INTO seatposts (brand_id, model, offset_mm, length_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'RCR-F carbon aero seatpost', 15, v.length_mm,
       'https://www.decathlonpro.fr/rcr-f2-force-axs-pwr-grey-flow-id-8977196.html', NOW(), FALSE,
       '{"shape": "aero", "needs_measuring": ["min_insertion_mm"], "note": "Decathlon: offset -15mm, read as a setback of 15 mm. Minimum insertion not published."}'::jsonb
FROM brands b CROSS JOIN (VALUES (268.0), (314.0), (330.0), (352.0), (400.0), (410.0)) AS v(length_mm)
WHERE b.name = 'Van Rysel'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'RCR-F carbon aero seatpost' AND s.length_mm = v.length_mm);

-- Factory cockpit and seatpost per size.
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, cockpit_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Deda x VR RCR-F cockpit and carbon aero seatpost', 'VR-RCRF-STOCK', c.id, sp.id,
       'https://www.decathlonpro.fr/rcr-f2-force-axs-pwr-grey-flow-id-8977196.html', NOW(), FALSE,
       'Factory cockpit and seatpost for this size (RCR-F Pro).',
       jsonb_build_object('cockpit_length_mm', c.length_mm, 'seatpost_length_mm', sp.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('XXS', 70.0, 268.0), ('XS', 80.0, 314.0), ('S', 90.0, 330.0), ('M', 100.0, 352.0), ('L', 110.0, 400.0), ('XL', 120.0, 410.0))
     AS v(size, cockpit_length_mm, post_length_mm) ON v.size = fs.size
JOIN cockpits c ON c.brand_id = b.id AND c.model = 'Deda x VR RCR-F' AND c.length_mm = v.cockpit_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = 'RCR-F carbon aero seatpost' AND sp.length_mm = v.post_length_mm
WHERE b.name = 'Van Rysel' AND f.model = 'RCR-F Pro' AND f.model_year = 2025
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    cockpit_id = EXCLUDED.cockpit_id, seatpost_id = EXCLUDED.seatpost_id,
    source_url = EXCLUDED.source_url, notes = EXCLUDED.notes, manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.cockpit_id, 'stock', 'Factory cockpit for this size.', fc.source_url, NOW(), FALSE,
       jsonb_build_object('cockpit_length_mm', c.length_mm)
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
JOIN cockpits c ON c.id = fc.cockpit_id
WHERE b.name = 'Van Rysel' AND f.model = 'RCR-F Pro' AND f.model_year = 2025
  AND fc.configuration_name = 'Stock - Deda x VR RCR-F cockpit and carbon aero seatpost'
ON CONFLICT (frame_size_id, cockpit_id) WHERE frame_size_id IS NOT NULL AND cockpit_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

COMMIT;
