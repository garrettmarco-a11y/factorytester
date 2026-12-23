# Order 5: Spec: tasks (assignment, progress, completion, release)

- Type: spec
- Maker: analyst-1

- Type: spec

## Goal
`hub/specs/tasks.md` states exactly how tasks are created, assigned, advanced, completed and released.

Read from `reference/grimdark_system_admin.py`: `Task`, `GameState.add_task`, `GameState.assign_subordinate_to_task`, the task part of `GameState.advance_tick`, `GDSAGui._initialize_game_tasks`. Also read `reference/test_game_state.py`.

Cover:
- Task fields and defaults, plus an internal id. Skill-based tasks add the assigned subordinate's roll; duration-based tasks add exactly 1 per tick, make no draws, and use the duration as the required progress.
- The four starting tasks with their exact names, areas, required progress or duration, and descriptions. The prototype creates them in the interface code; in Godot they belong to the simulation.
- Every reason an assignment is refused, and that repeating an existing assignment succeeds and changes nothing.
- One tick of task work, in task-list order: the missing-subordinate case, progress capped at the requirement, completion, release of both sides, the move to the completed list, and removal from the active list after all tasks are processed.
- The exact log lines and their order. The progress line reports the uncapped amount.
- Edge cases: the player cannot unassign a task; a task requiring 0 progress counts as complete at once, cannot be assigned, and is removed on the next tick with no completion line; the percentage calculation divides by zero for such a task.
- Completing a task has no effect on resources in the prototype.

Leave to other specs: the roll itself (`dice-pools.md`, `subordinates.md`), the place of task work within the day (`daily-tick.md`), screen layout (`main-screen.md`).

## Shared conventions (the same in every Stage P spec)
- Simulation classes are `RefCounted`, in `scripts/sim/`: `DicePool`, `Subordinate`, `SimTask`, `ResourceStockpile`, `ImperialTribute`, `RandomEvents`, `GameState`.
- One `RandomNumberGenerator` is passed in. Python `random.randint(a, b)` becomes `rng.randi_range(a, b)`; `random.random()` becomes `rng.randf()`; `random.choice(items)` becomes one `rng.randi_range(0, items.size() - 1)` used as an index.
- Subordinates, tasks and events have an internal id separate from the display name. Logic uses ids; log and screen text use display names.
- Describe only what the prototype does. Oddities and possible improvements go under "Open questions", not in the rules.
- Other specs are being written at the same time. Refer to them by file name and do not restate their rules.

## Scope
`hub/specs/tasks.md` only.

## Done when
- The file has sections for what the player sees, rules, edge cases, how to test, and open questions.
- Every rule cites the prototype function it came from and agrees with it, and log text matches the prototype word for word.
- The test section maps each of the five tests in `reference/test_game_state.py`, by name, to a Godot test with setup, steps and expected result.
- Every other rule has at least one test with concrete input and expected result, including progress that overshoots the requirement.
- No other file is changed, and the checks in the top-level README pass.
