# Order 68: Response tasks: shared by several workers, taking busy subordinates, and untouched by a work freeze

- Type: code
- Maker: builder-1

- Type: code
- Specs: hub/specs/tasks.md (K1 to K4, K7, K8, K10, K11), hub/specs/main-screen.md (M8, M9 except the messages; part C3 under "Stage C changes")

## Goal
The simulation supports a response task and a work freeze, and the Tasks tab copes with a response task that comes and goes. Nothing in the game adds a response task or sets a freeze yet: a later order adds the threats that do. So a new game plays exactly as before when this order is done.

Another code order runs at the same time. It creates `scripts/sim/threat.gd`, adds constants to `scripts/sim/balance.gd` and adds `injured_days` to `Subordinate`. Do not create, change or use any of them.

**Build**
- `SimTask.is_response: bool = false`, set by a new ninth and last constructor argument (K1, K3).
- `GameState.add_task`: the same new last argument, with the same default. The order and defaults of the others do not change.
- `GameState.assign_subordinate_to_task`: K7 without check 2 (injured). The response task takes any number of subordinates. A busy subordinate asked for the response task is moved: they leave their present task, which keeps its progress and its other workers in order. Every other assignment of a busy subordinate is still refused. The response task is known by `is_response`, not by its id.
- `GameState.frozen_days: int = 0`. While it is above 0, task work skips paying tasks before it looks for missing workers (K8, step 2). After the finished tasks are removed, it goes down by 1 if it is above 0.
- Finishing a response task: the ordinary completed line, everyone on it freed, the task gone from `tasks`, not added to `completed_tasks`, and nothing paid.
- `scripts/ui/tasks_tab.gd`: when the chosen task id is among the choices at a refresh, keep that task's present name (M9, "The name the tab keeps is the last one shown"). The entry of a response task needs no special case.
- Correct comments that these changes make untrue.

**Left for the later order, because it needs threats or injuries**
- K7, check 2, and T48 of `tasks.md`.
- The averted and put-down lines, setting `GameState.threat` to `null` (K8, step 5.5), and the threat step.
- T39, T41, T42 and T52 to T54 of `tasks.md`, and the new seeds and values of the four methods listed under "Existing tests that break". Those four keep their present values here.
- In T48 of `main-screen.md`, the one step that sets `injured_days`.

**Tests that need a threat's task now.** The "Response setup" in `tasks.md` lets a real threat form, which is not possible yet. Until it is, write one helper that does the starting-list setup with the second and third subordinates, sets `day` to 2, adds the response task with `add_task`, and then does steps 3 and 4 of the response setup. Use the id `response`, the names and descriptions in K3, Security, and 12 or 24 required progress. A comment says that the helper is to be replaced by the real setup once threats form. The expected values of the tests listed below should hold with this helper, because an existing threat makes no draws while it counts down. If one does not hold, report it with the value you got; do not change the expected value quietly.

## Scope
Only these files:
- `scripts/sim/sim_task.gd`
- `scripts/sim/game_state.gd`
- `scripts/ui/tasks_tab.gd`
- `tests/test_sim_task.gd`
- `tests/test_tasks.gd`
- `tests/test_tasks_tab.gd`

## Done when
- `tests/test_sim_task.gd` checks the default of `is_response` and that the constructor sets it.
- `tests/test_tasks.gd` covers the additions to T1, T3 and T5 of `tasks.md`, and T40, T43 to T47 and T49 to T51 with every row, whole log and "Next" value given there.
- A test of its own finishes a response task with one worker, and with a second worker still to come. It checks that the completed line is the last task line, that `tasks` and `completed_tasks` do not hold the task, that both workers are free, that the resources changed only by the day's income and meal, and that the second worker made no roll. The later order replaces it with T41.
- `tests/test_tasks_tab.gd` covers T48 of `main-screen.md` on one tab, without the `injured_days` step. The test fails if the tab keeps the name of the first threat.
- Every existing test passes with its expected values unchanged, including the recorded scenarios in `tests/test_daily_tick.gd` and `tests/test_balance.gd`. The five prototype tests keep their names.
- By reading: a move makes no draw and writes no log line, a refused assignment changes nothing, and there is still no function that only unassigns.
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner counts a test that stops on a script error as passed, so search for both and say so in the report.
