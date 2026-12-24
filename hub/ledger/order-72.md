# Order 72: Threats on the main screen: the threat and freeze lines in the status panel, and the refusal message for an injured subordinate

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/main-screen.md (M1, M2, M9 "Pressing Assign", M11, M13, M16; parts C1 and C4 under "Stage C changes"; tests T24, T33, T40, T41, T45, T46 and T49 to T54)

## Goal
The player can see the current threat, its countdown and a work freeze in the status panel, and is told when an assignment is refused because the subordinate is injured. This finishes the Stage C interface.

Already merged, to be used and not rebuilt: the whole Stage C simulation, the injury mark in the Subordinates tab (C2) and the response task in the Tasks tab (C3). Parts C1 and C4 are in one order on purpose, because the tests of C4 read the labels that C1 adds.

Another code order runs at the same time. It changes `tests/test_daily_tick.gd`, `tests/test_tasks.gd`, `tests/test_subordinate.gd` and possibly `scripts/sim/game_state.gd`. Do not touch those files.

**Build**
- `scenes/ui/status_panel.tscn`: add `%ThreatLabel` and `%FreezeLabel` below `%HungerLabel`, in that order, one line each, with unique names.
- `scripts/ui/status_panel.gd`: fill both labels as M2 says.
  - The threat line has two forms, chosen by `threat.riot_days` alone, with `1 day` for one.
  - The freeze line depends on `frozen_days` alone.
  - An empty line has the text `""` and stays visible, so that nothing below the panel moves.
  - The words for size and kind may come from `Threat.full_name()`.
- `scripts/main.gd`: after `assign_subordinate_to_task` returns `false`, if the chosen subordinate's `injured_days` is above 0, the message is `<name> is injured and cannot be assigned for <n> <unit>`, under the title `Assignment Failed`. Every other refusal keeps its present text. The call is always made first; `injured_days` is read only to choose the words.
- Correct comments these changes make untrue, including the lists of rules and tests at the top of the files.

A threat, riot, freeze or injury opens no window and does not stop the clock (M16). Add no advice or forecast to the screen.

The spec already holds every expected value. If a value disagrees, look for the fault in the code or the test first. Do not change an expected value or a seed to make a test pass; report the disagreement. If the cause is in `scripts/sim/`, report it and leave it alone.

## Scope
Only these files:
- `scenes/ui/status_panel.tscn`
- `scripts/ui/status_panel.gd`
- `scripts/main.gd`
- `tests/test_status_panel.gd`
- `tests/test_main_screen.gd`

## Done when
- `tests/test_status_panel.gd` covers T45 (every row, on one panel) and T46. Texts are compared whole, both labels are visible in every row, and a refresh changes neither the threat, nor `frozen_days`, nor `rng.state`. `test_m2_order_of_the_lines` expects the seven labels in the order of M2.
- `tests/test_main_screen.gd` covers T49 to T54 with every row, message, whole log and resource value given in the spec.
- T24, T33, T40 and T41 also check what the spec now asks of them: the empty threat and freeze lines, and in T33 that `threat`, `frozen_days` and everyone's `injured_days` do not change.
- Every other existing test passes with its expected values unchanged.
- The builder runs H1, H2, W7 and W8 from "Checks that need a running scene tree" with throwaway code that is not committed, and the report gives the result of each step.
- By reading: `scripts/main.gd` and `scripts/ui/` change the game only through the three calls in M1. `injured_days` is read only in the Subordinates tab and, in `scripts/main.gd`, after a refusal. Nothing stops the clock or opens a window because of a threat.
- The report names the rule and test that cover the roadmap line "A threat is announced in the log when it forms, and the screen shows its kind, size and days until it strikes".
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner counts a test that stops on a script error as passed, so search for both and say so in the report.
