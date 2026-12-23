# Order 26: Interface: the Subordinates tab

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/main-screen.md

## Goal
The Subordinates tab exists as a scene that can be loaded on its own, `scenes/ui/subordinates_tab.tscn`, with its script `scripts/ui/subordinates_tab.gd`. It does rule M7 of `hub/specs/main-screen.md` and the edge cases that touch it. This is part 5 of "Parts that can be built separately". Use the method and node names under "How the parts connect" as written, and take the default for each open question.

- The root is a `Control` node (any `Control` type, such as a container).
- `refresh(game: GameState) -> void` rebuilds the list from `game.subordinates`, in order. The tab does not keep the game.
- The heading is `YOUR SUBORDINATES`. Under it is a list that scrolls. `%List` ("Access as Unique Name" on) is the container inside the scroll area and has exactly one child per subordinate.
- Each line of an entry is its own label. A line that is left out has no label at all; it is not a hidden or empty one.
- Pool text is `str(pool)`. Area names come from `Subordinate.area_name`.
- `current_task` holds an id. Show the display name of the task with that id. If no task has it, show the id itself.
- The need line is left out when `need` is `""`, even if `need_fulfilled` is `true`.
- Old entries are gone when `refresh` returns: use `remove_child` and then `free`, not `queue_free` alone.
- Set `theme_type_variation` to `HeadingLabel` on the heading label and to `NameLabel` on the first line of each entry. The main screen order will style those names in its theme. Until then they look like normal labels. Make no theme here and leave colours and fonts at Godot's defaults.
- No signals. The tab only reads the simulation and never changes it. Add no control for needs or for unassigning.
- Follow "Notes for the builder" in the spec: look nodes up with `get_node("%Name")` when they are used, not with `@onready`, and do not rely on `_ready`.
- `scenes/ui/clock_panel.tscn`, `scripts/ui/clock_panel.gd` and `tests/test_clock_panel.gd` are merged examples of the same pattern.

The simulation classes are merged; use them and do not change them. The status panel and the other three tabs are being built at the same time in other orders. Do not create them or the main screen, and do not share helper files with them.

## Scope
Only these files, plus the `.uid` file Godot makes for each script:
- `scenes/ui/subordinates_tab.tscn`
- `scripts/ui/subordinates_tab.gd`
- `tests/test_subordinates_tab.gd`

Do not change `scenes/main.tscn`, `scripts/main.gd` or `project.godot`.

## Done when
- `tests/test_subordinates_tab.gd` covers T15 and T16 of `hub/specs/main-screen.md`. Each test method or failure message names the spec test it covers.
- T15 compares every label text of all three entries, in order, so an extra or missing line fails.
- T16 refreshes the same tab a second time and checks that `%List` has three children straight after the call.
- A test shows that the "Working on" part goes away once the task is completed and the tab is refreshed.
- A test covers an unknown task id (the id is shown) and an empty `subordinates` list (`%List` has no children, with no error).
- A test checks the heading text.
- A test shows that `refresh` leaves the subordinates' fields and `rng.state` unchanged.
- Each test instantiates the scene, does not add it to the tree, and calls `free()` on it at the end. The test output has no script errors.
- Reading the scene shows that `%List` is inside a `ScrollContainer`.
- Behaviour agrees with `_create_subordinates_tab` and `_update_subordinates` of `GDSAGui` in `reference/grimdark_system_admin.py`, apart from the plain text the spec uses in place of emoji.
- No file outside the scope is changed.
- The checks in the top-level README pass, including all existing tests, and their output is in the report.
