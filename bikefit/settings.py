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
    # Used when a frame size has no published maximum spacer height.
    default_max_spacer_mm: float = 35.0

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
