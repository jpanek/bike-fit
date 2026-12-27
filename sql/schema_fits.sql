-- File: sql/schema_fits.sql
-- Purpose: Tables for riders and their bike fits (fitted H, S).
--
-- Safe to run on a database that already has tables: it only creates what is
-- missing and never drops or changes anything. scripts/init_db.py runs it after
-- sql/schema.sql; fit_store.ensure_tables() runs it again on demand, so an
-- existing database gets the tables without a reset.
--
-- Real rider data (names, measurements) lives only in these tables. It is
-- never put in files, tests, docs or examples.

CREATE TABLE IF NOT EXISTS riders (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(150) NOT NULL UNIQUE,
    email VARCHAR(254),                       -- optional
    notes TEXT,
    -- Room for more later (height, inseam, ...) without changing the table.
    details JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (btrim(name) <> ''),
    CHECK (jsonb_typeof(details) = 'object')
);

CREATE TABLE IF NOT EXISTS fits (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    rider_id BIGINT NOT NULL REFERENCES riders(id) ON DELETE RESTRICT,
    fit_date DATE NOT NULL,
    label VARCHAR(100),                       -- short free label, e.g. "after winter"
    source VARCHAR(100) NOT NULL DEFAULT 'Guru',

    -- Fitted H, S in millimetres from the bottom bracket centre (docs/glossary.md).
    -- Sx is positive behind the bottom bracket, as the Guru report prints it.
    hx_mm DOUBLE PRECISION NOT NULL,
    hy_mm DOUBLE PRECISION NOT NULL,
    sx_mm DOUBLE PRECISION NOT NULL,
    sy_mm DOUBLE PRECISION NOT NULL,

    notes TEXT,
    -- Anything else from the report (saddle height, setback, reach, drop,
    -- saddle thickness, clamp to nose, models, bar width, crank length ...).
    -- Not used by the calculation yet; see docs/saved-fits.md.
    details JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    archived_at TIMESTAMPTZ,                  -- set when archived: kept, but not loaded on the fit pages

    CHECK (hx_mm > 0),
    CHECK (hy_mm > 0),
    CHECK (sy_mm > 0),
    CHECK (jsonb_typeof(details) = 'object')
);

CREATE INDEX IF NOT EXISTS idx_fits_rider_id ON fits(rider_id);

-- Added after the first version: brings an existing riders table up to date.
ALTER TABLE riders ADD COLUMN IF NOT EXISTS email VARCHAR(254);
ALTER TABLE fits ADD COLUMN IF NOT EXISTS archived_at TIMESTAMPTZ;
