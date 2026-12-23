# Order 27: Interface: the Tasks tab

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/main-screen.md

## Goal
The Tasks tab exists as a scene that can be loaded on its own, `scenes/ui/tasks_tab.tscn`, with its script `scripts/ui/tasks_tab.gd`. It does rule M8 of `hub/specs/main-screen.md`, rule M9 except the messages, and the edge cases that touch them. This is part 6 of "Parts that can be built separately". Use the method, signal and node names under "How the parts connect" as written, and take the default for each open question.

**Layout**
- The root is a `Control` node (any `Control` type, such as a container).
- From top to bottom: the heading `ACTIVE TASKS`, the assignment row, then a list that scrolls.
- The row is `Assign Task:`, `%SubordinateBox`, `to`, `%TaskBox` and `%AssignButton` with the text `Assign`. Both boxes are `OptionButton`.
- `%List` is the container inside the scroll area and has exactly one child per task in `game.tasks`. All four named nodes have "Access as Unique Name" on.

**The list**
- `refresh(game: GameState) -> void` rebuilds the list and the choices in both boxes. The tab does not keep the game.
- Each line of an entry has its own label, and the progress label sits beside a `ProgressBar` whose own number is off. A line that is left out has no label at all; it is not a hidden or empty one.
- The bar goes from 0 to 100. Set its `step` small enough that values such as 66.7 are not rounded to whole numbers.
- The percentage comes from `completion_percentage` and always has one decimal. Area names come from `Subordinate.area_name`.
- `assigned_subordinate` holds an id. Show the display name of the subordinate with that id. If nobody has it, show the id itself.
- Old entries are gone when `refresh` returns: use `remove_child` and then `free`, not `queue_free` alone.

**The boxes**
- Nothing is chosen at first. After that only the player changes a choice. The tab keeps the chosen id and name itself, and restores the choice by id after refilling a box.
- If the chosen entry is no longer among the choices, use `select(-1)` and then set the box's `text` to its name. The kept id is still sent by Assign, and the entry is selected again if it comes back.
- Pressing Assign emits `assign_requested(subordinate_id, task_id)` once, with `""` for an empty box. The tab never calls `assign_subordinate_to_task`, never judges whether an assignment is allowed, and shows no message. The main screen order does those.
- Busy subordinates and taken tasks stay in the choices.

**General**
- Set `theme_type_variation` to `HeadingLabel` on the heading label and to `NameLabel` on the first line of each entry. The main screen order will style those names in its theme. Until then they look like normal labels. Make no theme here and leave colours and fonts at Godot's defaults.
- The tab only reads the simulation and never changes it.
- Follow "Notes for the builder" in the spec: look nodes up with `get_node("%Name")` when they are used, not with `@onready`. Do not rely on `_ready`; connect the signals of the boxes and the button in the scene file.
- `scenes/ui/clock_panel.tscn`, `scripts/ui/clock_panel.gd` and `tests/test_clock_panel.gd` are merged examples of the same pattern.

The simulation classes are merged; use them and do not change them. The status panel and the other three tabs are being built at the same time in other orders. Do not create them or the main screen, and do not share helper files with them.

## Scope
Only these files, plus the `.uid` file Godot makes for each script:
- `scenes/ui/tasks_tab.tscn`
- `scripts/ui/tasks_tab.gd`
- `tests/test_tasks_tab.gd`

Do not change `tests/test_tasks.gd` (the simulation tests), `scenes/main.tscn`, `scripts/main.gd` or `project.godot`.

## Done when
- `tests/test_tasks_tab.gd` covers T17 to T22 of `hub/specs/main-screen.md` with the steps and expected results given there. Each test method or failure message names the spec test it covers.
- T18 checks the four progress texts, the four bar values to within 0.1, and the place of the `Assigned to:` line between progress and description.
- T20 checks that `selected` is -1 in both boxes after the first refresh and again after a second one.
- T22 checks all its steps: the choices kept over a refresh, the finished task's name still in the box, Assign still sending both ids, and the audit selected again with a new `GameState`.
- A test shows that each press of Assign sends the signal exactly once, also after several refreshes.
- A test covers an unknown subordinate id (the id is shown), and empty `subordinates` and `tasks` lists (empty list and boxes, with no error).
- A test checks the fixed texts: the heading, `Assign Task:`, `to` and `Assign`.
- A test shows that `refresh` and pressing Assign leave the tasks, the subordinates and `rng.state` unchanged.
- Each test instantiates the scene, does not add it to the tree, and calls `free()` on it at the end. The test output has no script errors.
- Reading the scene shows that `%List` is inside a `ScrollContainer`.
- Behaviour agrees with `_create_tasks_tab`, `_update_tasks`, `_update_comboboxes` and the choices part of `_assign_task` of `GDSAGui` in `reference/grimdark_system_admin.py`, apart from what the spec lists under "Left out".
- No file outside the scope is changed.
- The checks in the top-level README pass, including all existing tests, and their output is in the report.
