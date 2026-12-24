# Glossary

Terms Juraj set on 24 December 2026. Use them in the docs and, when code is written, in names too.

| Term | Meaning | Suggested code name |
| --- | --- | --- |
| **Fitted H, S** | The handlebar and saddle coordinates from the bike fit (the Guru report). They are what a bike has to reproduce. H is the bar clamp centre, S the middle of the saddle rail, both measured from the bottom bracket. | `hx_fitted`, `hy_fitted`, `sx_fitted`, `sy_fitted` |
| **Bicycle H, S** | The coordinates calculated for one bike, size and setup (spacers, stem or cockpit length, saddle height). Worked out from stack, reach, head tube angle, spacers and cockpit length plus the saved angle and height. | `hx_bicycle`, `hy_bicycle`, `sx_bicycle`, `sy_bicycle` |
| **Gap** | Bicycle minus fitted for H, fitted minus bicycle for Sx. Zero is a perfect match. | `gap_hx`, `gap_hy`, `gap_sx` |
| **Effective-stack check** | A cross-check on bicycle Hy for the stock setup: effective stack minus 15.9 mm. It is not a bicycle H, because it needs Canyon's effective stack and holds only for the stock setup. | `hy_effective_check` |
| **Estimated angle and height** | The stem or cockpit angle and height that Canyon doesn't publish, saved as estimates. See [cockpit-estimates.md](cockpit-estimates.md). | `angle_deg`, `height_mm` |

"Implied", "calculated" and "target" are no longer used for these.
