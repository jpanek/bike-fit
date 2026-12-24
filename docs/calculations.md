# Calculations

How the app turns a bike fit into bikes and adjustments. The formulas come from Juraj's Google spreadsheet "Fitting calculations", read on 24 December 2026. Nothing implements them in code yet.

All lengths are in millimetres and angles in degrees.

## Reference points

Everything is measured from the centre of the bottom bracket. These definitions come from the Guru fit report and agree with the spreadsheet.

| Value | Meaning |
| --- | --- |
| Hx, Hy | Centre of the handlebar where the stem clamps it, not the hoods |
| Sx, Sy | Middle of the saddle rail, not the top of the saddle |

The report prints Sx as a positive distance behind the bottom bracket, and the formulas use it that way.

Don't mix these up with the other numbers in the report. **Saddle height** runs diagonally to the top of the saddle. **Drop** differs from the height difference between saddle top and Hy by about 15 mm in both sample reports, which suggests it is measured to the top of the bar.

## Handlebar position

This gives the **bicycle Hx, Hy** for a size and setup. The terms are in the [glossary](glossary.md).

```
theta = 90 - head_tube_angle + stem_angle

Hx = reach + stem_length * cos(theta) - (spacer + height) * cos(head_tube_angle)
Hy = stack + stem_length * sin(theta) + (spacer + height) * sin(head_tube_angle)
```

- A stem angle of -17 is roughly horizontal, and -6 points up slightly.
- An integrated cockpit uses its own length, angle and height in the same way.
- Handlebar reach and drop are not used.

**`height` is not settled.** See the open question below.

## Saddle position

```
Sx        = Sy / tan(seat_tube_angle) + setback * sin(seat_tube_angle)
extension = Sy / sin(seat_tube_angle) - seat_tube_length
```

The seatpost must be inserted between its minimum and maximum depth, so:

```
length - max_insertion <= extension <= length - min_insertion
```

The insertion check is not in the spreadsheet. It is added here because the database has the limits.

Setback is measured at a right angle to the seatpost. The formulas ignore that this also lowers the rail slightly. For a 10 mm setback, the effect is under 1 mm on Sx and about 3 mm on extension.

## Gaps

```
gap_Hx = bicycle Hx - fitted Hx
gap_Hy = bicycle Hy - fitted Hy
gap_Sx = fitted Sx - bicycle Sx
```

Zero is a perfect match. Note that the saddle gap is subtracted the other way round. There is no Sy gap, because the saddle height is set to match and then checked with `extension`.

## What can be adjusted

| Adjustment | Range |
| --- | --- |
| Spacers | Count **down** from the manufacturer's maximum in 5 mm steps (Juraj, 24 December 2026): 20, 15, 10, 5, 0 for a 20 mm maximum, and 18, 13, 8, 3 for the Endurace CF's 18 mm. The bike's maximum is the figure in Canyon's table, and the effective values assume it. If the maximum is unknown, the default rule applies: 30 mm (Juraj, 24 December 2026, editable on the Assumptions page, see [assumptions.md](assumptions.md)) |
| Saddle on its rails | 15 mm forward or back |
| Saddle height | Within the seatpost insertion limits |
| Stem or cockpit length | Lengths that are made and fit the frame |

## When a bike is out of match

For now the app does not rank bikes that match. It only decides whether a frame size is in or out. Juraj's first rules were: too many spacers, a stem under 70 mm or over 140 mm, and Hy more than 70 mm above the frame stack or below stack plus stem height.

A bike is **out of match** if any of these is true:

1. **No allowed stem or cockpit length gets close enough.** Allowed means the lengths the manufacturer makes for that frame, and never under 70 mm or over 140 mm.
2. **No allowed spacer stack gets close enough.** Spacers start at the manufacturer's maximum and come off in 5 mm steps, so a maximum that isn't a multiple of 5 gives stacks such as 18, 13, 8 and 3 mm. The maximum is the 30 mm default if the manufacturer doesn't give one. Whether 0 mm is also allowed when the maximum is 18 mm is open.
3. **The saddle height can't be reached.** The seatpost extension must stay inside the seatpost's insertion limits (see above).

