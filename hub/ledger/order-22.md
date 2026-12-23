# Order 22: Interface: the clock controls panel

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/main-screen.md

## Goal
The clock controls exist as a scene that can be loaded on its own, `scenes/ui/clock_panel.tscn`, with its script `scripts/ui/clock_panel.gd`. They do rule M4 of `hub/specs/main-screen.md`. This is part 3 of "Parts that can be built separately". Use the method, signals and node names under "How the parts connect" as written, and take the default for each open question.

- The root is a `Control` node (any `Control` type, such as a container).
- `refresh(clock: TickClock) -> void` sets the Play/Pause text, the speed indicator and which speed button is disabled, from the clock's `speed` and `running`.
- Signals: `play_pause_pressed`, `speed_pressed(speed: TickClock.Speed)`, `tick_pressed` and `new_game_pressed`.
- Nodes with "Access as Unique Name" on: `%PlayPauseButton`, `%SlowButton`, `%NormalButton`, `%FastButton`, `%SpeedLabel`, `%TickButton` and `%NewGameButton`.
- Fixed texts as in M4: `Automation:` above Play/Pause and the speed buttons, `Manual:` above Single Tick, and the buttons `Slow`, `Normal`, `Fast`, `Single Tick` and `New Game`.
- The panel only shows the clock and reports presses. It never calls `set_speed`, `toggle`, `stop` or `advance`, does not keep the clock, and names no simulation class. The main screen acts on the signals in a later order.
- Follow "Notes for the builder" in the spec. Tests run before the scene tree is active, so `_ready` does not run and `@onready` variables stay null. Connect the button signals in the scene file, and look nodes up with `get_node("%Name")` when they are used.
- Leave colours and fonts at Godot's defaults. The theme belongs to the main screen order.

`TickClock` is already merged; use it and do not change it. `GameState` is being built at the same time in another order. Do not create it or refer to it, and do not build any other panel, tab or dialog.

## Scope
Only these files, plus the `.uid` file Godot makes for each script:
- `scenes/ui/clock_panel.tscn`
- `scripts/ui/clock_panel.gd`
- `tests/test_clock_panel.gd`

Do not change `scenes/main.tscn`, `scripts/main.gd` or `project.godot`.

## Done when
- `tests/test_clock_panel.gd` covers T12 and T13 of `hub/specs/main-screen.md`. Each test method or failure message names the spec test it covers.
- T12 checks all six rows: the button text, the speed label, and the `disabled` state of all three speed buttons. Play/Pause, Single Tick and New Game are enabled in every row.
- T12 also refreshes one panel through several states in turn, so a button left disabled from an earlier state fails.
- T13 presses each button once with `pressed.emit()`. Each sends its own signal once and no other, and the speed buttons send `SLOW`, `NORMAL` and `FAST`.
- A test checks the fixed texts listed above.
- Each test instantiates the scene, does not add it to the tree, and calls `free()` on it at the end. The test output has no script errors.
- Reading the code shows that the panel never changes the clock.
- Behaviour agrees with `_update_speed_buttons` and the control part of `_create_widgets` of `GDSAGui` in `reference/grimdark_system_admin.py`, apart from the plain text the spec uses in place of emoji.
- No file outside the scope is changed.
- The checks in the top-level README pass, including all existing tests, and their output is in the report.
