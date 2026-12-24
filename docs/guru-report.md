# Guru fit report

What the PDF from the Guru bike fitting machine contains, so nobody has to open the samples again. It was written from two reports in Juraj's Drive folder, one from April 2026 and one from December 2026. Two samples can't show what is **always** there, so every row says which sample it appears in. Riders' names and other personal details are left out on purpose.

All lengths are in millimetres. The coordinates are measured from the centre of the bottom bracket. Reference points are in [calculations.md](calculations.md).

## Pages

| Page | April | December |
| --- | --- | --- |
| Cover: rider name, date, shop name | yes | yes |
| Fit data and captured position | yes | yes |
| Recommended bike, one page per bike, with a stem, spacer and frame diagram | **no** | yes, 4 pages |
| Measurement instructions, 2 pages, the same text in both | yes | yes |

The reports run to 4 pages (April) and 8 pages (December).

## Header on every page after the cover

Fit name (a short label), date of fit, fit operator, bike type ("Road" in both) and store name. None of these affect the calculation.

## Fit data page

| Field | Unit | How it is measured | Seen in |
| --- | --- | --- | --- |
| Saddle height over bottom bracket | mm | Top of the saddle in the middle, diagonally to the bottom bracket centre | both |
| Saddle setback | mm | Nose of the saddle horizontally to the vertical laser line through the bottom bracket | both |
| Reach from saddle to bars | mm | Nose of the saddle to the middle of the handlebar | both |
| Drop from saddle to bars | mm | Defined as top of the saddle minus middle of the handlebar, both above the laser line. See below | both |
| **SX** | mm | Middle of the saddle rail to the vertical laser line | both |
| **SY** | mm | Middle of the saddle rail to the horizontal laser line | both |
| **HX** | mm | Middle of the handlebar to the vertical laser line | both |
| **HY** | mm | Middle of the handlebar to the horizontal laser line | both |
| Saddle model | text | Name and a picture | both |
| Saddle thickness | mm | Saddle top to the rails | both |
| Saddle clamp to nose | mm | Middle of the rail clamp to the nose of the saddle | both |
| Handlebar model | text | Name and a picture | both |
| Bar width | mm | Entered by the operator | both |
| Crank length | mm | Entered by the operator | both |
| Notes | text | Free text, sometimes about the saddle | both |
| Captured position | picture | A box for a photo, empty in the December sample | both |

SX, SY, HX and HY are the four numbers the app needs. They appear again on the X/Y diagram on the same page. The report gives SX as a positive number behind the bottom bracket.

### How the numbers relate

Checked against both samples, to 1 mm unless noted:

- **Setback = SX minus saddle clamp to nose.** (worked through on both samples; the numbers are not kept in the repository)
- **Saddle height** is the straight-line distance from the bottom bracket to the point SX behind it and SY plus saddle thickness above it.
- **Reach** is the straight-line distance from the saddle nose (setback behind the bottom bracket) to the bar centre (HX in front of it, HY above it, with the nose at saddle-top height). It matches to within 1 mm.
- **Drop is 15 mm less than the definition says.** Saddle top (SY plus thickness) minus HY comes out 15 mm above the printed drop in both samples. That is about the radius of the bar, so the drop may be measured to the top of the bar rather than the centre. That is unconfirmed.

## Recommended bike pages (December sample only)

One page per bike. Each has a free-text bike name with the size, and:

| Field | Unit |
| --- | --- |
| Stem length | mm |
| Stem angle | degrees, negative like -6 or -17 |
| Spacers | mm |
| Frame reach | mm |
| Frame stack | mm |

Guru picks the bikes from its own list, and the sample pages cover several makes. It uses conventional stems with its own stem angles and spacer stacks, and does not use Canyon's integrated cockpit. The page layout is documented here; the specific bikes and values of the December sample are left out because they belong to one rider's fit. The frame reach and stack on the Canyon pages match the database exactly. They are the plain stack and reach, not the effective values.

The page for a bike doesn't print Hx and Hy, the head tube angle, or the seat tube angle.

## Measurement instruction pages

Both samples carry the same text: SY, SX, HX and HY are the saddle and handlebar coordinates of the final position, measured to the centre of the bottom bracket, using a horizontal and a vertical laser line.

## Related sheet: "Bike fit 04-2026"

This is a Google Sheet in the same Drive folder. It lists the April fit next to a bike measured by hand (the numbers are only in that sheet, not in this repository). It is a starting point for the "adjust an existing bike" job, and it is the source of the 40 mm stem height check in calculations.md.

## What isn't in the report

There is no frame model, head tube angle, seat tube angle, stem height, seatpost or cockpit data for the bike the rider has now. The report gives the target position and four suggested bikes, nothing more. Anything about the current bike has to be entered separately.