"Close enough" is the gap to the fitted Hx and Hy after trying every allowed length and spacer. The tolerance starts at **10 mm on each axis**, which Juraj chose on 24 December 2026. It is a **setting, not a fixed number in the code**, because it may change later. It belongs in application settings together with the other limits: the 30 mm default for spacers, the 5 mm spacer step, the 15 mm saddle movement and the 70 to 140 mm stem range. `sql/schema.sql` already says these defaults live in the application's configuration. A band between 10 and 20 mm could be shown as "near".

### Why not a fixed 70 mm on Hy

Juraj's Hy rule approximates rules 1 and 2 together. Checking it against the database shows it is close but not exact. For a Canyon road frame with -6 degree stems, the handlebar can sit this far above the stack:

| Stem height used | Lowest (70 mm stem, fewest spacers) | Highest (140 mm stem, maximum spacers) |
| --- | --- | --- |
| 40 mm | about 51 mm | about 83 mm |
| 20 mm | about 32 mm | about 64 mm |

The Ultimate CFR is about 4 mm lower at the top, because its maximum spacer is 15 mm instead of 20 mm. These tables were worked out counting spacers up from 0. For the Endurace CF (18 mm maximum) the lowest setting is 3 mm of spacers instead of none, which raises its lowest value by about 3 mm.

- **The upper limit moves with the stem height.** At 20 mm, "70 mm above the stack" is already out of reach. At 40 mm, 83 mm is reachable.
- **One real fit is reachable above 70.** One of the two real fits (kept only in the database) sits more than 70 mm above the stack of the Aeroad size L and still matches within a few millimetres at 40 mm stem height, so a hard 70 mm limit would have thrown out the best match.
- **The lower limit is the stem height plus a little.** It is about 51 mm at 40 mm and about 32 mm at 20 mm. The extra 13 mm is the 70 mm stem pointing slightly upwards.
- **Computing the gap needs no fixed limit.** If the gap is large, the bike is out. The Hy limits are only a quick pre-filter.

### Saddle height rejects sizes too

Checking rule 3 on the two real fits, saddle height rules out sizes that the handlebar rules accept:

- **The fit with the higher saddle (a tall rider):** sizes 2XS to M of the Aeroad need more seatpost than Canyon allows. Size L and above are fine.
- **The fit with the lower saddle (a shorter rider):** Aeroad sizes XL and 2XL fail the other way. The seat tube is too long for the rider, so the seatpost would have to go in deeper than allowed.

This uses the seat tube lengths in the database, not the spreadsheet's.

### Manufacturer data used

