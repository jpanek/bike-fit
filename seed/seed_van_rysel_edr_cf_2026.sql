-- File: seed_van_rysel_edr_cf_2026.sql
-- Purpose: Load the Van Rysel EDR CF (2026): frame sizes, the separate Van Rysel stems and the
--          carbon seatposts, with the factory stem and seatpost per size.
-- Sources:
--   * Frame numbers: https://bikeinsights.com/bikes/60b3bc3ffebfa400204ca68f-van-rysel-edr-cf?version=2026
--     (taken by them from decathlon.fr; head tube angles with one decimal).
--   * Second source for the same table: Velo's review of the EDR CF Ultra, which reproduces
--     the Decathlon UK geometry table (https://veloracycling.com/tech/reviews/van-rysel-edr-cf-ultra-review-endurance-2026).
--     Stack, reach, seat tube, head tube, top tube, wheelbase and chainstay agree. Head tube angles
--     agree after rounding. The seat tube angles differ: Bike Insights shows 75/74/73/73/72 (whole
--     degrees, "seat tube exit angle"), Decathlon UK 75.1/74.6/73.5/73.5/72.9. The Decathlon UK
--     values are used. NOTE: Velo's table is headed EDR CF Ultra; the numbers equal the 2026 EDR CF.
--   * Stems and seatposts: https://www.decathlon.ie/p/357073-1853579-carbon-road-bike-sram-rival-axs-e1-2x12v-edr-cf-black.html
--     "The VAN RYSEL stem is made of aluminium", length XS 70, S 80, M 90, L 100, XL 110 mm;
--     handlebar aluminium with a 10 degree sweep, width 380/400/400/420/420; seatpost "VR CARBON",
--     27.2 mm diameter, length XS 300, S/M/L 350, XL 400 mm.
--
-- NOT PUBLISHED, left empty so the default rules apply (see docs/assumptions.md):
--   stem angle (-6 degrees), stem clamp height (40 mm) and headset cover (10 mm), spacer maximum
--   and spacers as shipped (30 mm).
--   seatpost setback (15 mm for a round post) and minimum insertion (80 mm): the post is a normal
--   round 27.2 mm post, marked "shape": "round" in its data. A brand's own aero post is marked
--   "aero" (setback 0 mm, but no insertion default); a post with no shape, or a seat mast, gets
--   none of these and is listed under "Needs measuring".
--
-- Safe to rerun: rows are updated in place. A value changed on the Assumptions page
-- (manufacturer_specs->'user_values') is never overwritten.

BEGIN;

INSERT INTO brands (name) VALUES ('Van Rysel') ON CONFLICT (name) DO NOTHING;

WITH frame_row AS (
    INSERT INTO frames (brand_id, model, model_year, family, category, type, source_url,
                        last_verified_at, verified, manufacturer_specs)
    SELECT b.id, 'EDR CF', 2026, 'EDR', 'road', 'endurance',
           'https://bikeinsights.com/bikes/60b3bc3ffebfa400204ca68f-van-rysel-edr-cf?version=2026', NOW(), FALSE,
           '{"product_name": "EDR CF 2026",
             "geometry_source": "bikeinsights.com (from decathlon.fr); seat tube angles from the Decathlon UK table",
             "notes": "Separate aluminium stem and handlebar (Decathlon product page). Seat tube angles from Decathlon UK; Bike Insights shows them rounded down."}'::jsonb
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
        ('XS', 524, 375, 69.8, 75.1, 450, 115, 515, 1010.0, 425, 67),
        ('S', 540, 380, 70.8, 74.6, 480, 130, 530, 1012.0, 425, 67),
        ('M', 568, 380, 71.5, 73.5, 500, 155, 548, 1014.5, 425, 67),
        ('L', 601, 386, 73.0, 73.5, 520, 185, 564, 1016.0, 425, 67),
        ('XL', 630, 388, 73.0, 72.9, 530, 215, 580, 1026.0, 425, 67)
)
INSERT INTO frame_sizes (frame_id, size, stack_mm, reach_mm, head_tube_angle_deg, seat_tube_angle_deg,
                         seat_tube_length_mm, head_tube_length_mm, effective_top_tube_mm, wheelbase_mm,
                         chainstay_length_mm, bottom_bracket_drop_mm,
                         source_url, last_verified_at, verified, manufacturer_specs)
SELECT f.id, s.size, s.stack_mm, s.reach_mm, s.head_tube_angle_deg, s.seat_tube_angle_deg,
       s.seat_tube_length_mm, s.head_tube_length_mm, s.effective_top_tube_mm, s.wheelbase_mm,
       s.chainstay_length_mm, s.bottom_bracket_drop_mm,
       'https://bikeinsights.com/bikes/60b3bc3ffebfa400204ca68f-van-rysel-edr-cf?version=2026', NOW(), FALSE,
       '{"spacer_note": "Spacer information not published: the default rule applies."}'::jsonb
FROM frame_row f CROSS JOIN size_data s
ON CONFLICT (frame_id, size) DO UPDATE SET
    stack_mm = EXCLUDED.stack_mm, reach_mm = EXCLUDED.reach_mm,
    head_tube_angle_deg = EXCLUDED.head_tube_angle_deg, seat_tube_angle_deg = EXCLUDED.seat_tube_angle_deg,
    seat_tube_length_mm = EXCLUDED.seat_tube_length_mm, head_tube_length_mm = EXCLUDED.head_tube_length_mm,
    effective_top_tube_mm = EXCLUDED.effective_top_tube_mm, wheelbase_mm = EXCLUDED.wheelbase_mm,
    chainstay_length_mm = EXCLUDED.chainstay_length_mm, bottom_bracket_drop_mm = EXCLUDED.bottom_bracket_drop_mm,
    source_url = EXCLUDED.source_url;

