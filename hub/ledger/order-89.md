# Order 89: Favour buttons that work: enable them in the status panel and connect them to the main screen

- Type: code
- Maker: builder-1

- Type: code
- Specs: hub/specs/main-screen.md (M1, M2, M9 the messages, M11, M13, M14, M16, M17, part D3 under "Stage D changes", "How the parts connect", "Notes for the builder", T24, T33, T40, T41, T49, T53, T56, T57, T60 to T66, H1 to H4, W9), hub/specs/favours.md (F6 to F8)

## Goal
The player can call in favours. `Call In Garrison`, `Delay Tribute` and `Hold Demand` are enabled exactly when the simulation says the call would be accepted, and pressing one makes the call and refreshes the screen. A refusal because a faction's bank is full says so.

Order 87 built the three lines, the buttons and their signals, with the buttons always disabled. Order 86 built the three `can_call_in_` and the three `call_in_` methods of `GameState`. This order joins them. Do not change the simulation.

**Build**
- `scripts/ui/status_panel.gd`: at every refresh, set `disabled` of each button from its method in the M17 table: `can_call_in_garrison()`, `can_call_in_tribute_delay()`, `can_call_in_tribute_hold()`. The panel does not work the answer out from the favours, the threat or the tribute. Correct the comments that say the buttons stay disabled for now.
- `scenes/main.tscn`: connect the three signals of the status panel to `_on_status_panel_garrison_pressed`, `_on_status_panel_delay_pressed` and `_on_status_panel_hold_pressed`.
- `scripts/main.gd`:
  - The three handlers, as in M17. After game over a press is ignored. Otherwise make the call once, and refresh everything if it returned `true`. If it returned `false`, do nothing. There is no question, no message, no alert check and no change to the clock.
  - The full-bank message of M9. Make the assignment call first, and read the banks and the task's `grant` only after a `false`, to choose the words. The message for an injury comes first.
  - Correct the comment above `_tick`, which says that the alert comes once per tribute. The code there already gives it again after a delay.
  - Bring the rule list at the top up to date.

The spec already holds every expected value. If a value disagrees, look for the fault in the code or the test first. Do not change an expected value or a seed to make a test pass; report the disagreement.

## Scope
Only these files:
- `scenes/ui/status_panel.tscn`
- `scripts/ui/status_panel.gd`
- `tests/test_status_panel.gd`
- `scenes/main.tscn`
- `scripts/main.gd`
- `tests/test_main_screen.gd`

## Done when
- `tests/test_status_panel.gd` checks T56 with every row, on one panel and in the order given, with "enabled" now meaning shown and enabled. The comment there about a later order is gone. T55, T57 and the other tests in the file still pass.
- `tests/test_main_screen.gd` covers T60 to T66 of `main-screen.md`, with every row, whole log and message given there.
- T24, T33, T40, T41, T49 and T53 check what the spec now asks of them, including the favour part of the panel and the three buttons. Every other existing test passes with its expected values unchanged.
- H1 to H4 and W9 were run in a running scene tree with throwaway code that is not committed, as "Checks that need a running scene tree" describes. The report gives the result of each, and confirms that no step printed an error.
- By reading: M1 holds. Nothing in `scripts/ui/` or `scripts/main.gd` sets a field of the simulation, reads `tribute.is_delayed`, or decides for itself whether a favour can be used. The two numbers of favours are read only for the text of a line in the panel and for the text of a refusal in `scripts/main.gd`. The signals are connected in the scene file, not in `_ready`.
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner can count a test that stops on a script error as passed, so search for both and say so in the report.
