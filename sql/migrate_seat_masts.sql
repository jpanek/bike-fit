-- File: sql/migrate_seat_masts.sql
-- Purpose: Support for bikes with a seat mast (Trek Madone): the saddle is set by a
--          mast cap whose rail height range is published per size, not by a seatpost
--          pushed into the seat tube. Also separates the spacer amount the bike ships
--          with from the most spacers it allows. Additive and safe to rerun; nothing
--          is dropped or reset. Fresh databases get the same from sql/schema.sql.
--
--   python seed/run_sql.py sql/migrate_seat_masts.sql

BEGIN;

ALTER TABLE frame_sizes ADD COLUMN IF NOT EXISTS stock_spacer_mm DOUBLE PRECISION;

CREATE TABLE IF NOT EXISTS seat_masts (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    frame_size_id BIGINT NOT NULL REFERENCES frame_sizes(id) ON DELETE CASCADE,
    name VARCHAR(150) NOT NULL,
    offset_mm DOUBLE PRECISION NOT NULL DEFAULT 0,
    rail_height_min_mm DOUBLE PRECISION NOT NULL,
    rail_height_max_mm DOUBLE PRECISION NOT NULL,
    is_stock BOOLEAN NOT NULL DEFAULT FALSE,
    source_url TEXT,
    notes TEXT,
    manufacturer_specs JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE (frame_size_id, name),
    CHECK (rail_height_min_mm <= rail_height_max_mm),
    CHECK (jsonb_typeof(manufacturer_specs) = 'object')
);

COMMIT;
