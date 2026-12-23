# Order 18: Simulation: the task record (SimTask)

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/tasks.md

## Goal
The `SimTask` class exists in `scripts/sim/sim_task.gd` and does rules K1 and K6 of `hub/specs/tasks.md`, plus the part of K3 that sets the required progress from a duration. Take the spec's default for each open question that touches these rules.

This order is only the task record. Assigning, the lists, the starting tasks, tick work and log lines (K4, K5, K7 to K10) belong to `GameState` in a later order. Do not build them here.

- Declare `class_name SimTask` and extend `RefCounted`. Later simulation classes refer to it by that name.
- Fields, types and defaults as in K1, with one difference approved by this order: declare `area` as `int`, holding a `Subordinate.GovernanceArea` value (0 Logistics, 1 Security, 2 Intelligence). `Subordinate` is being built at the same time in another order, so this file must not refer to it. In the tests, use the plain numbers with a comment.
- Constructor: `SimTask.new(id, name, area, required_progress = 10, description = "", duration_ticks = -1)`, the same parameters and order as `GameState.add_task` in K3. If `duration_ticks` is 0 or more, `required_progress` is set to it and the value passed in is ignored. Progress starts at 0 and `assigned_subordinate` at `""`.
- `is_complete` is a read-only property of type `bool`, worked out each time it is read and not stored.
- `completion_percentage` is a read-only property of type `float`, at most `100.0`, and `100.0` for a task that requires 0. Divide as floats.
- No random draws, no generator, and no node, scene tree, timer or signal.

`Subordinate`, `ImperialTribute`, `RandomEvents` and `TickClock` are being built at the same time in other orders. Do not create them or `GameState`, not even as stubs.

## Scope
Only these files, plus the `.uid` file Godot makes for each:
- `scripts/sim/sim_task.gd`
- `tests/test_sim_task.gd`

The spec names `tests/test_tasks.gd` for its tests. Leave that file for the later `GameState` order and do not create it.

## Done when
- `tests/test_sim_task.gd` covers these tests from the spec, building tasks with `SimTask.new` in place of `add_task`. Each test method or failure message names the spec test it covers:
  - T1: every default of a task made with only an id, a name and an area.
  - T2: required 99 with duration 5 gives required 5 and duration 5. The part about list order is left out.
  - T4: all six rows, setting the fields directly.
  - T17: only that `is_complete` is `true` for required 0 and for duration 0.
  - T18: the percentage is `100.0` for required 0.
- A test shows that `is_complete` and `completion_percentage` follow `progress` when it is changed after creation.
- The other tests in the spec, including the five prototype tests, are not written. They need `GameState`. The report says so.
- Apart from the percentage at 0 required, behaviour agrees with `Task` and `GameState.add_task` in `reference/grimdark_system_admin.py`.
- `scripts/sim/sim_task.gd` names no class that is not already merged.
- No file outside the scope is changed.
- The checks in the top-level README pass, including all existing tests, and their output is in the report.
