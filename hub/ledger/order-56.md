# Order 56: Status panel and main screen: population, food, hungry days, and a famine message of its own

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/main-screen.md (M1, M2, M11, M13, M14, M15; parts B2 and B3 under "Stage B changes")

## Goal
The player sees the population, the food it eats and any hungry days in a row, and the game-over message says whether tribute or famine ended the game. The simulation already does all of this; only the interface is missing. Parts B2 and B3 of the spec are built together here, because the tests of B3 read the labels that B2 adds.

**Build**
- Status panel (M2): add `%PopulationLabel`, `%FoodLabel` and `%HungerLabel` below `%TributeLabel`, in that order, with "Access as Unique Name" on. Use the exact texts in M2. Only the population gets commas between thousands. The food comes from `population.food_needed()` and the limit from `Balance.HUNGRY_DAYS_LIMIT`.
- While `hungry_days` is 0, set the hunger label's text to `""` and leave it visible, so that nothing below it moves.
- Main screen (M13): choose the game-over text from `game.game_over_cause()` and from nothing else. The two texts are in the M13 table.
- Main screen (M14): when the game is over, the Low Materials alert is not shown, even if `is_low_materials_alert` answers `true`.
- Correct comments that these changes make untrue.

The spec already holds every expected value, and the simulation is merged and tested. If a value disagrees, look for the fault in the interface or the test first. Do not change an expected value or `scripts/sim/` to make a test pass; report the disagreement.

Another code order runs at the same time and creates `tests/test_balance.gd`. Do not create or change that file.

## Scope
Only these files:
- `scenes/ui/status_panel.tscn`
- `scripts/ui/status_panel.gd`
- `scripts/main.gd`
- `tests/test_status_panel.gd`
- `tests/test_main_screen.gd`

## Done when
- `tests/test_status_panel.gd` covers T11, with the new last row (Day 8, 10 days, 40 Materials), and T36: all three steps, every row, on one panel. It checks that a refresh leaves `size`, `hungry_days`, `starved`, the resources and `rng.state` unchanged.
- `tests/test_main_screen.gd` covers T38 to T44, every row, with the exact messages and logs.
- T43 is run both ways: with Play and with Single Tick.
- T35 has its last two rows (famine behind the New Game question).
- T24 checks the T36 step 1 texts. T28 and T32 check that the hunger line is empty. T33 compares all five status lines before and after each press.
- Every existing test still passes. None is deleted or weakened.
- By reading: the interface follows M1. It changes no simulation state beyond the three calls M1 allows, does not compare hungry days with the limit or Biologics with the food needed, and does not write the food needed or the limit out as numbers.
- The builder runs H1 and W1 to W8 from "Checks that need a running scene tree" with throwaway code that is not committed, and reports the result of each. No step prints an error.
- The report says that P1 to P9 and the walkthrough still need a person with a window.
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner counts a test that stops on a script error as passed, so search for both and say so in the report.