-- Stems: aluminium, 70 to 110 mm in 10 mm steps. Angle and height are not published (left empty).
INSERT INTO stems (brand_id, model, length_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'Van Rysel stem', v.length_mm,
       'https://www.decathlon.ie/p/357073-1853579-carbon-road-bike-sram-rival-axs-e1-2x12v-edr-cf-black.html',
       NOW(), FALSE, '{"material": "aluminium", "angle_and_height": "not published, default rules apply"}'::jsonb
FROM brands b CROSS JOIN (VALUES (70.0), (80.0), (90.0), (100.0), (110.0)) AS v(length_mm)
WHERE b.name = 'Van Rysel'
  AND NOT EXISTS (SELECT 1 FROM stems s WHERE s.brand_id = b.id AND s.model = 'Van Rysel stem' AND s.length_mm = v.length_mm);

-- Seatposts: VR carbon, round, 27.2 mm, 300 / 350 / 400 mm long. Setback and minimum insertion are
-- not published and stay empty, so the default rules apply.
INSERT INTO seatposts (brand_id, model, length_mm, diameter_mm, source_url, last_verified_at, verified, manufacturer_specs)
SELECT b.id, 'VR Carbon seatpost 27.2', v.length_mm, 27.2,
       'https://www.decathlon.ie/p/357073-1853579-carbon-road-bike-sram-rival-axs-e1-2x12v-edr-cf-black.html',
       NOW(), FALSE,
       '{"shape": "round", "note": "Setback and minimum insertion not published: the default rules apply."}'::jsonb
FROM brands b CROSS JOIN (VALUES (300.0), (350.0), (400.0)) AS v(length_mm)
WHERE b.name = 'Van Rysel'
  AND NOT EXISTS (SELECT 1 FROM seatposts s WHERE s.brand_id = b.id AND s.model = 'VR Carbon seatpost 27.2' AND s.length_mm = v.length_mm);

-- A database that already has the posts from the first version of this seed: they are round and no
-- longer need measuring (a real value, once known, goes in the empty columns and wins over the defaults).
UPDATE seatposts sp SET manufacturer_specs =
    (sp.manufacturer_specs - 'needs_measuring') || '{"shape": "round", "note": "Setback and minimum insertion not published: the default rules apply."}'::jsonb
FROM brands b
WHERE sp.brand_id = b.id AND b.name = 'Van Rysel' AND sp.model = 'VR Carbon seatpost 27.2';

-- Factory stem and seatpost per size.
INSERT INTO factory_configurations (frame_size_id, configuration_name, configuration_code, stem_id, seatpost_id,
                                    source_url, last_verified_at, verified, notes, manufacturer_specs)
SELECT fs.id, 'Stock - Van Rysel stem and carbon seatpost', 'VR-STOCK', st.id, sp.id,
       'https://www.decathlon.ie/p/357073-1853579-carbon-road-bike-sram-rival-axs-e1-2x12v-edr-cf-black.html', NOW(), FALSE,
       'Factory stem and seatpost for this size (EDR CF 2026).',
       jsonb_build_object('stem_length_mm', st.length_mm, 'seatpost_length_mm', sp.length_mm)
FROM frames f
JOIN brands b ON b.id = f.brand_id
JOIN frame_sizes fs ON fs.frame_id = f.id
JOIN (VALUES ('XS', 70.0, 300.0), ('S', 80.0, 350.0), ('M', 90.0, 350.0), ('L', 100.0, 350.0), ('XL', 110.0, 400.0))
     AS v(size, stem_length_mm, post_length_mm) ON v.size = fs.size
JOIN stems st ON st.brand_id = b.id AND st.model = 'Van Rysel stem' AND st.length_mm = v.stem_length_mm
JOIN seatposts sp ON sp.brand_id = b.id AND sp.model = 'VR Carbon seatpost 27.2' AND sp.length_mm = v.post_length_mm
WHERE b.name = 'Van Rysel' AND f.model = 'EDR CF' AND f.model_year = 2026
ON CONFLICT (frame_size_id, configuration_name) DO UPDATE SET
    stem_id = EXCLUDED.stem_id, seatpost_id = EXCLUDED.seatpost_id,
    source_url = EXCLUDED.source_url, notes = EXCLUDED.notes, manufacturer_specs = EXCLUDED.manufacturer_specs;

INSERT INTO frame_component_fitments (frame_size_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT fc.frame_size_id, fc.stem_id, 'stock', 'Factory Van Rysel stem for this size.', fc.source_url, NOW(), FALSE,
       jsonb_build_object('stem_length_mm', st.length_mm)
FROM factory_configurations fc
JOIN frame_sizes fs ON fs.id = fc.frame_size_id
JOIN frames f ON f.id = fs.frame_id
JOIN brands b ON b.id = f.brand_id
JOIN stems st ON st.id = fc.stem_id
WHERE b.name = 'Van Rysel' AND f.model = 'EDR CF' AND f.model_year = 2026
  AND fc.configuration_name = 'Stock - Van Rysel stem and carbon seatpost'
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

COMMIT;
