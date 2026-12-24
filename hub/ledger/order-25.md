# Order 25: Interface: the Resources tab

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/main-screen.md

## Goal
The Resources tab exists as a scene that can be loaded on its own, `scenes/ui/resources_tab.tscn`, with its script `scripts/ui/resources_tab.gd`. It does rule M6 of `hub/specs/main-screen.md`. This is part 4 of "Parts that can be built separately". Use the method and node names under "How the parts connect" as written, and take the default for each open question.

- The root is a `Control` node (any `Control` type, such as a container).
- `refresh(game: GameState) -> void` sets the three lines from `game.resources`. The tab does not keep the game.
- The heading is `RESOURCE STOCKPILES`. Under it are `Materials: <amount>`, `Biologics: <amount>` and `Minerals: <amount>`, always all shown, in that order.
- Nodes with "Access as Unique Name" on: `%MaterialsLabel`, `%BiologicsLabel` and `%MineralsLabel`.
- Set `theme_type_variation` to `HeadingLabel` on the heading label. The main screen order will style that name in its theme. Until then it looks like a normal label. Make no theme here and leave colours and fonts at Godot's defaults.
- No signals. The tab only reads the simulation and never changes it. Do not show income, forecasts or limits.
- Follow "Notes for the builder" in the spec: look nodes up with `get_node("%Name")` when they are used, not with `@onready`, and do not rely on `_ready`.
- `scenes/ui/clock_panel.tscn`, `scripts/ui/clock_panel.gd` and `tests/test_clock_panel.gd` are merged examples of the same pattern.

The simulation classes are merged; use them and do not change them. The status panel and the other three tabs are being built at the same time in other orders. Do not create them or the main screen.

## Scope
Only these files, plus the `.uid` file Godot makes for each script:
- `scenes/ui/resources_tab.tscn`
- `scripts/ui/resources_tab.gd`
- `tests/test_resources_tab.gd`

Do not change `scenes/main.tscn`, `scripts/main.gd` or `project.godot`.

## Done when
- `tests/test_resources_tab.gd` covers T14 of `hub/specs/main-screen.md`: the starting amounts, then 0, 7 and 1200 after a second refresh of the same tab. Each test method or failure message names the spec test it covers.
- A test checks the heading text and that the three lines come after it in the order Materials, Biologics, Minerals.
- A test shows that `refresh` leaves the three amounts and `rng.state` unchanged.
- Each test instantiates the scene, does not add it to the tree, and calls `free()` on it at the end. The test output has no script errors.
- Behaviour agrees with `_create_resources_tab` and `_update_resources` of `GDSAGui` in `reference/grimdark_system_admin.py`.
- No file outside the scope is changed.
- The checks in the top-level README pass, including all existing tests, and their output is in the report.
