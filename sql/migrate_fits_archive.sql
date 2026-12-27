-- File: sql/migrate_fits_archive.sql
-- Purpose: Archive a fit instead of deleting it: archived_at is set when it is archived and empty
--          otherwise. Archived fits stay in the table but do not load on the fit pages.
--          Additive and safe to rerun.
--
--   python seed/run_sql.py sql/migrate_fits_archive.sql

BEGIN;
ALTER TABLE fits ADD COLUMN IF NOT EXISTS archived_at TIMESTAMPTZ;
COMMIT;
