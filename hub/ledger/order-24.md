# Order 24: Interface: the status panel

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/main-screen.md

## Goal
The status panel exists as a scene that can be loaded on its own, `scenes/ui/status_panel.tscn`, with its script `scripts/ui/status_panel.gd`. It does rule M2 of `hub/specs/main-screen.md`. This is part 2 of "Parts that can be built separately". Use the method and node names under "How the parts connect" as written, and take the default for each open question.

- The root is a `Control` node (any `Control` type, such as a container).
- `refresh(game: GameState) -> void` sets both lines from `game.day`, `game.tribute.days_until_due` and `game.tribute.amount`. The panel does not keep the game.
- Nodes with "Access as Unique Name" on: `%DayLabel` and `%TributeLabel`.
- The `[!] ` mark depends only on the days left (3 or fewer), not on the Materials in stock. The word is always `days`, so one day left reads `1 days`.
- No signals. The panel only reads the simulation and never changes it.
- Follow "Notes for the builder" in the spec: look nodes up with `get_node("%Name")` when they are used, not with `@onready`, and do not rely on `_ready`.
- Leave colours and fonts at Godot's defaults. The theme belongs to the main screen order.
- `scenes/ui/clock_panel.tscn`, `scripts/ui/clock_panel.gd` and `tests/test_clock_panel.gd` are merged examples of the same pattern.

The simulation classes are merged; use them and do not change them. The Resources, Subordinates, Tasks and Events Log tabs are being built at the same time in other orders. Do not create them or the main screen.

## Scope
Only these files, plus the `.uid` file Godot makes for each script:
- `scenes/ui/status_panel.tscn`
- `scripts/ui/status_panel.gd`
- `tests/test_status_panel.gd`

Do not change `scenes/main.tscn`, `scripts/main.gd` or `project.godot`.

## Done when
- `tests/test_status_panel.gd` covers T11 of `hub/specs/main-screen.md`: all five rows, comparing the whole text of both labels. Each test method or failure message names the spec test it covers.
- One panel is refreshed through all five rows in order, so a mark left over from an earlier row fails.
- A test shows that with 0 Materials and 4 days left there is no mark, and with 1000 Materials and 3 days left there is one.
- A test shows that `refresh` leaves the day, the tribute fields and `rng.state` unchanged.
- Each test instantiates the scene, does not add it to the tree, and calls `free()` on it at the end. The test output has no script errors.
- Behaviour agrees with `GDSAGui._update_status` in `reference/grimdark_system_admin.py`, apart from the plain text the spec uses in place of emoji.
- No file outside the scope is changed.
- The checks in the top-level README pass, including all existing tests, and their output is in the report.
