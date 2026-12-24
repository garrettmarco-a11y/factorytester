# Order 29: Simulation tests: whole days for resources, tribute and random events

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/resources.md, hub/specs/imperial-tribute.md and hub/specs/random-events.md

## Goal
The whole-tick tests that earlier orders left out, because `GameState` did not exist yet, are written and pass. This order adds tests only.

- `hub/specs/resources.md`, T8: one day with seed 1.
- `hub/specs/imperial-tribute.md`, T8 to T11: tribute over 70, 21, 51 and 14 ticks.
- `hub/specs/random-events.md`, T7: one day for each of six seeds.

Notes:
- `GameState.new(rng)` already adds the four starting tasks. Where a spec says "add no tasks", replace `tasks` with an empty list after construction, as in G3 of `hub/specs/daily-tick.md`.
- Set `rng.seed` after construction, because construction makes draws.
- In the tribute tests, set Materials to the given value before every tick.
- Copy expected values from the specs. Never adjust them to fit the code. If one disagrees with the code, compare both with `reference/grimdark_system_admin.py`, leave the simulation unchanged, and report the test, the expected value and the actual value.

Interface panels and tabs are being built at the same time in other orders. Do not touch `scenes/` or `scripts/`.

## Scope
Only these files, which already exist:
- `tests/test_resource_stockpile.gd`
- `tests/test_imperial_tribute.gd`
- `tests/test_random_events.gd`

Add test methods, and any constants and helpers they need. Existing test methods stay as they are. A comment that says these tests are missing may be corrected.

## Done when
- Each new test method or failure message names the spec test it covers.
- Resources T8 checks all three amounts and that the log is empty.
- Tribute T8 and T9 check `days_until_due` after each of the first nine ticks, that it is at least 1 after every tick, and the exact list of tribute lines at the end. T8 also checks that there are none after the sixth tick, and T9 that `amount` is still 30.
- Tribute T10 and T11 check the exact list of tribute lines and `days_until_due`. T11 checks both after 13 ticks and the tribute lines again after the 14th.
- Each of the four tribute tests runs with at least three different seeds, since the spec says the results hold for any seed.
- Random events T7 checks all six rows: the three amounts and the whole log.
- Tests run no Python, read nothing in `reference/`, and load no scene.
- No existing test method is changed or removed, and no file outside the scope is changed.
- The checks in the top-level README pass, including all existing tests, and their output is in the report.
