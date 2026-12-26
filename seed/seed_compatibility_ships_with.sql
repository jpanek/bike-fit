-- File: seed_compatibility_ships_with.sql
-- Purpose: Make the compatibility table say 'stock' (ships with it) for every stem, cockpit and seatpost in a factory
--          configuration, so the Compatibility page shows them for every frame. Only adds what is missing.
--
-- Safe to rerun: rows are added only if missing; compatibility rows are updated.

BEGIN;

-- Ships with: every part of a factory configuration is 'stock' for its size (added only if missing).
INSERT INTO frame_component_fitments (frame_size_id, stem_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT DISTINCT ON (fc.frame_size_id, fc.stem_id) fc.frame_size_id, fc.stem_id, 'stock', 'Ships with this size ('||fc.configuration_name||').', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc WHERE fc.stem_id IS NOT NULL
ON CONFLICT (frame_size_id, stem_id) WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL DO NOTHING;
INSERT INTO frame_component_fitments (frame_size_id, cockpit_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT DISTINCT ON (fc.frame_size_id, fc.cockpit_id) fc.frame_size_id, fc.cockpit_id, 'stock', 'Ships with this size ('||fc.configuration_name||').', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc WHERE fc.cockpit_id IS NOT NULL
ON CONFLICT (frame_size_id, cockpit_id) WHERE frame_size_id IS NOT NULL AND cockpit_id IS NOT NULL DO NOTHING;
INSERT INTO frame_component_fitments (frame_size_id, seatpost_id, status, notes, source_url, last_verified_at, verified, manufacturer_specs)
SELECT DISTINCT ON (fc.frame_size_id, fc.seatpost_id) fc.frame_size_id, fc.seatpost_id, 'stock', 'Ships with this size ('||fc.configuration_name||').', fc.source_url, NOW(), FALSE, '{}'::jsonb
FROM factory_configurations fc WHERE fc.seatpost_id IS NOT NULL
ON CONFLICT (frame_size_id, seatpost_id) WHERE frame_size_id IS NOT NULL AND seatpost_id IS NOT NULL DO NOTHING;

COMMIT;
