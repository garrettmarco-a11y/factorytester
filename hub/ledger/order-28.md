# Order 28: Interface: the Events Log tab

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/main-screen.md

## Goal
The Events Log tab exists as a scene that can be loaded on its own, `scenes/ui/events_tab.tscn`, with its script `scripts/ui/events_tab.gd`. It does rule M10 of `hub/specs/main-screen.md`. This is part 7 of "Parts that can be built separately". Use the method and node names under "How the parts connect" as written, and take the default for each open question.

- The root is a `Control` node (any `Control` type, such as a container).
- `refresh(game: GameState) -> void` shows the last 50 entries of `game.events_log`, or all of them if there are fewer. The oldest shown is at the top, one entry per line. The tab does not keep the game.
- The heading is `EVENTS LOG`. Under it is `%LogText`, a `RichTextLabel` with "Access as Unique Name" on, BBCode off, and wrapping at word boundaries. It fills the rest of the tab and scrolls.
- Entries are shown exactly as they are in the list. An empty log shows nothing.
- After every refresh the view ends up at the newest entry, even if the player had scrolled up, and also when the tab was hidden during the refresh and is opened later. Between refreshes the player can scroll up. `scroll_following` alone may not return to the end after the player has scrolled up, so check this in Godot's documentation or in a real scene tree and handle it. Code that needs the scene tree must be skipped when `is_inside_tree()` is `false`, so that the headless tests give no errors.
- The tab only reads the log. It never trims or changes `events_log`.
- Set `theme_type_variation` to `HeadingLabel` on the heading label. The main screen order will style that name in its theme. Until then it looks like a normal label. Make no theme here and leave colours and fonts at Godot's defaults.
- No signals to other parts, and no filters, search or "show more" control.
- Follow "Notes for the builder" in the spec: look nodes up with `get_node("%Name")` when they are used, not with `@onready`, and do not rely on `_ready`.
- `scenes/ui/clock_panel.tscn`, `scripts/ui/clock_panel.gd` and `tests/test_clock_panel.gd` are merged examples of the same pattern.

The simulation classes are merged; use them and do not change them. The status panel and the other three tabs are being built at the same time in other orders. Do not create them or the main screen.

## Scope
Only these files, plus the `.uid` file Godot makes for each script:
- `scenes/ui/events_tab.tscn`
- `scripts/ui/events_tab.gd`
- `tests/test_events_tab.gd`

Do not change `scenes/main.tscn`, `scripts/main.gd` or `project.godot`.

## Done when
- `tests/test_events_tab.gd` covers T23 of `hub/specs/main-screen.md`: all five rows, comparing every line shown and its order. Each test method or failure message names the spec test it covers.
- T23 also takes one tab through all the rows in turn and then back to the empty log, so text left over from an earlier refresh fails.
- After each refresh `events_log` is unchanged.
- A test checks the heading text, and that `%LogText` has BBCode off and a word-wrapping `autowrap_mode`.
- The report says how scrolling to the end works, whether it was tried in a running scene tree, and what is left for a person to look at (P7 in the spec). Throwaway code used for that is not committed.
- Each test instantiates the scene, does not add it to the tree, and calls `free()` on it at the end. The test output has no script errors.
- Behaviour agrees with `_create_events_tab` and `_update_events` of `GDSAGui` in `reference/grimdark_system_admin.py`, apart from what the spec lists under "Left out".
- No file outside the scope is changed.
- The checks in the top-level README pass, including all existing tests, and their output is in the report.