| Frame | Maximum spacers | Stem or cockpit lengths in the database |
| --- | --- | --- |
| Aeroad CFR 2026 | 20 mm | 70 to 140 mm (CP0048) |
| Endurace CF 2026 | 18 mm | 70 to 120 mm (ST0035 stems) |
| Endurace CF SLX 2026 | 20 mm | 70 to 140 mm (CP0048) |
| Endurace CFR 2026 | 20 mm | 70 to 140 mm (CP0048) |
| Ultimate CFR 2023 | 15 mm | 80 to 120 mm (CP0018) |
| Ultimate CFR 2026 | 20 mm (assumed from the CP0048's height adjustment) | 70 to 140 mm (CP0048) |

Canyon's product page lists CP0048 lengths of 70 to 140 mm, and the database now has all of them. The database also only records the factory-fitted length for each size, so it doesn't yet say that a different length fits that frame.

## Working assumptions

These are Juraj's choices for now. **They are not Canyon figures**, and they should live in application settings, not in the seed files, which hold manufacturer data only.

| Part | Angle | Height | Set by |
| --- | --- | --- | --- |
| CP0048 PACE T-Bar (Aeroad CFR, Endurace CF SLX and CFR) | **-13 degrees** (estimate, was -6) | **43 mm** (estimate, was 40) | Juraj, 24 December 2026. How they were estimated: [cockpit-estimates.md](cockpit-estimates.md) |
| CP0018 Aerocockpit (Ultimate CFR 2023) | **-9 degrees** (estimate, was -6; fitted from its own Stack+/Reach+, -9.8 to -8.2) | **43 mm** (borrowed from the CP0048) | Juraj, 24 December 2026. Only one bike to fit, so less certain than the CP0048 |

- With -13 degrees the stock Aeroad CFR XL (110 mm cockpit, 20 mm spacers) implies a height of 41.9 mm including the headset cover, which is why 43 mm was chosen (the other sizes give 42 to 44, and 45 to 49 for 2XS and XS). With -6 it implied only 28.0 mm. Stock bicycle Hx 511.2, Hy 672.1 from the effective stack (the check value).
- The height is the distance from the top of the head tube to the cockpit's centreline at the steerer, spacers not included: the headset cover plus the lower part of the clamp, not the full clamp height.
- Juraj isn't sure which cockpit his own bike has. The CP0048 is only on the three models in the first row. The CP0018 is on the 2023 Ultimate CFR only.
- The Endurace CF's ST0035 stem: **-10 degrees and 49 mm** (estimates, Juraj, 24 December 2026), from the same method; see [cockpit-estimates.md](cockpit-estimates.md#st0035-for-the-endurace-cf).
- The derived angle of -9 to -13 degrees and height of 44 to 53 mm below are for comparison. They don't replace these values.

### Estimate for the ST0035 stem (not adopted)

The Endurace CF uses ST0035 stems, and Canyon doesn't publish the clamp height. A relative estimate, worked out on 24 December 2026 and **not used anywhere yet**:

- **Method:** fit each bike's effective stack and reach as a constant offset plus the cockpit length, then compare the Endurace CF's offset along the steerer with those of the CP0048 bikes, taking the CP0048 as 40 mm and -6 degrees.
- **Result:** the ST0035 sits about **44 to 51 mm** tall by this comparison with the Endurace CF SLX, which is the best match. Comparing with the Aeroad CFR and Endurace CFR gives 48 to 55 mm. A fair range to quote is 45 to 55 mm, centred on about 48 mm.
- **Why the SLX is the best match:** its hoods sit 3 to 4 mm from the Endurace CF's across the steerer, while the Aeroad and Endurace CFR sit 13 mm further out. Different bar shapes put the hoods in different places.
- **What it assumes:** the hoods sit in the same place relative to the clamp on both bars (at least in height), Canyon's effective values include the maximum spacer shown in its table (18 mm for the CF, 20 mm for the others, worth about 2 mm), which is Juraj's working assumption, and the CP0048 is really 40 mm. If the CP0048 height changes, this moves by the same amount.

## Open question: stem height

See also the next section, which gives a figure from Canyon's own numbers.

The spreadsheet uses a stem height of 40 mm in full. `sql/schema.sql` has a provisional factor of 0.5, which would make it 20 mm. The evidence points both ways:

- **Guru's own recommendations fit about 25 mm.** One sample report recommends two Canyon bikes with stem, spacers, stack and reach. With the head tube angles from our database, the formulas land on the target Hy at about 28 mm for one and 23 mm for the other. Guru appears to work in 5 mm spacer steps, so this is approximate.
- **A hand-measured bike may fit 40 mm.** A private sheet lists Hx and Hy for a hand-measured bike. The spreadsheet gives numbers within 1 mm of them for an Aeroad XL with a 130 mm cockpit and no spacers. This counts only if it is the same bike, and if the bar was measured to its centre. If it was measured to the top, the result is closer to 25 mm.

It matters, because it can change the recommended size and the Hy limits above. For the higher-saddle real fit (numbers kept only in the database) on an Aeroad CFR, using -6 degrees and the cockpit lengths Canyon makes (70 to 140 mm), the height decides which size fits best: at 40 mm the best setup is on size L (within about 4 mm, with the longest cockpit), and at 20 mm it is on size XL (within about 2 mm, with a 120 mm cockpit). Size L is then 9 mm off at 20 mm, and size XL 13 mm off at 40 mm.

Measuring one known bike accurately, including its stem and spacers, would settle it.

## Working out the height from Canyon's effective stack

**Never compare an effective stack or reach with H.** Canyon's effective values go to the hoods, and H is the bar clamp centre (confirmed by Juraj). They can only be used the way this section does, to work out the cockpit's own dimensions. Canyon doesn't publish the cockpit's angle or height (also confirmed, and the product pages checked on 24 December 2026 list none), so every angle and height in this document is assumed or derived.

Canyon publishes an effective stack and effective reach for every size. With the stem angle and length they should give the height of everything between the head tube and the bar clamp. For head angle A, stem angle s, length L and r = 90 - A + s, with k for the headset cover, spacers and stem height together:

```
effective stack = stack + k * sin(A) + L * sin(r)
effective reach = reach - k * cos(A) + L * cos(r)
```

Solving for k takes the stem angle and length. The spreadsheet's Hy formula already includes the `L * sin(r)` term, so it matches this model.

Results, assuming -6 degrees and the factory cockpit length for each size:

| Model | What the "effective" values measure | Result |
| --- | --- | --- |
| Ultimate CFR (the sheet calls these Stack+ and Reach+) | Probably the bar clamp centre. The reach difference matches `L * cos(s)` within 2 mm. This is an inference: Canyon's page gives no definition | k = 43 to 45 mm with the angle fixed at -6 degrees, or 49 to 57 mm if the angle is solved too. That is headset cover plus stem height, once the 15 mm spacer is taken off |
| Aeroad CFR, Endurace CF, SLX and CFR | A point about 86 mm further forward than the clamp, probably the hoods. The offset is the same for every size | Can't be solved. The height of the hoods above the clamp isn't published |

- **Canyon's definitions.** Its [geometry guide](https://www.canyon.com/en-us/blog-content/road-cycling-news/road-bike-geometry-explained/b19102022.html) says effective stack and reach are measured to the hood position, and no geometry page defines either term. A [forum thread](https://www.bikeforums.net/fitting-your-bike/1293931-canyon-stack-reach.html) says the older Stack+ and Reach+ went to the centre of the handlebar tops. The Ultimate numbers fit the forum's version. If they actually went to the hoods, they would sit about 87 mm further forward, as they do on the other models. That is why the Ultimate is treated as an exception, and the 44 to 53 mm result stands only if that reading is right.
- **What the Ultimate result says.** About 44 to 53 mm counts headset cover plus stem height. That supports the spreadsheet's 40 mm and doesn't support 20 mm. It depends on Canyon assuming the 15 mm spacer. With no spacer it would be about 15 mm more. The spreadsheet's `Spacer in mm` value is a maximum, so the default isn't published.
- **Solving for the angle as well.** Using both equations instead of assuming -6 degrees gives a stem angle of about -11 degrees (-9 to -13 by size) and headset cover plus stem height of about 53 mm (49 to 57). The reach barely depends on the angle and Canyon rounds to 1 mm, so the angle is only good to about 3 degrees, and the 53 mm moves with it. With the angle fixed at -6 degrees it is 44 mm. Either way it is far above 20 mm.
- **The 40 mm for integrated cockpits looks right.** It matches the hand measurement and the Ultimate result. Guru's 25 mm for the lower-saddle fit used different bikes and rounded spacers, so it doesn't contradict that.

Keep 40 mm for now. A published stem height or one measured bike would still settle it for the other models.

### Where does the effective stack end: bar top or clamp centre?

Juraj's idea (24 December 2026): Canyon's effective stack goes to the **top** of the handlebar, while Guru's Hy is the bar **centre** on a 31.8 mm bar. That makes the vertical offset v 15.9 mm, and the height becomes:

```
height = (effective stack - v - stack - L * sin(r)) / sin(A) - maximum spacer
```

The headset cover is included in `height`, and v is 0 if the stack goes to the clamp centre. Results for every model, averaged over sizes, with the cockpit angle at -6 degrees and at the angle fitted from the data:

| Model | -6°, v = 0 | -6°, v = 15.9 | Fitted angle, v = 0 | Fitted angle, v = 15.9 |
| --- | --- | --- | --- | --- |
| Aeroad CFR (CP0048) | 47.7 | 31.0 | 59.5 (-12.5°) | 42.8 |
| Endurace CF SLX (CP0048) | 49.5 | 32.8 | 61.6 (-13.0°) | 44.9 |
| Endurace CFR (CP0048) | 48.5 | 31.8 | 60.6 (-12.9°) | 43.9 |
| Endurace CF (ST0035) | 59.5 | 42.8 | 66.5 (-9.9°) | 49.8 |
| Ultimate CFR (CP0018) | 43.6 | 27.0 | 49.0 (-9.0°) | 32.4 |

Sizes within a model vary by 3 to 10 mm around these averages. The three CP0048 bikes agree with each other to 2 mm, which is what one shared cockpit should do.

**What can't be told apart.** The data fixes only the total of: stem height, headset cover, v, and the spacer Canyon assumes. It cannot say how that total splits between them. In particular:

- **Bar top or clamp centre or hoods.** Each of these is a different v, and they all give the same fit to the data.
- **A thinner top on an integrated cockpit.** Each millimetre taken off v adds about 1.05 mm to the height. A cockpit top that is 16 mm thick, so v is about 8 mm, gives 39 to 41 mm for the CP0048 bikes at -6 degrees.
- **The cockpit angle.** Going from -6 to the fitted -12.5 degrees adds about 12 mm. The fitted angle is only good to about 2 degrees, so the angle alone moves the height by about 4 mm.
- **The spacer.** If the effective values assumed no spacer, every height would rise by the maximum spacer.

**What leans which way.**

- **For the bar-top reading:** it puts the CP0048 height at about 31 to 33 mm at -6 degrees, close to the roughly 25 mm that Guru's recommended bikes imply and to the hand-measured reading if the bar was measured to its top. From general knowledge, not checked against Canyon: a normal stem has its clamp centre about 20 to 25 mm above its base, so the ST0035 at 43 mm fits the bar-top reading better than the 59 mm it gives with v = 0.
- **Against it, for the Ultimate only:** the Ultimate's reach sits 1 to 1.4 mm behind the clamp centre (0.7 to 1.4 mm with s fitted or -6). A bar-top reading predicts 4.6 mm in front. The scatter is 0.5 mm, so this favours the clamp centre. The Ultimate's Stack+ and Reach+ may simply be defined differently from the others.

**Effect of keeping 40 mm for the CP0048.** If the truth is the bar-top reading (about 32 mm), 40 mm puts the bar about 8 mm too high. If it is the centre reading (about 48 mm), it puts it about 8 mm too low. Either way it uses up most of the 10 mm tolerance, so 40 mm is a fair middle choice until one cockpit is measured.

**Working rule (Juraj, later the same day):** the bar top and the hoods are at the same height, so effective stack gives the bar-top height either way, and v is 15.9 mm when the bar is level. The values above for v = 15.9 therefore apply to the models that publish effective stack. Within a model the height drifts by 6 to 10 mm between sizes, which is more than rounding, and it shrinks with a steeper angle. See [fit-methods.md](fit-methods.md).

No assumption, estimate or seed file was changed because of this.

### How the formula was checked

The two equations above were tested on 24 December 2026 in three ways.

1. **The trigonometry.** The closed form was compared with a separate construction that places the head tube top, moves up the steerer by k, then along the stem with rotation matrices. Over 2,000 random frames, heads, lengths and angles, the two agree to 1e-13 mm. Moving the bar by 10 mm of spacer moves it exactly 10 mm along the steerer. Moving it by 10 mm of stem length moves it exactly 10 mm at the rise angle.
2. **Each size reproduces the next.** Take the published effective stack and reach, turn them into a distance along the steerer and a distance across it, and compare them with the cockpit length of each size. If one cockpit angle and one constant offset apply to every size, those distances should follow `along = k0 + L * sin(s)` and `across = c + L * cos(s)`. They do, for all five models (the Endurace CF SLX without its suspect 2XL). The squares of the two slopes add up to 0.97 to 1.06, where the geometry requires 1.
3. **Prediction of sizes left out.** The angle and constants were fitted on all sizes but one, and the missing size was predicted. The largest error over every model and size was **1.2 mm**, which is the rounding in Canyon's published numbers. Fitting on only three sizes and predicting the rest gave the same accuracy.

What this proves is the geometry and that Canyon's numbers are consistent across sizes. It cannot split k between headset cover, spacers and stem height, because that split is the same for every size. That part still depends on knowing what Canyon assumes.

A side result: the fitted stem angle is **-9 to -13 degrees** for all five models, not -6. The slope is good to about 2 degrees. A 100 mm cockpit sitting 5 degrees steeper lifts the bar about 9 mm less, so it is worth checking the real cockpit angle.

## Notes on the spreadsheet

- Size L uses a 145 mm cockpit. Canyon's listed lengths stop at 140 mm.
- Its Aeroad seat tube lengths are 9 mm longer than the database values (for example 531 and 522 mm for size M), which changes the seatpost extension by the same amount.
- The cockpit angle of -6 degrees and height of 40 mm have no source recorded, so they are not in the database yet.
