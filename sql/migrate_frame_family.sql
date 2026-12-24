-- File: sql/migrate_frame_family.sql
-- Purpose: Add frames.family, the model family a bike belongs to (Aeroad, Endurace,
--          Ultimate), used by the brand/model filter on the results page.
--          Additive and safe to rerun: it never drops or resets anything, and it only
--          fills family where it is still empty. Fresh databases get the column from
--          sql/schema.sql and the value from the seed files.
--
--   python seed/run_sql.py sql/migrate_frame_family.sql

BEGIN;

ALTER TABLE frames ADD COLUMN IF NOT EXISTS family VARCHAR(100);

-- Canyon models loaded so far (exact model names, not guessed from the first word).
UPDATE frames f SET family = m.family
FROM (VALUES ('Aeroad CFR', 'Aeroad'),
             ('Endurace CF', 'Endurace'),
             ('Endurace CF SLX', 'Endurace'),
             ('Endurace CFR', 'Endurace'),
             ('Ultimate CFR', 'Ultimate')) AS m(model, family),
     brands b
WHERE b.id = f.brand_id AND b.name = 'Canyon' AND f.model = m.model AND f.family IS NULL;

COMMIT;
