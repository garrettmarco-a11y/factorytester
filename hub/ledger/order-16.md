# Order 16: Simulation: Imperial tribute

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/imperial-tribute.md

## Goal
The `ImperialTribute` class exists in `scripts/sim/imperial_tribute.gd` and does everything in `hub/specs/imperial-tribute.md`, rules R1 to R8 and the edge cases that do not need a whole tick. Use the names under "Class shape" in the spec as written and take the default for each open question.

- Declare `class_name ImperialTribute` and extend `RefCounted`. Later simulation classes refer to it by that name.
- Fields `days_until_due: int` (7) and `amount: int` (30). Methods `count_down() -> void`, `is_due() -> bool` and `handle(stockpile: ResourceStockpile, day: int) -> String`.
- `handle` returns the log line. It does not hold or write to a log.
- `handle` does not check `is_due()` itself; the caller does that, as in the prototype.
- No random draws, no generator, and no node, scene tree, timer or signal.
- Do not add debt, a growing amount, a count of misses or any other consequence. `hub/decisions.md` lists these as undecided.

`ResourceStockpile` is already merged; use it and do not change it. `Subordinate`, `RandomEvents`, `SimTask` and `TickClock` are being built at the same time in other orders. Do not create them or `GameState`, not even as stubs.

## Scope
Only these files, plus the `.uid` file Godot makes for each:
- `scripts/sim/imperial_tribute.gd`
- `tests/test_imperial_tribute.gd`

## Done when
- `tests/test_imperial_tribute.gd` covers T1 to T6 in the spec with the inputs and expected results given there. Each test method or failure message names the spec test it covers.
- T7 is checked by reading the code, as the spec says.
- T8 to T11 are not written. They need `GameState`, which does not exist yet, and belong to a later order. The report says so.
- T3 covers all six rows, comparing the whole returned line, all three stockpiles, `days_until_due` and `amount`.
- Holding exactly the amount is paid and leaves 0. Holding one less is missed and takes nothing.
- The missed line ends in three full stops, not an ellipsis character.
- Behaviour agrees with the tribute lines of `GameState.advance_tick` and with `GameState._handle_imperial_tribute` in `reference/grimdark_system_admin.py`.
- No file outside the scope is changed.
- The checks in the top-level README pass, including all existing tests, and their output is in the report.
