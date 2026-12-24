# File: bikefit/settings.py
# Purpose: The limits and tolerances of the fit calculation, in one place.
#
# Nothing here is manufacturer data. These are Juraj's working rules and they
# are expected to change, so no other file may repeat these numbers. Change a
# value here, or override it for one run with the flags of scripts/fit_match.py
# (for example: python scripts/fit_match.py --fit 3 --tolerance 15).

from dataclasses import dataclass


@dataclass(frozen=True)
class Settings:
    # Match tolerance on each axis: bicycle H may differ from fitted H by this
    # much in Hx and in Hy (Juraj, 24 Dec 2026: start at 10, may change).
    tolerance_mm: float = 10.0

    # Stem or cockpit lengths outside this range are never recommended. The
    # lengths actually allowed also have to be ones the manufacturer makes.
    stem_min_mm: float = 70.0
    stem_max_mm: float = 140.0

    # Spacers count DOWN from the manufacturer's maximum in steps of this size
    # and never go above it (Juraj, 24 Dec 2026).
    spacer_step_mm: float = 5.0
    # Default rules for missing data (Juraj, 24 Dec 2026). The values in use are kept in the
    # database (rule_defaults) and edited on the Assumptions page; these are only the starting
    # values and what the calculation uses when it is given plain data without a database.
    # Spacer information missing: this much for the most spacers allowed and/or the amount
    # the bike ships with.
    default_max_spacer_mm: float = 30.0
    # Stem or cockpit angle missing.
    default_stem_angle_deg: float = -6.0
    # Height of a separate stem missing: half the clamp plus the headset cover, from the top of
    # the frame to the middle of the stem. Never used for a one-piece cockpit.
    default_stem_clamp_mm: float = 40.0
    default_headset_cover_mm: float = 10.0
    # Seatpost setback missing: 15 mm for a normal round post, 0 mm for a brand's own aero post
    # (the post's shape comes from the data, never from its name). Minimum insertion missing:
    # only a normal round seatpost; an aero post or a seat mast then needs measuring.
    default_seatpost_setback_round_mm: float = 15.0
    default_seatpost_setback_aero_mm: float = 0.0
    default_seatpost_min_insertion_mm: float = 80.0

    # How far the saddle can be moved forward or back on its rails.
    saddle_rail_range_mm: float = 15.0

    # Effective-stack check: bicycle Hy of the stock setup is compared with
    # effective stack minus this (half of a 31.8 mm bar). An assumption, not a
    # Canyon definition. See docs/fit-methods.md.
    effective_stack_offset_mm: float = 15.9
    # Frames whose effective stack is defined differently, so the check does
    # not apply to them (matched against the frame name as shown, with its year).
    # Only the 2023 Ultimate: its sheet gives Stack+, not effective stack.
    effective_check_skip_frames: tuple = ("Canyon Ultimate CFR 2023",)


DEFAULTS = Settings()
