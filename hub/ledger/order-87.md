# Order 87: Status panel: informants, banked favours, and the three favour buttons, not yet enabled

- Type: code
- Maker: builder-1

- Type: code
- Specs: hub/specs/main-screen.md (M2, M17, part D1 under "Stage D changes", "How the parts connect", "Notes for the builder", T55 to T57)

## Goal
The status panel shows whether informants are active and for how many days, and the banked favours of each faction, each line once its task has arrived. Beside the favour lines are the three buttons `Call In Garrison`, `Delay Tribute` and `Hold Demand`, which send their signals when pressed. In this order the buttons are always disabled.

**Why the buttons stay disabled.** The spec enables them from three methods of `GameState`: `can_call_in_garrison()`, `can_call_in_tribute_delay()` and `can_call_in_tribute_hold()`. Another order is building those at the same time, so they do not exist on this branch. Do not call them, do not add them, and do not work the answer out in the panel from the favours, the threat or the tribute. A later order enables the buttons and connects them to the main screen. This is an intended difference from M17, not a fault.

Everything else the panel reads exists already: `has_task`, `informant_days`, `soldiers_favours`, `nobles_favours`, `tribute.is_held` and `Balance.FAVOUR_LIMIT`.

**Build**
- `scenes/ui/status_panel.tscn`: below `%FreezeLabel`, in this order, `%InformantsLabel`, the row `SoldiersRow` with `%SoldiersLabel` and `%GarrisonButton`, and the row `NoblesRow` with `%NoblesLabel`, `%DelayButton` and `%HoldButton`. Use the node types and names under "Node names used by tests", with "Access as Unique Name" on for the labels and buttons. Give the rows and the two favour labels the minimum sizes in "Notes for the builder", so that nothing moves when a line or button appears. The three buttons are disabled in the scene.
- `scripts/ui/status_panel.gd`:
  - The texts of the three lines as in M2, with `1 day` for one and ` (hold waiting)` while `tribute.is_held` is `true`. A line is empty until its task has arrived.
  - The labels and rows always stay visible. A button is visible exactly when `has_task` is `true` for its faction's task.
  - The signals `garrison_pressed`, `delay_pressed` and `hold_pressed`, with no arguments. Connect the buttons in the scene file, not in `_ready`.
  - The panel only reads the game. It makes no call that changes it.
  - A comment that says why the buttons are disabled for now, and corrections to the comments at the top that these changes make untrue.

**Existing tests that break.** `test_m2_order_of_the_lines`, `test_t45_threat_line` and `test_t46_freeze_line`, because the panel now has ten children and two of them are rows with no `text`. The helper `_check_threat_and_freeze` must read the ten labels by name. Their expected texts for the lines that were there before do not change.

## Scope
Only these files:
- `scenes/ui/status_panel.tscn`
- `scripts/ui/status_panel.gd`
- `tests/test_status_panel.gd`

## Done when
- `tests/test_status_panel.gd` covers T55 of `main-screen.md` with every row, on one panel and in the order given.
- It covers T56 with every row, on one panel and in the order given: both texts, that both labels are visible, and whether each button is hidden or shown. Where the table says "enabled", the test expects the button shown and disabled, with a comment that a later order changes this. It also checks that a refresh changes none of the fields named there and does not move `rng.state`.
- It covers T57: with `pressed.emit()`, which also works on a disabled button, each button sends its own signal once and no other, and the favours, the tribute, the threat and the log are unchanged.
- The three methods named above pass and check the order of all ten lines: day, tribute, population, food, hunger, threat, freeze, informants, soldiers, nobles.
- Every other existing test passes unchanged, including those in `tests/test_main_screen.gd`.
- By reading: the limit in the texts comes from `Balance.FAVOUR_LIMIT`; the panel calls no `can_call_in_` or `call_in_` method and holds no rule about when a favour can be used.
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner counts a test that stops on a script error as passed, so search for both and say so in the report.
