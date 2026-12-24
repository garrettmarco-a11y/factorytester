# Order 54: The Stage B day: new starting tasks, the daily meal, famine and the climbing tribute

- Type: code
- Maker: builder-1

- Type: code
- Specs: hub/specs/daily-tick.md (G1 to G8, T1 to T23), hub/specs/imperial-tribute.md (all), hub/specs/tasks.md (K5, T3), hub/specs/resources.md (R7 to R12, T8, T13, T18, T19), hub/specs/random-events.md (T7), hub/specs/main-screen.md (only the test values named below)

## Goal
A new game plays by the Stage B rules. `Balance`, `Population`, `take_up_to` and paying tasks are already merged; this order makes `GameState` and `ImperialTribute` use them. The specs already hold every expected value. If the code and a recorded table disagree, look for the fault in the code first. Do not record a table again to make a test pass.

**Build**
- `GameState._add_starting_tasks`: the three tasks in K5 (`quota`, `harvest`, `audit`), with their numbers from `Balance`. `mining`, `patrol` and `nobles` are removed.
- `GameState.population`, and the meal as step 6 of `advance_tick`: after income, before tribute. Append the lines from `population.eat(resources, day)` to the log. If the city starved, the tick ends there, with no tribute and no event check (G4).
- `GameState.GameOverCause { NONE, TRIBUTE, FAMINE }` and `game_over_cause()`. `is_game_over()` is `true` when the cause is not `NONE`. Neither stores anything (G8).
- `ImperialTribute`: starting values, interval and growth from `Balance`. A payment sets the countdown to 10 and then raises `amount` by 10; the log line names the amount just paid. `DAYS_AFTER_PAID` is removed and `ALERT_DAYS` stays.
- Correct the comments these changes make untrue, for example that nothing changes `amount` and that only a failed tribute ends the game.

**Left for later orders. Do not build these.**
- T24 and T25 of `daily-tick.md`, and `tests/test_balance.gd`.
- Any change to `scripts/ui/`, `scripts/main.gd` or `scenes/`. The population, food and hunger lines and the famine message come later. Until then a famine shows the failed-tribute message; that is expected.
- In `main-screen.md`: T36, T38 to T44, the two new famine rows at the end of T35, the last row of T11, and every check of the population, food or hunger lines, including those inside T24, T28, T32 and T33.

## Scope
Only these files:
- `scripts/sim/game_state.gd`
- `scripts/sim/imperial_tribute.gd`
- `tests/test_daily_tick.gd`
- `tests/test_imperial_tribute.gd`
- `tests/test_tasks.gd`
- `tests/test_population.gd`
- `tests/test_resource_stockpile.gd`
- `tests/test_random_events.gd`
- `tests/test_tasks_tab.gd`
- `tests/test_main_screen.gd`

If a test in another file breaks, change only what the new rules require there, and name the file and the reason in the report.

## Done when
- A new `GameState` lists exactly `Foundry Quota`, `Hydroponics Harvest` and `Test Action: Administrative Audit`, in that order, and matches every value in the G1 table.
- `tests/test_daily_tick.gd` covers T1 to T23 of `daily-tick.md` with the values given there. Scenarios A, B and C are the new recordings, compared in every column, with the whole log, `completed_tasks` and the final `rng.state`. Their methods are named `test_t11_scenario_a`, `test_t12_scenario_b` and `test_t13_scenario_c`. No comment or message there still speaks of parity with the prototype.
- `tests/test_imperial_tribute.gd` covers T1 to T6 and T8 to T16 of `imperial-tribute.md`, with every row. T7 is checked by reading.
- `tests/test_tasks.gd`: T3 checks the three new tasks against `Balance`. The starting-list helper keeps the game's own three tasks, as the spec's "Starting-list setup" says, instead of adding copies. The five prototype tests keep their names and pass.
- `tests/test_population.gd` gains the `GameState` part of T13, and T18 of `resources.md`. `tests/test_resource_stockpile.gd` has the new T8 values. `tests/test_random_events.gd` has the new T7 values.
- `tests/test_tasks_tab.gd` has the new T17 to T22 and T29 of `main-screen.md`, and T37 uses the game's own starting tasks.
- `tests/test_main_screen.gd` has the new values of T24, T26 to T28 and T31 to T34 of `main-screen.md`, without the status lines left out above. T25, T30 and the existing rows of T35 still pass.
- No test is deleted or weakened, except where a spec says that it is replaced. The report lists every test method removed or renamed, with the spec line that allows it.
- `grep -rnE '"(mining|patrol|nobles)"|DAYS_AFTER_PAID' scripts tests` finds nothing.
- By reading: no script in `scripts/` other than `balance.gd` repeats one of the eleven `Balance` numbers with that meaning, in code or in a comment (T19 of `resources.md`). Step 1 comes before step 2, and step 4 before step 5 (G4).
- No file outside the scope is changed, apart from a test file named in the report as above.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner counts a test that stops on a script error as passed, so search for both and say so in the report.
