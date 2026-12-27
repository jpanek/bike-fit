-- File: sql/schema.sql
-- Purpose: Create the Bike Fit product catalogue and compatibility database.
--
-- This script only creates tables. It never drops anything, and it fails if the
-- tables already exist. To wipe and rebuild, use `python scripts/init_db.py --reset`.
--
-- Design notes:
--   * Component categories have separate tables (stems, handlebars, cockpits, seatposts).
--   * Manufacturer data is stored in normalized columns where useful, with the full
--     source specification preserved in manufacturer_specs (JSONB).
--   * Factory configurations describe what is supplied together.
--   * Frame/component fitments describe what can be installed. These are separate.
--   * Fitment relationships use typed foreign keys; there are no polymorphic IDs.
--   * Fit coordinates and gaps are calculated by the application, not stored here.

-- -----------------------------------------------------------------------------
-- Brands / manufacturers
-- -----------------------------------------------------------------------------

CREATE TABLE brands (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    website_url TEXT,
    manufacturer_specs JSONB NOT NULL DEFAULT '{}'::jsonb,
    source_url TEXT,
    source_updated_at TIMESTAMPTZ,
    last_verified_at TIMESTAMPTZ,
    verified BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (jsonb_typeof(manufacturer_specs) = 'object')
);


-- -----------------------------------------------------------------------------
-- Frames and frame sizes
-- A frame is a model/year; frame_sizes stores size-specific geometry.
-- -----------------------------------------------------------------------------

CREATE TABLE frames (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    brand_id BIGINT NOT NULL REFERENCES brands(id) ON DELETE RESTRICT,
    model VARCHAR(150) NOT NULL,
    model_year SMALLINT NOT NULL,
    family VARCHAR(100),          -- model family for the results filter: Aeroad, Endurace, Ultimate
    category VARCHAR(10) NOT NULL,
    type VARCHAR(50) NOT NULL,
    source_url TEXT,
    source_updated_at TIMESTAMPTZ,
    last_verified_at TIMESTAMPTZ,
    verified BOOLEAN NOT NULL DEFAULT FALSE,
    manufacturer_specs JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE (brand_id, model, model_year),

    CHECK (model_year BETWEEN 1900 AND 2200),
    CHECK (category IN ('road', 'gravel', 'mtb', 'tt')),
    CHECK (jsonb_typeof(manufacturer_specs) = 'object')
);

CREATE TABLE frame_sizes (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    frame_id BIGINT NOT NULL REFERENCES frames(id) ON DELETE CASCADE,
    size VARCHAR(30) NOT NULL,

    -- Core frame geometry (millimetres / degrees)
    stack_mm DOUBLE PRECISION,
    reach_mm DOUBLE PRECISION,
    head_tube_angle_deg DOUBLE PRECISION,
    head_tube_length_mm DOUBLE PRECISION,
    seat_tube_angle_deg DOUBLE PRECISION,
    seat_tube_length_mm DOUBLE PRECISION,

    -- Additional published geometry
    effective_stack_mm DOUBLE PRECISION,
    effective_reach_mm DOUBLE PRECISION,
    effective_top_tube_mm DOUBLE PRECISION,
    wheelbase_mm DOUBLE PRECISION,
    chainstay_length_mm DOUBLE PRECISION,
    bottom_bracket_drop_mm DOUBLE PRECISION,

    -- Manufacturer-published maximum spacer height, when available.
    -- NULL means the manufacturer limit is unknown; application logic should
    -- then apply the default rule (rule_defaults: 30 mm).
    max_spacer_height_mm DOUBLE PRECISION,
    -- Spacers the bike ships with, when that is not the maximum. NULL means the maximum.
    stock_spacer_mm DOUBLE PRECISION,

    source_url TEXT,
    source_updated_at TIMESTAMPTZ,
    last_verified_at TIMESTAMPTZ,
    verified BOOLEAN NOT NULL DEFAULT FALSE,
    manufacturer_specs JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE (frame_id, size),
    CHECK (stack_mm IS NULL OR stack_mm >= 0),
    CHECK (reach_mm IS NULL OR reach_mm >= 0),
    CHECK (head_tube_angle_deg IS NULL OR head_tube_angle_deg BETWEEN 0 AND 90),
    CHECK (head_tube_length_mm IS NULL OR head_tube_length_mm >= 0),
    CHECK (seat_tube_angle_deg IS NULL OR seat_tube_angle_deg BETWEEN 0 AND 90),
    CHECK (seat_tube_length_mm IS NULL OR seat_tube_length_mm >= 0),
    CHECK (effective_stack_mm IS NULL OR effective_stack_mm >= 0),
    CHECK (effective_reach_mm IS NULL OR effective_reach_mm >= 0),
    CHECK (effective_top_tube_mm IS NULL OR effective_top_tube_mm >= 0),
    CHECK (wheelbase_mm IS NULL OR wheelbase_mm >= 0),
    CHECK (chainstay_length_mm IS NULL OR chainstay_length_mm >= 0),
    CHECK (bottom_bracket_drop_mm IS NULL OR bottom_bracket_drop_mm >= 0),
    CHECK (max_spacer_height_mm IS NULL OR max_spacer_height_mm >= 0),
    CHECK (jsonb_typeof(manufacturer_specs) = 'object')
);

