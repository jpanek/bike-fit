-- File: seed_assumption_marks.sql
-- Purpose: Mark the Canyon numbers that are assumed or doubted, so the Assumptions page lists them:
--   * the spacers Canyon bikes ship with: Canyon publishes only the maximum, the bike is
--     assumed to ship with that much (the value stays empty = "the maximum");
--   * the Endurace CF SLX 2XL stack: Canyon's page says 622 mm, but a third-party table gives
--     652 mm, which fits the effective stack. 622 is kept as published.
-- Run after the bike files. Safe to rerun; it only adds marks and never touches a value that
-- was changed on the Assumptions page (manufacturer_specs->'user_values').

BEGIN;

UPDATE frame_sizes fs
SET manufacturer_specs = fs.manufacturer_specs || jsonb_build_object(
    'estimated_fields', COALESCE(fs.manufacturer_specs->'estimated_fields', '{}'::jsonb) || jsonb_build_object(
        'status', 'assumption, not published by Canyon',
        'set_by', 'Juraj', 'set_on', '2026-12-24', 'method', 'the Assumptions page',
        'stock_spacer_mm', jsonb_build_object(
            'value', NULL,
            'basis', 'Canyon publishes the maximum spacer height of each size, not how much is fitted. The bike is assumed to ship with the maximum.',
            'meaning', 'Spacers under the stem or cockpit on the bike as it ships. Empty means the published maximum of each size. Only used to say what to add or remove.')))
FROM frames f JOIN brands b ON b.id = f.brand_id
WHERE fs.frame_id = f.id AND b.name = 'Canyon' AND fs.stock_spacer_mm IS NULL
  AND NOT COALESCE(fs.manufacturer_specs->'user_values' ? 'stock_spacer_mm', FALSE);

UPDATE frame_sizes fs
SET manufacturer_specs = fs.manufacturer_specs || jsonb_build_object(
    'doubted_fields', jsonb_build_object(
        'stack_mm', jsonb_build_object(
            'published', 622,
            'alternative', 652,
            'basis', 'Canyon''s live page says 622 mm. BikeInsights lists 652 mm (reach 415 mm), which fits the effective stack. 652 is likely, but it is not from Canyon.',
            'meaning', 'Frame stack: from the bottom bracket up to the top of the head tube.')))
FROM frames f JOIN brands b ON b.id = f.brand_id
WHERE fs.frame_id = f.id AND b.name = 'Canyon' AND f.model = 'Endurace CF SLX' AND fs.size = '2XL';

COMMIT;
