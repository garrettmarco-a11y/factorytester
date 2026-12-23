# Order 17: Simulation: random events

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/random-events.md

## Goal
The `RandomEvents` class exists in `scripts/sim/random_events.gd` and does everything in `hub/specs/random-events.md`, rules R1 to R5 and the edge cases. Use the names under "Class shape" in the spec as written and take the default for each open question.

- Declare `class_name RandomEvents` and extend `RefCounted`. Later simulation classes refer to it by that name.
- `check`, `choose` and `apply` are instance methods with the parameters and return types in the spec.
- The effect is looked up by event id, never by searching the text.
- An unknown id given to `apply` does nothing: no log line and no draw.
- All randomness uses only the `RandomNumberGenerator` passed in. No global random functions, and the object does not keep a generator, a stockpile or a log.
- No node, scene tree, timer or signal.
- These are placeholder events. Do not add events, change odds or adjust amounts.

`ResourceStockpile` is already merged; use it and do not change it. `Subordinate`, `ImperialTribute`, `SimTask` and `TickClock` are being built at the same time in other orders. Do not create them or `GameState`, not even as stubs.

## Scope
Only these files, plus the `.uid` file Godot makes for each:
- `scripts/sim/random_events.gd`
- `tests/test_random_events.gd`

## Done when
- `tests/test_random_events.gd` covers T1 to T6 in the spec with the inputs and expected results given there. Each test method or failure message names the spec test it covers.
- T7 is not written. It needs `GameState`, which does not exist yet, and belongs to a later order. The report says so.
- T1, T2 and T4 check the next `randi_range(1, 1000)` where the spec gives one, so a missed or extra draw fails.
- T1 compares the whole log line for each of the five events, starting with `Day 5: `.
- T2 shows a loss equal to the stock leaves 0, and a larger loss takes nothing but still draws its amount and writes its line.
- A test shows that `apply` with an unknown id leaves the stockpile, the log and `rng.state` unchanged.
- Behaviour agrees with the event check in `GameState.advance_tick` and with `GameState._generate_random_event` in `reference/grimdark_system_admin.py`.
- No file outside the scope is changed.
- The checks in the top-level README pass, including all existing tests, and their output is in the report.
