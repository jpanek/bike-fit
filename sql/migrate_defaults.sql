-- File: sql/migrate_defaults.sql
-- Purpose: The fit limits (handlebar and saddle tolerances, stem range, spacer step) and the default rules for bikes with missing data, editable on the Assumptions page:
--          spacer information missing -> 30 mm; stem or cockpit angle missing -> -6 degrees;
--          stem clamp height missing -> 40 mm; headset cover missing -> 10 mm (separate stems only);
--          seatpost offset (setback) missing -> 15 mm for any post;
--          seatpost minimum insertion missing -> 80 mm (normal round posts only).
--          A published, measured or separately estimated value always wins over a default.
--          Additive and safe to rerun; an edited value is never overwritten.
--
--   python seed/run_sql.py sql/migrate_defaults.sql

BEGIN;

CREATE TABLE IF NOT EXISTS rule_defaults (
    key VARCHAR(50) PRIMARY KEY,
    value DOUBLE PRECISION NOT NULL,
    original DOUBLE PRECISION NOT NULL,
    status VARCHAR(10) NOT NULL DEFAULT 'estimate' CHECK (status IN ('estimate', 'measured')),
    note TEXT NOT NULL DEFAULT '',
    changed_at DATE,
    basis TEXT NOT NULL DEFAULT ''
);

-- The round and aero setback defaults became one seatpost offset: carry over a value that was
-- edited, then drop the two old rows.
INSERT INTO rule_defaults (key, value, original, status, note, changed_at, basis)
    SELECT 'seatpost_offset_mm', value, original, status, note, changed_at, basis
    FROM rule_defaults WHERE key = 'seatpost_setback_round_mm'
ON CONFLICT (key) DO NOTHING;

INSERT INTO rule_defaults (key, value, original, basis) VALUES
    ('spacer_mm', 30, 30, 'Juraj, 24 December 2026: where a bike''s spacer information is missing, assume 30 mm. It is used for the most spacers allowed and the amount the bike ships with, whichever is missing (the shipped amount never above the maximum).'),
    ('stem_angle_deg', -6, -6, 'Juraj, 24 December 2026: where a stem or cockpit angle is missing, assume -6 degrees.'),
    ('stem_clamp_mm', 40, 40, 'Juraj, 24 December 2026: where the height of a separate stem is missing, assume a clamp 40 mm tall, so 20 mm to the middle. Normal stems are nearly all about 40 mm tall: ENVE 39 to 44 mm across eight stems (road stem 41), Zipp Service Course 41 mm.'),
    ('headset_cover_mm', 10, 10, 'Juraj, 24 December 2026: where the headset cover height is missing, assume 10 mm. Covers vary: low ones are about 5 to 9 mm, FSA also sells 10 and 15 mm ones. A quick look at a few brands, not a survey.'),
    ('seatpost_offset_mm', 15, 15, 'Juraj, 24 December 2026: where the offset (setback) of a seatpost cannot be found, assume 15 mm, for round and aero posts alike. Usually 15 to 20 mm on a classic round post (full range 0 to 25 mm): Cannondale 15 mm, Specialized 20 mm, Bontrager (Trek) 20 mm, Van Rysel RCR 15 mm (BikeRadar and the makers).'),
    ('seatpost_min_insertion_mm', 80, 80, 'Juraj, 24 December 2026: where the minimum insertion of a normal round seatpost is missing, assume 80 mm (the most is then 100 mm more, as on the Canyon posts). Based on the Canyon posts in the database and typical carbon posts. Only for normal round posts.'),
    ('seatpost_length_mm', 350, 350, 'Juraj, 27 December 2026: where the length of a seatpost is not published, assume 350 mm, so the saddle height can still be checked. Not used for a seat mast.'),
    ('tol_hy_mm', 10, 10, 'Juraj, 24 December 2026: the handlebar height may be 10 mm off the fit, either way.'),
    ('tol_hx_mm', 10, 10, 'Juraj, 24 December 2026: the handlebar reach may be 10 mm off the fit, either way.'),
    ('tol_sx_mm', 15, 15, 'The saddle can move 15 mm forward or back on its rails (the rule the calculation started with).'),
    ('tol_sy_mm', 0, 0, 'Juraj, 25 December 2026: until now the seatpost had to reach the fitted saddle height exactly, within its insertion limits. This allows some mm either way; 0 keeps it strict.'),
    ('stem_min_mm', 70, 70, 'The shortest stem or cockpit recommended (the rule the calculation started with).'),
    ('stem_max_mm', 140, 140, 'The longest stem or cockpit recommended (the rule the calculation started with).'),
    ('spacer_step_mm', 5, 5, 'Spacers are tried in steps of 5 mm (Juraj, 24 December 2026).')
ON CONFLICT (key) DO NOTHING;

-- The first version of the setback rule (one setback for every post) was replaced by the two above.
DELETE FROM rule_defaults WHERE key IN ('seatpost_setback_mm', 'seatpost_setback_round_mm', 'seatpost_setback_aero_mm');

COMMIT;
