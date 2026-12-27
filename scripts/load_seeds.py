# File: scripts/load_seeds.py
# Purpose: Load every bike and part file in seed/ in the right order (the files can be loaded again at any time).
#
#   python scripts/load_seeds.py
#
# The order matters: a file that links parts to frames needs the frames first, and seed_part_fields.sql
# (widths, sold separately, codes, basis) goes last.

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from bikefit.db import get_connection

SEED_DIR = Path(__file__).resolve().parents[1] / "seed"
ORDER = [
    "seed_canyon_aeroad_cfr_2026.sql", "seed_canyon_endurace_cf_2026.sql", "seed_canyon_endurace_cf_slx_2026.sql",
    "seed_canyon_endurace_cfr_2026.sql", "seed_canyon_ultimate_cfr_2023.sql", "seed_estimated_cockpit_geometry.sql",
    "seed_canyon_ultimate_cfr_2026.sql", "seed_assumption_marks.sql",
    "seed_trek_madone_sl_gen8_2025.sql", "seed_van_rysel_edr_cf_2026.sql", "seed_van_rysel_rcr_f_pro_2025.sql",
    "seed_giant_tcr_advanced_pro_2027.sql", "seed_giant_variant_seatpost_2027.sql", "seed_specialized_aethos_2_2026.sql", "seed_specialized_allez_2026.sql", "seed_specialized_allez_bar_2026.sql",
    "seed_specialized_roubaix_sl8_2024.sql", "seed_specialized_tarmac_sl9_2026.sql", "seed_specialized_tarmac_bar_2026.sql", "seed_specialized_aethos_roubaix_bars_2026.sql", "seed_trek_domane_gen5_2027.sql", "seed_trek_domane_comp_riser_2027.sql",
    "seed_bianchi_oltre_2026.sql", "seed_bianchi_velomann_bar_2026.sql", "seed_bianchi_oltre_race_2026.sql", "seed_bianchi_oltre_race_bar_2026.sql", "seed_bianchi_specialissima_2027.sql", "seed_bianchi_specialissima_widths_2027.sql",
    "seed_cannondale_supersix_evo_gen5_2026.sql", "seed_cannondale_cockpits_2026.sql", "seed_cannondale_systembar_builds_2026.sql", "seed_canyon_compatibility_2026.sql", "seed_canyon_pace_cp0049_and_lengths_2026.sql",
    "seed_cervelo_caledonia_2027.sql", "seed_cervelo_r5_2027.sql", "seed_cervelo_s5_2027.sql", "seed_cervelo_soloist_2027.sql", "seed_cervelo_bar_stem_swap_2027.sql", "seed_cervelo_caledonia_hb18_2027.sql",
    "seed_cube_attain_aluminium_2026.sql", "seed_cube_attain_c62_2026.sql", "seed_cube_litening_aero_c68x_2026.sql", "seed_cube_litening_aero_post_0mm_2026.sql",
    "seed_cube_litening_air_c68x_2026.sql", "seed_giant_stems_2026.sql", "seed_giant_stems_review_2027.sql", "seed_giant_tcr_bars_2027.sql", "seed_merida_reacto_2026.sql",
    "seed_merida_scultura_2026.sql", "seed_merida_scultura_review_2026.sql", "seed_scott_addict_rc_2026.sql", "seed_scott_addict_widths_2026.sql", "seed_syncros_ic_r100_sl_2026.sql", "seed_scott_foil_rc_2026.sql", "seed_syncros_creston_widths_2026.sql",
    "seed_specialized_cockpits_and_stems_2026.sql", "seed_specialized_review_2026.sql", "seed_trek_cockpits_2026.sql", "seed_trek_blendr_plus7_2026.sql", "seed_trek_review_2026.sql", "seed_merida_cockpit_lengths_2026.sql", "seed_merida_reacto_widths_2026.sql", "seed_merida_team_sl_1p_accessory_2026.sql",
]
LAST = ["seed_fits_from_builds.sql", "seed_trek_madone_faq_2026.sql", "seed_trek_domane_gen5_faq_2026.sql", "seed_part_fields.sql", "seed_specialized_cockpit_widths_2026.sql", "seed_builds_seatposts_2026.sql", "seed_scott_syncros_posts_2026.sql", "seed_parts_review_notes_2026.sql", "seed_stock_reference_2026.sql"]


def main():
    on_disk = {p.name for p in SEED_DIR.glob("seed_*.sql")}
    missing = on_disk - set(ORDER) - set(LAST)
    if missing:
        sys.exit("Not in the load order (add them to scripts/load_seeds.py): " + ", ".join(sorted(missing)))
    with get_connection() as conn:
        for name in ORDER + LAST:
            with conn.cursor() as cur:
                cur.execute((SEED_DIR / name).read_text())
            conn.commit()
            print("loaded", name)


if __name__ == "__main__":
    main()
