-- File: seed/seed_trek_madone_faq_2026.sql
-- Purpose: Trek's Madone Gen 8 FAQ (https://www.trekbikes.com/us/en_US/FAQ/madone-gen8/, page text read) says:
--   "RCS Pro: For use with the current RCS Pro Blendr stem (included with Madone SL Gen 8)"; "RCS Race: For use with the new RSL Aero bar/stem (included with Madone SLR Gen 8)";
--   the RSL Aero bar/stem is "available aftermarket for Madone SL complete bikes, Madone SL/SLR framesets"; "Is the new RSL Aero bar/stem compatible with mechanical shifting? No."
--   -> every length and both angles of the RCS Pro Blendr fit the Madone SL Gen 8 (the page names the stem model, not lengths); the Aero RSL integrated bar/stem fits and is sold separately for the Madone SL, not with mechanical shifting.
--   The lengths shipped per size stay marked third-party (bikeinsights) on the builds. Rerunnable; loaded after seed_fits_from_builds.sql.
BEGIN;
INSERT INTO frame_component_fitments (frame_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs, basis)
SELECT f.id, st.id, 'compatible', 'Trek Madone Gen 8 FAQ: RCS Pro is for the current RCS Pro Blendr stem (included with Madone SL Gen 8); the FAQ names the stem model, not lengths.',
       'https://www.trekbikes.com/us/en_US/FAQ/madone-gen8/', NOW(), FALSE, '{}'::jsonb, 'brand_page'
FROM frames f JOIN brands b ON b.id = f.brand_id AND b.name = 'Trek' JOIN stems st ON st.brand_id = b.id AND st.model = 'RCS Pro Blendr'
WHERE f.model = 'Madone SL Gen 8'
ON CONFLICT (frame_id, stem_id) WHERE frame_id IS NOT NULL AND stem_id IS NOT NULL
DO UPDATE SET status = 'compatible', basis = 'brand_page', notes = EXCLUDED.notes, source_url = EXCLUDED.source_url;

UPDATE frame_component_fitments x SET basis = 'brand_page', source_url = 'https://www.trekbikes.com/us/en_US/FAQ/madone-gen8/',
  notes = 'Trek Madone Gen 8 FAQ: the RSL Aero bar/stem is available aftermarket for Madone SL complete bikes and SL/SLR framesets; it is NOT compatible with mechanical shifting. Trek part page: compatible with Madone Gen 8 (requires additional parts).'
FROM frames f, cockpits c WHERE f.id = x.frame_id AND c.id = x.cockpit_id AND f.model = 'Madone SL Gen 8' AND c.model = 'Trek Aero RSL Road integrated handlebar/stem' AND x.status = 'compatible';
COMMIT;
