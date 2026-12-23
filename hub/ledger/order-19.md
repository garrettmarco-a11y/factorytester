# Order 19: Interface: the tick clock

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/main-screen.md

## Goal
The `TickClock` class exists in `scripts/ui/tick_clock.gd` and does rule M3 of `hub/specs/main-screen.md`. This is part 1 of "Parts that can be built separately". Use the members listed for `TickClock` under "How the parts connect" as written, and take the default for each open question.

- Declare `class_name TickClock` and extend `RefCounted`. The clock controls and the main screen refer to it by that name later.
- It decides only when a tick is due. It knows nothing about the game, and never calls or names a simulation class.
- `advance(seconds)` returns `true` when the wait reaches the full time for the chosen speed: 2 seconds for Slow, 1 for Normal, 0.5 for Fast. It gives at most one tick per call, and the next wait starts from zero with no time carried over.
- `toggle()` does nothing while the speed is `NONE`.
- `set_speed` while running throws the current wait away and keeps the clock running.
- The spec does not cover `set_speed(NONE)` while running, because no control can do it. Safest default: the clock pauses. Mention it in the report.
- Single Tick and New Game are not part of this class. The main screen handles them, using `stop()` for New Game.
- No node, scene tree, `Timer` or signal, and no reading of the system time. Time comes only from `advance`.

The simulation classes `Subordinate`, `ImperialTribute`, `RandomEvents` and `SimTask` are being built at the same time in other orders. Do not create them, `GameState`, or any panel, tab or scene.

## Scope
Only these files, plus the `.uid` file Godot makes for each:
- `scripts/ui/tick_clock.gd`
- `tests/test_tick_clock.gd`

## Done when
- `tests/test_tick_clock.gd` covers T1 to T10 under "Clock" in the spec, with the steps and expected results given there. Each test method or failure message names the spec test it covers.
- T7 shows that pausing throws the wait away, T8 that a new speed restarts it, T9 that missed ticks are not made up, and T10 that `stop()` keeps the speed.
- A test shows that `set_speed(NONE)` while running leaves `running` `false`, and that `advance(10.0)` then returns `false`.
- Behaviour agrees with `_toggle_play_pause`, `_start_automation`, `_pause_automation`, `_stop_automation`, `_set_speed` and `_automated_tick` of `GDSAGui` in `reference/grimdark_system_admin.py`.
- No file outside the scope is changed.
- The checks in the top-level README pass, including all existing tests, and their output is in the report.
