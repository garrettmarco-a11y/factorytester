# Order 39: Events Log tab: show every entry, and keep the player's place

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/main-screen.md (rule M10, test T23, checks S1 to S9; part Q2 under "Stage Q changes")

## Goal
The Events Log shows every entry of `game.events_log` and can be scrolled back to the first.

- If the view is at the end before a refresh, it follows the newest entry.
- If the player has scrolled up, the same lines stay in the same place, also while the tab is hidden.
- After New Game the view follows the end again.

Read "Notes for the builder" in the spec first. It gives a method that was tried in Godot 4.8: keep `scroll_following` on, stop moving the scroll bar in code, add only the new text with `add_text`, and call `clear()` only when the new text does not start with the shown text. Setting `text` does not work, because it jumps to the end.

## Scope
Only these files:
- `scripts/ui/events_tab.gd`
- `tests/test_events_tab.gd`

Other orders are changing the simulation, the status panel, the clock and the main screen at the same time. Leave those alone. Do not add log tags or filters.

## Done when
- The 50-entry limit is gone from the code and the tests.
- `tests/test_events_tab.gd` covers T23 as the spec describes it:
  - logs of 0, 51 and 200 entries, and the `[b]x[/b]` line, compared line by line;
  - once with a new tab for each row, and once with one tab that goes through all the rows and back to the empty log, refreshing twice for each row;
  - no line appears twice, and `events_log` is unchanged after each refresh.
- The builder has run checks S1 to S9 from "Checks that need a running scene tree" with throwaway code that is not committed. The report gives the result of each one, with the scroll values seen. If a check could not be run, the report says so.
- `tests/test_main_screen.gd` passes without being changed by this order.
- Only the files in scope are changed. The checks in the top-level README pass, with their output in the report.