-- A seat mast (Trek Madone): the saddle height is set by a mast cap, and the maker
-- publishes the saddle rail height range of each cap for each size. The height is
-- along the seat tube line from the bottom bracket (checked: the minimum grows by exactly
-- the seat tube length from size to size). One row per cap and size.
CREATE TABLE seat_masts (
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

CREATE INDEX idx_frames_brand_id ON frames(brand_id);
CREATE INDEX idx_frame_sizes_frame_id ON frame_sizes(frame_id);


-- -----------------------------------------------------------------------------
-- Components
-- Each component category has its own table, as requested.
-- All dimensional fields are in millimetres unless the name says degrees.
-- -----------------------------------------------------------------------------

CREATE TABLE stems (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    brand_id BIGINT REFERENCES brands(id) ON DELETE RESTRICT,
    model VARCHAR(150) NOT NULL,
    part_code VARCHAR(30),                 -- the brand's own code (CP0048, SP0095, HB18); empty when the brand has none
    sold_separately BOOLEAN,               -- TRUE: the brand sells it on its own; empty: not known
    length_mm DOUBLE PRECISION,
    angle_deg DOUBLE PRECISION,
    height_mm DOUBLE PRECISION,

    -- Product-specific factor for how stem height contributes to the vertical
    -- calculation. Default is provisional (0.5); the current Excel formula
    -- uses height_mm directly and does not yet apply this factor.
    height_factor DOUBLE PRECISION NOT NULL DEFAULT 0.5,

    source_url TEXT,
    source_updated_at TIMESTAMPTZ,
    last_verified_at TIMESTAMPTZ,
    verified BOOLEAN NOT NULL DEFAULT FALSE,
    manufacturer_specs JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (length_mm IS NULL OR length_mm >= 0),
    CHECK (height_mm IS NULL OR height_mm >= 0),
    CHECK (height_factor >= 0),
    CHECK (jsonb_typeof(manufacturer_specs) = 'object')
);

CREATE TABLE handlebars (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    brand_id BIGINT REFERENCES brands(id) ON DELETE RESTRICT,
    model VARCHAR(150) NOT NULL,
    part_code VARCHAR(30),                 -- the brand's own code (CP0048, SP0095, HB18); empty when the brand has none
    sold_separately BOOLEAN,               -- TRUE: the brand sells it on its own; empty: not known
    width_mm DOUBLE PRECISION,
    drop_mm DOUBLE PRECISION,
    reach_mm DOUBLE PRECISION,
    clamp_diameter_mm DOUBLE PRECISION,
    flare_deg DOUBLE PRECISION,
    rise_mm DOUBLE PRECISION,

    source_url TEXT,
    source_updated_at TIMESTAMPTZ,
    last_verified_at TIMESTAMPTZ,
    verified BOOLEAN NOT NULL DEFAULT FALSE,
    manufacturer_specs JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (width_mm IS NULL OR width_mm >= 0),
    CHECK (drop_mm IS NULL OR drop_mm >= 0),
    CHECK (reach_mm IS NULL OR reach_mm >= 0),
    CHECK (clamp_diameter_mm IS NULL OR clamp_diameter_mm > 0),
    CHECK (rise_mm IS NULL OR rise_mm >= 0),
    CHECK (jsonb_typeof(manufacturer_specs) = 'object')
);

CREATE TABLE cockpits (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    brand_id BIGINT REFERENCES brands(id) ON DELETE RESTRICT,
    model VARCHAR(150) NOT NULL,
    part_code VARCHAR(30),                 -- the brand's own code (CP0048, SP0095, HB18); empty when the brand has none
    sold_separately BOOLEAN,               -- TRUE: the brand sells it on its own; empty: not known
    length_mm DOUBLE PRECISION,
    angle_deg DOUBLE PRECISION,
    height_mm DOUBLE PRECISION,

    -- Same provisional treatment as stems: current Excel calculations use
    -- height_mm directly; this factor is retained for product-specific rules.
    height_factor DOUBLE PRECISION NOT NULL DEFAULT 0.5,

    -- Adjustable-width cockpits: the published range. NULL when the cockpit is
    -- not adjustable or the manufacturer does not publish the limits.
    width_min_mm DOUBLE PRECISION,
    width_max_mm DOUBLE PRECISION,

    drop_mm DOUBLE PRECISION,
    reach_mm DOUBLE PRECISION,
    clamp_diameter_mm DOUBLE PRECISION,
    flare_deg DOUBLE PRECISION,
    rise_mm DOUBLE PRECISION,

    source_url TEXT,
    source_updated_at TIMESTAMPTZ,
    last_verified_at TIMESTAMPTZ,
    verified BOOLEAN NOT NULL DEFAULT FALSE,
    manufacturer_specs JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (width_min_mm IS NULL OR width_min_mm >= 0),
    CHECK (width_max_mm IS NULL OR width_max_mm >= 0),
    CHECK (width_min_mm IS NULL OR width_max_mm IS NULL OR width_min_mm <= width_max_mm),
    CHECK (length_mm IS NULL OR length_mm >= 0),
    CHECK (height_mm IS NULL OR height_mm >= 0),
    CHECK (height_factor >= 0),
    CHECK (drop_mm IS NULL OR drop_mm >= 0),
    CHECK (reach_mm IS NULL OR reach_mm >= 0),
    CHECK (clamp_diameter_mm IS NULL OR clamp_diameter_mm > 0),
    CHECK (rise_mm IS NULL OR rise_mm >= 0),
    CHECK (jsonb_typeof(manufacturer_specs) = 'object')
);

-- Every orderable width of a cockpit (one row per length is in cockpits; its widths are here).
-- width_basis says what the number measures, only where the source says: drops or hoods (centre to centre).
CREATE TABLE cockpit_widths (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    cockpit_id BIGINT NOT NULL REFERENCES cockpits(id) ON DELETE CASCADE,
    width_mm DOUBLE PRECISION NOT NULL CHECK (width_mm > 0),
    width_basis VARCHAR(20),
    source_url TEXT,
    UNIQUE NULLS NOT DISTINCT (cockpit_id, width_mm, width_basis),
    CHECK (width_basis IS NULL OR width_basis IN ('drops', 'hoods'))
);
CREATE INDEX idx_cockpit_widths_cockpit_id ON cockpit_widths(cockpit_id);

CREATE TABLE seatposts (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    brand_id BIGINT REFERENCES brands(id) ON DELETE RESTRICT,
    model VARCHAR(150) NOT NULL,
    part_code VARCHAR(30),                 -- the brand's own code (CP0048, SP0095, HB18); empty when the brand has none
    sold_separately BOOLEAN,               -- TRUE: the brand sells it on its own; empty: not known
    offset_mm DOUBLE PRECISION,
    length_mm DOUBLE PRECISION,
    max_extension_mm DOUBLE PRECISION,
    diameter_mm DOUBLE PRECISION,
    min_insertion_mm DOUBLE PRECISION,
    max_insertion_mm DOUBLE PRECISION,

    source_url TEXT,
    source_updated_at TIMESTAMPTZ,
    last_verified_at TIMESTAMPTZ,
    verified BOOLEAN NOT NULL DEFAULT FALSE,
    manufacturer_specs JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (length_mm IS NULL OR length_mm >= 0),
    CHECK (max_extension_mm IS NULL OR max_extension_mm >= 0),
    CHECK (diameter_mm IS NULL OR diameter_mm > 0),
    CHECK (min_insertion_mm IS NULL OR min_insertion_mm >= 0),
    CHECK (max_insertion_mm IS NULL OR max_insertion_mm >= 0),
    CHECK (jsonb_typeof(manufacturer_specs) = 'object')
);

CREATE INDEX idx_stems_brand_id ON stems(brand_id);
CREATE INDEX idx_handlebars_brand_id ON handlebars(brand_id);
CREATE INDEX idx_cockpits_brand_id ON cockpits(brand_id);
CREATE INDEX idx_seatposts_brand_id ON seatposts(brand_id);

-- A part is loaded once. What tells two parts of one model apart differs by table (stems and cockpits: length and angle;
-- bars: width, drop, reach; posts: length, offset, diameter). NULLS NOT DISTINCT: an empty value cannot let a duplicate in.
CREATE UNIQUE INDEX uq_stems_part      ON stems(brand_id, model, length_mm, angle_deg) NULLS NOT DISTINCT;
CREATE UNIQUE INDEX uq_cockpits_part   ON cockpits(brand_id, model, length_mm, angle_deg) NULLS NOT DISTINCT;
CREATE UNIQUE INDEX uq_handlebars_part ON handlebars(brand_id, model, width_mm, drop_mm, reach_mm) NULLS NOT DISTINCT;
CREATE UNIQUE INDEX uq_seatposts_part  ON seatposts(brand_id, model, length_mm, offset_mm, diameter_mm) NULLS NOT DISTINCT;


-- -----------------------------------------------------------------------------
-- Factory configurations
-- One frame size can have multiple configurations (e.g. different build levels).
-- A front end is either an integrated cockpit OR separate stem/handlebar parts.
-- Separate component fields may be incomplete when manufacturer data is incomplete.
-- The seatpost is independent.
-- -----------------------------------------------------------------------------

CREATE TABLE factory_configurations (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    frame_size_id BIGINT NOT NULL REFERENCES frame_sizes(id) ON DELETE CASCADE,
    configuration_name VARCHAR(150) NOT NULL,
    configuration_code VARCHAR(100),

    stem_id BIGINT REFERENCES stems(id) ON DELETE RESTRICT,
    handlebar_id BIGINT REFERENCES handlebars(id) ON DELETE RESTRICT,
    cockpit_id BIGINT REFERENCES cockpits(id) ON DELETE RESTRICT,
    seatpost_id BIGINT REFERENCES seatposts(id) ON DELETE RESTRICT,

    -- The cockpit width that ships with this size (a cockpit's other widths are in cockpit_widths).
    cockpit_width_mm DOUBLE PRECISION,
    -- Several builds of a frame can ship with different parts. The build used as the bike's stock setup is the one marked
    -- here, else the first one loaded (lowest id). At most one per size.
    is_reference BOOLEAN NOT NULL DEFAULT FALSE,

    notes TEXT,
    source_url TEXT,
    source_updated_at TIMESTAMPTZ,
    last_verified_at TIMESTAMPTZ,
    verified BOOLEAN NOT NULL DEFAULT FALSE,
    manufacturer_specs JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE (frame_size_id, configuration_name),

    -- Do not mix an integrated cockpit with separate stem/handlebar parts.
    CHECK (
        cockpit_id IS NULL
        OR (stem_id IS NULL AND handlebar_id IS NULL)
    ),
    CHECK (jsonb_typeof(manufacturer_specs) = 'object')
);

CREATE INDEX idx_factory_configurations_frame_size_id
    ON factory_configurations(frame_size_id);
CREATE UNIQUE INDEX uq_factory_reference_per_size ON factory_configurations(frame_size_id) WHERE is_reference;


-- -----------------------------------------------------------------------------
-- Frame/component fitments
-- Records whether a component can be installed on a frame model or exact size. An answer for a size beats one for the
-- whole frame model, in the matching and on the Compatibility page alike.
-- A row refers to exactly one frame scope and exactly one component type.
-- -----------------------------------------------------------------------------

CREATE TABLE frame_component_fitments (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    -- Exactly one of these must be populated:
    frame_id BIGINT REFERENCES frames(id) ON DELETE CASCADE,
    frame_size_id BIGINT REFERENCES frame_sizes(id) ON DELETE CASCADE,

    -- Exactly one typed component reference must be populated:
    stem_id BIGINT REFERENCES stems(id) ON DELETE RESTRICT,
    handlebar_id BIGINT REFERENCES handlebars(id) ON DELETE RESTRICT,
    cockpit_id BIGINT REFERENCES cockpits(id) ON DELETE RESTRICT,
    seatpost_id BIGINT REFERENCES seatposts(id) ON DELETE RESTRICT,

    -- compatible = the brand's source says it fits; incompatible = it says it does not (or the steerer or post shape rules it
    -- out). No row = not known. What ships with a size is NOT here: it is in factory_configurations (one place for that fact).
    status VARCHAR(20) NOT NULL CHECK (status IN ('compatible', 'incompatible')),
    -- How we know. brand_page: the brand's page for the part or the bike; brand_spec: a build's spec sheet says it ships on the
    -- frame; spare_parts_list: the brand's spare parts list; shop: a shop's page quoting the brand; person: someone's own word.
    basis VARCHAR(20) NOT NULL DEFAULT 'brand_page' CHECK (basis IN ('brand_page', 'brand_spec', 'spare_parts_list', 'shop', 'person')),
    notes TEXT,
    source_url TEXT,
    source_updated_at TIMESTAMPTZ,
    last_verified_at TIMESTAMPTZ,
    verified BOOLEAN NOT NULL DEFAULT FALSE,
    manufacturer_specs JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (num_nonnulls(frame_id, frame_size_id) = 1),
    CHECK (num_nonnulls(stem_id, handlebar_id, cockpit_id, seatpost_id) = 1),
    CHECK (jsonb_typeof(manufacturer_specs) = 'object')
);

CREATE INDEX idx_fitments_frame_id ON frame_component_fitments(frame_id);
CREATE INDEX idx_fitments_frame_size_id ON frame_component_fitments(frame_size_id);
CREATE INDEX idx_fitments_stem_id ON frame_component_fitments(stem_id);
CREATE INDEX idx_fitments_handlebar_id ON frame_component_fitments(handlebar_id);
CREATE INDEX idx_fitments_cockpit_id ON frame_component_fitments(cockpit_id);
CREATE INDEX idx_fitments_seatpost_id ON frame_component_fitments(seatpost_id);

-- Prevent duplicate model-level and size-level records for the same pairing.
CREATE UNIQUE INDEX uq_fitment_frame_stem
    ON frame_component_fitments(frame_id, stem_id)
    WHERE frame_id IS NOT NULL AND stem_id IS NOT NULL;
CREATE UNIQUE INDEX uq_fitment_frame_handlebar
    ON frame_component_fitments(frame_id, handlebar_id)
    WHERE frame_id IS NOT NULL AND handlebar_id IS NOT NULL;
CREATE UNIQUE INDEX uq_fitment_frame_cockpit
    ON frame_component_fitments(frame_id, cockpit_id)
    WHERE frame_id IS NOT NULL AND cockpit_id IS NOT NULL;
CREATE UNIQUE INDEX uq_fitment_frame_seatpost
    ON frame_component_fitments(frame_id, seatpost_id)
    WHERE frame_id IS NOT NULL AND seatpost_id IS NOT NULL;

CREATE UNIQUE INDEX uq_fitment_size_stem
    ON frame_component_fitments(frame_size_id, stem_id)
    WHERE frame_size_id IS NOT NULL AND stem_id IS NOT NULL;
CREATE UNIQUE INDEX uq_fitment_size_handlebar
    ON frame_component_fitments(frame_size_id, handlebar_id)
    WHERE frame_size_id IS NOT NULL AND handlebar_id IS NOT NULL;
CREATE UNIQUE INDEX uq_fitment_size_cockpit
    ON frame_component_fitments(frame_size_id, cockpit_id)
    WHERE frame_size_id IS NOT NULL AND cockpit_id IS NOT NULL;
CREATE UNIQUE INDEX uq_fitment_size_seatpost
    ON frame_component_fitments(frame_size_id, seatpost_id)
    WHERE frame_size_id IS NOT NULL AND seatpost_id IS NOT NULL;


-- -----------------------------------------------------------------------------
-- Application calculation rules (not frame/component specifications)
-- These defaults can initially live in application configuration:
--   * If frame_sizes.max_spacer_height_mm is NULL, use the default rule (rule_defaults: 30 mm).
--   * Spacer heights are tested in 5 mm increments.
--   * Saddle fore/aft rail adjustment is tested over +/- 15 mm.
-- They are deliberately not mixed into manufacturer_specs or component records.
-- -----------------------------------------------------------------------------


-- -----------------------------------------------------------------------------
-- Default rules for missing data (editable on the Assumptions page)
-- -----------------------------------------------------------------------------

CREATE TABLE rule_defaults (
    key VARCHAR(50) PRIMARY KEY,
    value DOUBLE PRECISION NOT NULL,
    original DOUBLE PRECISION NOT NULL,
    status VARCHAR(10) NOT NULL DEFAULT 'estimate' CHECK (status IN ('estimate', 'measured')),
    note TEXT NOT NULL DEFAULT '',
    changed_at DATE,
    basis TEXT NOT NULL DEFAULT ''
);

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
    ('spacer_step_mm', 5, 5, 'Spacers are tried in steps of 5 mm (Juraj, 24 December 2026).');
