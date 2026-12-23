# Order 21: Simulation: GameState, task work and the daily tick

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/daily-tick.md and hub/specs/tasks.md

## Goal
The `GameState` class exists in `scripts/sim/game_state.gd`. It does rules G1 to G7 of `hub/specs/daily-tick.md` and rules K3 to K5 and K7 to K10 of `hub/specs/tasks.md`, with their edge cases. Use the specs' names as written and take the default for each open question.

- Declare `class_name GameState` and extend `RefCounted`. The interface refers to it by that name later.
- `GameState.new(rng)` gives a full new game: the starting three from `Subordinate.generate_starting(rng)`, then the four starting tasks. It makes no other draws and logs nothing.
- Fields as in G1: `rng`, `day`, `resources`, `subordinates`, `tasks`, `completed_tasks`, `events_log`, `tribute`. All can be read and replaced from outside.
- `add_task(id, name, area, required_progress = 10, description = "", duration_ticks = -1) -> void`. The specs give no return type; nothing is returned.
- `assign_subordinate_to_task(subordinate_id: String, task_id: String) -> bool`.
- `advance_tick() -> void`, with the seven steps of G4 in that order.
- Use the merged classes for their own rules: `DicePool`, `Subordinate`, `SimTask`, `ResourceStockpile`, `ImperialTribute`, `RandomEvents`. Do not change them or repeat their rules.
- `ImperialTribute.handle` returns its log line, and `GameState` appends it. `RandomEvents.check` appends its own line to the log passed to it, so do not append it again.
- Randomness comes only from the generator passed in. No global random functions, node, scene tree, timer or signal.
- Add no way to unassign a subordinate, cancel a task or fulfil a need, and no effect for a completed task.

The clock controls are being built at the same time in another order. Do not create any panel, tab or scene.

## Scope
Only these files, plus the `.uid` file Godot makes for each:
- `scripts/sim/game_state.gd`
- `tests/test_tasks.gd`
- `tests/test_daily_tick.gd`

## Done when
- `tests/test_tasks.gd` has the five prototype tests under the names they have in `reference/test_game_state.py`, with the setup, steps and results given in `hub/specs/tasks.md`.
- `tests/test_tasks.gd` also covers T1 to T3, T5 to T17 and T19 to T21 of `hub/specs/tasks.md`, creating tasks with `add_task`. T4 and T18 are already in `tests/test_sim_task.gd` and are not repeated. T22 is checked by reading.
- `tests/test_daily_tick.gd` covers T1 to T12 of `hub/specs/daily-tick.md`. Each test method or failure message names the spec test it covers.
- T3 compares the whole log, the resources and the next draw, so a wrong step order fails.
- T11 and T12 follow every step under "What the builder writes": the generator check with its own failure message, every column after every tick, the assignments made part-way, the whole log, the order of `completed_tasks`, and the final `rng.state`. The tables are copied from the spec, never adjusted to fit the code. If one disagrees with the code and the code matches the prototype, the report says so.
- T10 shows that a tick runs with no scene loaded.
- Tests run no Python and read nothing in `reference/`.
- Three groups of whole-tick tests are not written here and belong to a later order: T8 in `hub/specs/resources.md`, T8 to T11 in `hub/specs/imperial-tribute.md`, and T7 in `hub/specs/random-events.md`. The report says so.
- Behaviour agrees with `GameState` and `GDSAGui._initialize_game_tasks` in `reference/grimdark_system_admin.py`.
- No file outside the scope is changed.
- The checks in the top-level README pass, including all existing tests, and their output is in the report.
