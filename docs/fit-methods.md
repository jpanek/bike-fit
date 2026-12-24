# How the bicycle H is calculated

Design agreed with Juraj on 24 December 2026. **Built in `bikefit/calc.py` (see [fit-calculation.md](fit-calculation.md)).** Terms are in the [glossary](glossary.md). The numbers behind it are in [calculations.md](calculations.md) and [cockpit-estimates.md](cockpit-estimates.md).

## Decision

**One method for every bike:** the bicycle Hx and Hy come from the frame's stack, reach and head tube angle, the spacers, the stem or cockpit length, and the saved angle and height of the stem or cockpit.

```
theta = 90 - head_tube_angle + angle

hx_bicycle = reach + L * cos(theta) - (spacer + height) * cos(head_tube_angle)
hy_bicycle = stack + L * sin(theta) + (spacer + height) * sin(head_tube_angle)
```

`angle` and `height` are the saved estimates: CP0048 -13 degrees and 43 mm, CP0018 -9 and 43, ST0035 stem -10 and 49 (for a separate stem the handlebar is assumed level).

Earlier drafts had a second, separate "effective method". It is gone as a method. Canyon's effective stack is now only a **check**.

## Effective-stack check

For the stock setup (maximum spacers, stock cockpit length) Canyon's effective stack should give nearly the same Hy:

```
hy_effective_check = effective stack - 15.9
```

15.9 mm is half a 31.8 mm bar: effective stack ends at the bar top (Juraj: the top of the bar and the top of the hoods are at the same height), and Guru's H is the bar centre. This is an assumption, not Canyon's definition. Effective reach goes to the hoods, so it is never compared with H.

Result at -13 degrees and 43 mm, stock setup, `hy_bicycle - hy_effective_check` (24 December 2026):

| Size | Aeroad CFR | Endurace CF SLX | Endurace CFR |
| --- | --- | --- | --- |
| 2XS | -4.1 | -3.6 | -5.6 |
| XS | -3.4 | -3.2 | -2.1 |
| S | -0.3 | -1.1 | -0.3 |
| M | +0.8 | -1.2 | +0.8 |
| L | +0.3 | -0.4 | +0.3 |
| XL | +1.0 | -1.1 | +1.0 |
| 2XL | +1.1 | (stack looks wrong) | not made |

(Endurace CF SLX has no 2XL entry that can be used: its stack of 622 mm is probably wrong, see [data.md](data.md).) From size S up the two agree within about 1 mm. The two smallest sizes differ by 2 to 6 mm. This is because the one height of 43 mm is a compromise: those sizes imply 45 to 49 mm. A check that is more than a few millimetres out means a wrong estimate or wrong data, and should be looked at.

Aeroad CFR XL, stock setup: bicycle Hx 510.9, Hy 673.1. The effective-stack check gives 672.1.

## Why Hx is stable

Hx changes by only 4 to 6 mm over the plausible range of height (25 to 55 mm) and angle (-6 to -13 degrees). Hy changes by 14 to 26 mm. The effective reach is not needed.

## Not covered

- **The 2023 Ultimate CFR's Stack+ and Reach+** are defined differently from the other bikes' effective values (probably to the clamp centre). The check does not apply to it. Its angle (-9) is fitted from its own numbers and its height (43) is borrowed from the CP0048, so it is less certain.
- **A measured clamp height** on one bike would replace the estimate and settle the offset of 15.9 mm.
- **Spacers** are assumed to be all fitted in Canyon's effective stack, at the maximum Canyon lists.
