# Order 73: The remaining Stage C simulation tests: strike-day cases, scenario D, response tasks with real threats, and injuries over whole days

- Type: code
- Maker: builder-1

- Type: code
- Specs: hub/specs/daily-tick.md (T26 to T29, with "What the builder writes" and Scenario D), hub/specs/tasks.md (T39, T42, T48, T52 to T54), hub/specs/subordinates.md (T16 to T18)

## Goal
Every test that the Stage C specs give for the simulation exists and passes. Order 70 built the rules and left these thirteen tests for a later order. No rule changes here.

Another code order runs at the same time. It changes `scenes/ui/status_panel.tscn`, `scripts/ui/status_panel.gd`, `scripts/main.gd`, `tests/test_status_panel.gd` and `tests/test_main_screen.gd`. Do not touch those files.

**Write**
- `tests/test_daily_tick.gd`:
  - T26: a response task finished on the strike day, and one short of it.
  - T27: lost food is missed the next day.
  - T28: game over with a threat open, both cases, then ten more ticks and a new game with the same generator.
  - T29: Scenario D, a full new game of 15 ticks with a riot of seven days. Copy its tables from the spec as constants and use the same helpers as scenarios A, B and C.
- `tests/test_tasks.gd`: T39, T42, T48, T52, T53 and T54, using the present response setup in which a real threat forms.
- `tests/test_subordinate.gd`: T16, T17 and T18, with the setup the spec gives for them.
- The comment at the top of each of the three files says which tests are not written yet. Correct it.

Reuse the helpers in each file. Change a helper only if a new test needs it, and without weakening an existing test.

The specs already hold every expected value. If a value disagrees, look for the fault in the test first, then in the code. If `scripts/sim/game_state.gd` breaks a written rule, fix it there with the smallest change, and report the rule, the test that showed it and the change. If the code follows the rules and the spec's value is wrong, do not change the value quietly: report the test with the value you got and the reason. Never change a seed or a balance number to make a test pass.

## Scope
Only these files:
- `tests/test_daily_tick.gd`
- `tests/test_tasks.gd`
- `tests/test_subordinate.gd`
- `scripts/sim/game_state.gd`, only to fix a fault that one of these tests shows

## Done when
- `tests/test_daily_tick.gd` covers T26 to T29 with every column, whole log and "Next" value given in the spec. T29 first checks the generator against the draws table with its own failure message, then compares every column of the state table after each tick, the whole log, the order of `completed_tasks`, and `rng.state`.
- `tests/test_tasks.gd` covers T39 for all six threats, T42, T48, T52, both rows of T53, and T54.
- `tests/test_subordinate.gd` covers T16, T17 and T18 with every row and both whole logs.
- Each of the thirteen has at least one method whose name holds its number, such as `test_t26_...`. The report lists them.
- Every existing test passes with its expected values unchanged.
- To show that the tests can fail, the builder tries each of these changes in a throwaway copy that is not committed, and the report names the tests that fail for each: the threat step placed before the meal; an injured subordinate accepted for the response task; a raid's strike leaving its workers' `current_task` set. At least one of the new tests fails for each change.
- `scripts/sim/game_state.gd` is unchanged, or the report explains the fault that was fixed as described above.
- The report lists each Stage C acceptance line in `hub/roadmap.md` that concerns the simulation, with the test methods that cover it, and names any line without one.
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner counts a test that stops on a script error as passed, so search for both and say so in the report.
