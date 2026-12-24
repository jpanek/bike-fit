# Estimating a cockpit's angle and height

How the stem angle and height of Canyon's integrated cockpits were estimated, so the same can be done for the next bike. Canyon publishes neither. Juraj accepted the results on 24 December 2026: **CP0048: -13 degrees and 43 mm. CP0018: -9 degrees and 43 mm. ST0035 stem: -10 degrees and 49 mm**, saved by `seed/seed_estimated_cockpit_geometry.sql` and marked as estimates in `manufacturer_specs->'estimated_fields'`.

The script `tools/estimate_cockpit_geometry.py` does the fit and the heights from the database. It only reads.

## What you need

Per frame size, from the manufacturer: stack, reach, head tube angle, **effective stack and reach**, the stock cockpit or stem length, and the maximum spacer height. At least three sizes with different cockpit lengths, and the bike has to be in the database with factory configurations.

## Step 1: the angle

Look at the point Canyon's effective stack and reach describe (the hoods) relative to the top of the head tube. Turn it into the steerer's own axes: `along` (up the steerer) and `across` (forward, square to it).

```
dx = effective reach - reach          dy = effective stack - stack
along  = -dx * cos(A) + dy * sin(A)      A = head tube angle
across =  dx * sin(A) + dy * cos(A)
```

The cockpit is a rigid part fixed to the steerer. So, with cockpit length L and angle s against the line square to the steerer:

```
along  = k + L * sin(s)
across = c + L * cos(s)
```

`k` and `c` are the same on every size of one frame (clamp height, spacers, hoods position), so they drop out. The slope of `along` against L gives the angle. The script finds the s that fits all sizes best, with k and c free per frame, and reports the 1-sigma range and the largest error.

Results (24 December 2026): Aeroad CFR -12.8 degrees, Endurace CF SLX -12.7, Endurace CFR -13.1; all together -12.8 (-13.3 to -12.3), largest error 0.9 mm, which is rounding. At -6 degrees the largest error is 3 mm.

## Step 2: the height

Take the Aeroad CFR size XL at -13 degrees, stock 110 mm cockpit, 20 mm spacers:

1. Bar centre above the frame top: effective stack - 15.9 - stack = 688 - 15.9 - 606 = **66.1**
2. Rise of the cockpit: 90 - 73.5 - 13 = 3.5 degrees, so 110 * sin(3.5) = **6.7**
3. The steerer provides the rest: 66.1 - 6.7 = **59.4**, straight up
4. Along the steerer: 59.4 / sin(73.5) = **61.9**
5. Minus the spacers: 61.9 - 20 = **41.9 mm**

That is the distance from the frame's head tube top to the cockpit's centreline at the steerer, spacers not included: the headset cover plus the lower part of the clamp, not the full clamp height. Results across sizes at -13 degrees: S and up 42 to 44 mm, 2XS and XS 45 to 49. Juraj chose **43 mm**.

## Assumptions

- **-13 degrees is the same for every length** of the cockpit. (A rigid part.)
- **Effective stack ends at the top of the bar**, so the bar centre is 15.9 mm lower. If it ended at the clamp centre the height would be 16 mm more.
- **All spacers fitted:** Canyon's effective values include the maximum spacer (20 mm for the CP0048). With none fitted the height would be 20 mm less.
- Canyon measures with the stock cockpit length for each size.
- Only the sum of height, headset cover and the 15.9 mm can be found. They cannot be separated.

## How to judge the result

- **Largest error under about 1 mm** is rounding of Canyon's numbers. Over 2 mm means a wrong assumption or a data error.
- **Several bikes with the same cockpit should agree** (they did, within 0.4 degrees).
- **Look for one size that is out.** The Endurace CF SLX 2XL (stack 622) gives a nonsense height of 76 mm, so it is left out with `--exclude`.
- **Heights should agree within a few mm** across sizes. Small sizes come out 3 to 6 mm higher.
- A measured clamp height or a photo would settle the rest. Both are independent checks.

## Command

```sh
python tools/estimate_cockpit_geometry.py "Aeroad CFR" "Endurace CF SLX" "Endurace CFR" \
    --cockpit "CP0048 PACE T-Bar" --exclude "Endurace CF SLX:2XL"
python tools/estimate_cockpit_geometry.py "Aeroad CFR" --cockpit "CP0048 PACE T-Bar" --angle -13
```

## CP0018 (Ultimate CFR)

Its own Stack+ and Reach+ give **-9.0 degrees** (-9.8 to -8.2, largest error 0.9 mm), all seven sizes fitting, and Juraj chose **-9 degrees**. It is one bike only, so less certain than the CP0048. The height of 43 mm is borrowed from the CP0048, not derived: the Ultimate's Stack+ is defined differently.

## ST0035 for the Endurace CF

Saved on 24 December 2026 as **-10 degrees and 49 mm**. Estimated with the same script (stem lengths 70 to 120 mm, 18 mm maximum spacers, all seven sizes):

- **Angle -9.9 degrees** (-10.3 to -9.6), largest error 0.6 mm.
- **Height about 49 mm** (48.7 to 49.6 from size S up, 51 to 52 for 2XS and XS).
- At -6 degrees the same data give 40 to 47 mm. At -17 they give 61 to 64.

The fitted angle is not a usual stem size, and with a stem the handlebar adds its own unknowns. The result is less certain than the CP0048 one, and it is marked as an estimate in the data.

## Trek RCS Pro Blendr stem (Madone SL Gen 8)

The angle, -7 degrees, is published. The height is an **assumption by Juraj, 24 December 2026: 20 mm**. The clamp looks about 40 mm tall, and the headset bearing cover is taken as 0 mm, so the stem centre is 20 mm above the frame top. Trek's FAQ mentions a bearing cover for the RCS Pro headset, so the real height may be larger; each extra 10 mm means 10 mm fewer spacers. Correct it on the Assumptions page once measured.
