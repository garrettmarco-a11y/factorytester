# Order 52: Tasks that pay out and repeat, with several workers, and the Tasks tab that shows them

- Type: code
- Maker: builder-1

- Type: code
- Specs: hub/specs/tasks.md (K1 to K4 and K6 to K10), and hub/specs/main-screen.md (M8)

## Goal
The simulation supports paying tasks that repeat and take several workers, and the Tasks tab shows them. The starting task list does not change yet, so a new game still has its four old tasks and plays as before.

Another code order runs at the same time and creates `scripts/sim/balance.gd`, `scripts/sim/population.gd` and `ResourceStockpile.take_up_to`. Do not create, change or use any of them.

**Build**
- `SimTask`: `assigned_subordinates: Array[String]` replaces `assigned_subordinate`, which is removed. Add `payout_type: int = -1` and `payout_amount: int = 0`, as the last two constructor arguments.
- `GameState.add_task`: the same two new last arguments, with the same defaults (K3).
- `GameState.assign_subordinate_to_task`: K7. A task that pays takes any number of subordinates; one that does not pay takes one.
- Task work: K8 to K10, with the exact log lines in K9. This includes missing workers, no turn and no draws for workers after the finishing roll, and the payout, release and reset to 0.
- `scripts/ui/tasks_tab.gd`: the `Pays:` line, and the `Assigned to:` line with every worker's name in the order assigned (M8).

**Left for a later order**
- K5 and T3: the starting tasks `quota` and `harvest`, their numbers from `Balance`, and the removal of `mining`, `patrol` and `nobles`.
- The meal, famine, the new tribute, and every new value in `daily-tick.md`.
- In `main-screen.md`, the new texts of T17 to T22 and T29, and everything in `tests/test_main_screen.gd`.

**Tests that need the new tasks now.** Tests T23 to T36 in `tasks.md` use the "starting-list setup". Until the starting list changes, write one helper that empties `tasks` and adds `quota`, `harvest` and `audit` with `add_task`, in that order. Use the names, areas and descriptions in K5, 15 required progress, and payouts of 12. Do the same for the Tasks tab test T37.

## Scope
Only these files:
- `scripts/sim/sim_task.gd`
- `scripts/sim/game_state.gd`
- `scripts/ui/tasks_tab.gd`
- `tests/test_sim_task.gd`
- `tests/test_tasks.gd`
- `tests/test_tasks_tab.gd`
- `tests/test_daily_tick.gd`: only the lines that use `assigned_subordinate`

## Done when
- `grep -rnw assigned_subordinate scripts tests scenes` finds nothing.
- The five prototype tests in `tests/test_tasks.gd` keep their names and pass as `tasks.md` describes them.
- `tests/test_tasks.gd` covers T1, T2, T4 to T21 and T23 to T38 of `tasks.md` with the values given there. T3 still checks the four old tasks, with only the field name changed.
- `tests/test_sim_task.gd` checks the defaults of the new fields and that the constructor sets them.
- `tests/test_tasks_tab.gd` covers T37 of `main-screen.md`: one, two and three workers, `Pays: 12 Materials` and `Pays: 12 Biologics`, no `Pays:` line on the audit, and an unknown id shown as it is. It also checks that a paying task that has just paid reads `0/15 (0.0%)` with no `Assigned to:` line. The tab's other tests change only the field name.
- In `tests/test_daily_tick.gd` only the field name and the shape of its value change. Every recorded number and log line is the same as before, and scenarios A, B and C pass.
- `tests/test_main_screen.gd` passes without being changed.
- Comments that say a task has one worker, or that every finished task leaves the list, are corrected in the files in scope.
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner counts a test that stops on a script error as passed, so search for both and say so in the report.
