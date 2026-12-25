# Order 86: Stage D in play: the three tasks arrive, and favours can be called in

- Type: code
- Maker: builder-1

- Type: code
- Specs: hub/specs/favours.md (F1, F2, F6 to F9), hub/specs/daily-tick.md (G4, G5, G8, "Existing tests that must change"), hub/specs/tasks.md (K3, K8 to K11), hub/specs/threats.md (H1, H2, H4 to H6), hub/specs/main-screen.md (part D0 under "Stage D changes")

## Goal
`Informant Network`, `Court the Garrison` and `Court the Noble Houses` arrive during a game, each with its log line, and the simulation offers the three calls that use a banked favour. Order 84 already built the constants, granting tasks, the informant count, the banks, the full-bank refusal, `has_task`, and `delay()` and `hold()` on the tribute. Do not build those again.

Another code order runs at the same time. It changes the status panel (`scenes/ui/status_panel.tscn`, `scripts/ui/status_panel.gd`, `tests/test_status_panel.gd`). Do not touch those files.

**Build, in `scripts/sim/game_state.gd`**
- Arrivals (F1, F2). An arriving task goes to the end of `tasks` with the values in F1, and then its `NEW TASK` line is logged. If `has_task` is already `true` for its id, nothing happens. Arrivals make no draws.
  - `informants`: in the threat step, after the forming line and after the response task is added.
  - `garrison`: when a threat is over. If task work ended it, after all tasks were worked and the finished ones removed, and before the threat step. If a raid struck, after the strike line and after the response task is removed. If a favour ended it, after the averted or put-down line and after the response task is removed.
  - `nobles`: straight after the paid line.
  - A riot that breaks out and a missed tribute bring nothing.
- `can_call_in_garrison()` and `call_in_garrison()` (F6), `can_call_in_tribute_delay()` and `call_in_tribute_delay()` (F7), `can_call_in_tribute_hold()` and `call_in_tribute_hold()` (F8). All return `bool`. A `can_` method changes nothing. A refused call changes nothing and logs nothing. An accepted call uses one favour, makes no draw and does not move the day on.
- The numbers in the log lines come from `Balance`, with `1 day` for one.
- Correct any comment in the file that these changes make untrue, including the list of specs and rules at the top.

**Update the existing tests that break.** Each spec lists its own, with the new values. What changes in them is arrival lines, lists of tasks, the number of choices in the task box, and the index of the response task. No draw, resource, message or Next value that a test had before changes.
- `tests/test_daily_tick.gd`: the methods marked "yes" in the table in `daily-tick.md`, "Existing tests that must change".
- `tests/test_tasks.gd`: the twelve methods listed in `tasks.md`, "What these changes touch".
- `tests/test_threats.gd`: the fifteen methods listed in `threats.md`, "Tests that break".
- `tests/test_imperial_tribute.gd`: `test_t14_judged_when_the_tick_is_complete`.
- `tests/test_random_events.gd`: `test_t7_inside_a_day`.
- `tests/test_main_screen.gd`: the seven methods of part D0 in `main-screen.md`.

**Left for later orders. Do not build these**
- Anything in `scripts/ui/`, `scripts/main.gd` or `scenes/`.
- The new balance runs in `tests/test_balance.gd`.
- In `daily-tick.md`: T30 to T35, the seven new columns of the state tables, and the additions to methods marked "no" in its table.
- In `threats.md` T23 to T31, in `tasks.md` T55, T62, T63 and T65 to T68, in `imperial-tribute.md` T21 to T28, and in `main-screen.md` T55 to T66.

The specs already hold every expected value. If a value disagrees, look for the fault in the code or the test first. Do not change an expected value or a seed to make a test pass; report the disagreement.

## Scope
Only these files:
- `scripts/sim/game_state.gd`
- `tests/test_favours.gd`
- `tests/test_daily_tick.gd`
- `tests/test_tasks.gd`
- `tests/test_threats.gd`
- `tests/test_imperial_tribute.gd`
- `tests/test_random_events.gd`
- `tests/test_main_screen.gd`

## Done when
- `tests/test_favours.gd` covers T1 to T36 of `favours.md`, with every row, whole log and Next value given there. T1, T10 to T13, T16 to T18 and T20 are there already and still pass. T2 gains the three refused calls. "Every call" and "Refused" are checked as the conventions in that spec say, including that `rng.state` does not move.
- Every method listed above as breaking passes with the values in its spec. In the four recorded scenarios A to D only the logs and the tasks at the end change: the draws, seeds, assignments and existing columns are as before.
- Every other existing test passes with its expected values unchanged. That includes `tests/test_balance.gd`, whose exact last days must not move.
- The five prototype tests keep their names.
- By reading: the arrivals and the calls make no draws; no script in `scripts/` other than `balance.gd` repeats one of the nine Stage D numbers with its meaning, in code or in a comment; the simulation refers to no scene or interface script.
- The report lists every existing test method that was changed, and names any that is not in the specs' lists.
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner counts a test that stops on a script error as passed, so search for both and say so in the report.
