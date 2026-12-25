# Purpose and scope

Based on Juraj's answers from 24 December 2026.

## The problem

A bike fit gives the fitted position in coordinates (fitted H and S, see the [glossary](glossary.md)), but not the bike that achieves it. Even a well-chosen new bike is never exact to the millimetre: saddle height, the spacers under the stem and the stem length usually need adjusting. The app works out both the bike and the adjustments.

## Who it is for

Only Juraj for now. Other users come later and should not shape the first version.

## How it is meant to work

1. Juraj enters the numbers from the fit (the Guru report). They are **stored in the app's database**, together with who the fit was for. Real rider data lives only in the database, never in files or the repository. See [saved-fits.md](saved-fits.md).
2. The app shows **which frames match the fit** and, for each one, **the adjustments needed** to the bike as it ships. For example: remove 10 mm of spacers, change the cockpit from 110 to 130 mm, move the saddle 12 mm back on its rails, or "no change".
3. When the rails can't cover the saddle gap, the app says what seatpost setback would, and whether the database has a seatpost with that setback that fits the frame. If it doesn't, the bike stays out of match with the needed setback given as the reason. Limits are not loosened to add matches.

The calculation, the saved fits and the adjustments are already built as reusable functions with a terminal tool on top ([fit-calculation.md](fit-calculation.md)). The web page comes later and will show the same results.

## Input

The result of a bike fit, usually two points:

- **H (x, y)**: the handlebar position
- **S (x, y)**: the saddle position

The app does not work out a position from body measurements. The fit has already done that.

## Output

- Recommended road frames, each in a specific size, matched or out of match with the reason
- For each match, the adjustments from the bike as it ships (the stock setup is the factory cockpit or stem length with the maximum spacers, and the saddle in the middle of its rails): spacers, cockpit or stem length, saddle position on the rails, a different seatpost if one is needed, and the saddle height to set. Both the data and plain wording are available

## Scope

| First version | Later |
| --- | --- |
| Find the best bike for a position, with the adjustments it needs | Work out adjustments for a bike the rider already owns |
| Road bikes | Gravel, MTB and TT (the database already accepts these categories) |
| Manufacturer data | Other data sources |
| One user | User accounts |

Both jobs in the first row use the same calculation: given a frame, size and parts, which adjustments reach H and S? Choosing a bike runs it across every bike in the database.

## Calculation

The formulas, reference points and adjustment limits are in [calculations.md](calculations.md).

An earlier design note in the spreadsheet planned manual comparison first and no automatic optimisation. The later answers above ask for recommended frames and sizes, so this page follows those.

Before relying on recommendations, the calculation should reproduce a known, measured bike.

## Match rules

A frame size is either in or out of match. On the fit page the sizes out of match are listed in a folded section under the matches, each with what stops it (bar too low by so many mm with the most spacers, reach too short with the longest stem, saddle out of range) drawn with the same bars as the changes of a match. The brand and model filter covers both lists. A size that cannot be judged yet because a number is missing (a cockpit height, a seatpost minimum insertion) is shown apart, under 'Can't be checked yet', with a link to Manual inputs. Bikes that match are not ranked yet. The rules are in [calculations.md](calculations.md#when-a-bike-is-out-of-match): stem length 70 to 140 mm, spacers counted down from the manufacturer's maximum in 5 mm steps, a tolerance of 10 mm per axis, and a reachable saddle height. The tolerance and the other limits are settings that can be changed, not fixed values in the code.

## Still open

- **Stem height.** How much of it to count. It can change the recommended size and where the Hy limits fall.
- **Ranking.** Left for later. For now matching bikes are not ordered.
