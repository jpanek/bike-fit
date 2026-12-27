-- File: sql/migrate_parts_structure.sql
-- Purpose: Move an existing database to the parts structure of 27 December 2026 (see docs/data.md):
--   * one vocabulary for the compatibility table: 'compatible' (fits) and 'incompatible' (does not fit);
--     "ships with it" lives only in factory_configurations; no row at all means "not known"
--   * every row says how we know (basis)
--   * sold_separately and part_code columns on the four part tables, cockpit_widths, the width a size ships with
--   * unique parts (a part cannot be loaded twice, empty values included)
-- Run it once on a database made before that date, then run seed/seed_part_fields.sql.
-- Safe to rerun. Back the database up first (see .claude/skills/load-brand/SKILL.md).

BEGIN;

-- 1. New columns and the width table ---------------------------------------------------------------------------------
ALTER TABLE stems       ADD COLUMN IF NOT EXISTS sold_separately BOOLEAN, ADD COLUMN IF NOT EXISTS part_code VARCHAR(30);
ALTER TABLE cockpits    ADD COLUMN IF NOT EXISTS sold_separately BOOLEAN, ADD COLUMN IF NOT EXISTS part_code VARCHAR(30);
ALTER TABLE handlebars  ADD COLUMN IF NOT EXISTS sold_separately BOOLEAN, ADD COLUMN IF NOT EXISTS part_code VARCHAR(30);
ALTER TABLE seatposts   ADD COLUMN IF NOT EXISTS sold_separately BOOLEAN, ADD COLUMN IF NOT EXISTS part_code VARCHAR(30);

ALTER TABLE factory_configurations
    ADD COLUMN IF NOT EXISTS cockpit_width_mm DOUBLE PRECISION,
    ADD COLUMN IF NOT EXISTS is_reference BOOLEAN NOT NULL DEFAULT FALSE;

CREATE TABLE IF NOT EXISTS cockpit_widths (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    cockpit_id BIGINT NOT NULL REFERENCES cockpits(id) ON DELETE CASCADE,
    width_mm DOUBLE PRECISION NOT NULL CHECK (width_mm > 0),
    width_basis VARCHAR(20),
    source_url TEXT,
    UNIQUE NULLS NOT DISTINCT (cockpit_id, width_mm, width_basis),
    CHECK (width_basis IS NULL OR width_basis IN ('drops', 'hoods'))
);
CREATE INDEX IF NOT EXISTS idx_cockpit_widths_cockpit_id ON cockpit_widths(cockpit_id);
-- A width can be both a hoods and a drops width of the same cockpit (Cervélo HB18 36/40, 38/42, 40/44): unique per (width, basis).
ALTER TABLE cockpit_widths DROP CONSTRAINT IF EXISTS cockpit_widths_cockpit_id_width_mm_key;
DO $$ BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'cockpit_widths_cockpit_id_width_mm_width_basis_key') THEN
        ALTER TABLE cockpit_widths ADD CONSTRAINT cockpit_widths_cockpit_id_width_mm_width_basis_key UNIQUE NULLS NOT DISTINCT (cockpit_id, width_mm, width_basis);
    END IF;
END $$;
CREATE UNIQUE INDEX IF NOT EXISTS uq_factory_reference_per_size ON factory_configurations(frame_size_id) WHERE is_reference;

-- 2. The compatibility table -----------------------------------------------------------------------------------------
ALTER TABLE frame_component_fitments ADD COLUMN IF NOT EXISTS basis VARCHAR(20) NOT NULL DEFAULT 'brand_page';

ALTER TABLE frame_component_fitments DROP CONSTRAINT IF EXISTS frame_component_fitments_status_check;
-- what ships with a size is in factory_configurations: the size-level copies go. A frame-level 'stock' row says a build's spec
-- sheet lists the part for this frame: it stays as a "fits" with the basis brand_spec.
UPDATE frame_component_fitments SET basis = 'brand_spec' WHERE frame_id IS NOT NULL AND status = 'stock';
DELETE FROM frame_component_fitments WHERE frame_size_id IS NOT NULL AND status = 'stock';
-- a frame-level 'stock' row says the brand ships or sells the part for this frame; that is a "fits"
UPDATE frame_component_fitments SET status = 'compatible' WHERE status IN ('stock', 'optional');
DELETE FROM frame_component_fitments WHERE status = 'unknown';
ALTER TABLE frame_component_fitments ADD CONSTRAINT frame_component_fitments_status_check
    CHECK (status IN ('compatible', 'incompatible'));

ALTER TABLE frame_component_fitments DROP CONSTRAINT IF EXISTS frame_component_fitments_basis_check;
ALTER TABLE frame_component_fitments ADD CONSTRAINT frame_component_fitments_basis_check
    CHECK (basis IN ('brand_page', 'brand_spec', 'spare_parts_list', 'shop', 'person'));

-- 3. A part is loaded once ---------------------------------------------------------------------------------------------
CREATE UNIQUE INDEX IF NOT EXISTS uq_stems_part       ON stems(brand_id, model, length_mm, angle_deg) NULLS NOT DISTINCT;
CREATE UNIQUE INDEX IF NOT EXISTS uq_cockpits_part    ON cockpits(brand_id, model, length_mm, angle_deg) NULLS NOT DISTINCT;
CREATE UNIQUE INDEX IF NOT EXISTS uq_handlebars_part  ON handlebars(brand_id, model, width_mm, drop_mm, reach_mm) NULLS NOT DISTINCT;
CREATE UNIQUE INDEX IF NOT EXISTS uq_seatposts_part   ON seatposts(brand_id, model, length_mm, offset_mm, diameter_mm) NULLS NOT DISTINCT;

COMMIT;
