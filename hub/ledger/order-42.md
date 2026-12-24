# Order 42: Main screen: game over, the low Materials alert, and messages that wait

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/main-screen.md (rules M1, M3, M4, M5, M9, M11, M13, M14 and M15; tests T29 to T35; checks W1 to W6; parts Q4 and Q5 under "Stage Q changes")

## Goal
The screen reacts to a failed tribute and to low Materials. This order does parts Q4 and Q5 of the spec together, because Q5's tests need Q4. Everything else they need is merged: the simulation members, and the clock panel's `game_over` argument.

**Tasks tab (Q4)**
- `refresh(game)` disables `%AssignButton` when `game.is_game_over()` is `true`, and enables it otherwise. The two boxes stay usable and keep their choices. The tab still reports every press.

**Main screen (Q5)**
- After each tick, automatic or by hand, ask `game.is_game_over()` and `game.tribute.is_low_materials_alert(game.resources)`. If either is `true`, pause the clock with `clock.stop()`, refresh everything, then show the message. Use the exact titles and texts in M13 and M14.
- Ask the alert question only after a tick, never after an assignment, Play, a refresh or New Game.
- Pass the real `game.is_game_over()` answer to the clock panel's `refresh`.
- After game over, ignore Play/Pause, the speed buttons, Single Tick and Assign if their signals arrive anyway: change nothing, refresh nothing, show no message. New Game still works.
- Every message, including the assignment messages, goes through a list of waiting messages and `show_waiting_message() -> void`, as described under "How the parts connect". Only one window is open at a time, and no message replaces another.
- `start(rng)` also empties that list, so a confirmed New Game throws away messages about the old game.
- Connect `visibility_changed` of both dialogs to `show_waiting_message` in the scene file as a deferred connection (`flags=3`). "Notes for the builder" in the spec explains why.

The screen holds no rules. It does not work out either answer from the days left or the Materials held, and the three calls in M1 stay the only ones that change the game. Take the default for each open question in the spec.

## Scope
Only these files:
- `scripts/ui/tasks_tab.gd`
- `tests/test_tasks_tab.gd`
- `scripts/main.gd`
- `scenes/main.tscn`
- `tests/test_main_screen.gd`

Do not change `scripts/sim/`, the other panels and tabs, or any balance number. If a merged part has a fault that stops this order, leave it alone and report how to reproduce it.

## Done when
- `tests/test_tasks_tab.gd` covers T29.
- `tests/test_main_screen.gd` covers T30 to T35 with the spec's exact steps and values. Titles and texts are compared whole. Each test method or failure message names the spec test it covers.
- T30 covers 23 and 24 starting Materials, each with the running clock and with Single Tick.
- T31 shows that the alert comes once per tribute, and comes again for the next tribute.
- T32 and T33 show that after a missed tribute each blocked control leaves the day, resources, log, tab texts, clock and `game.rng.state` unchanged and shows no message, even when its `pressed` signal is emitted.
- T34 shows that No leaves the game over, and that Yes starts a fresh game, paused at Slow, with every control working.
- T35 covers every row of its table.
- T17 to T28 still pass, and no existing check is weakened or removed.
- The builder has run W1 to W6 from "Checks that need a running scene tree" with throwaway code that is not committed. The report gives the result of each one and says whether any error was printed. If a check could not be run, the report says so.
- `godot --headless --quit-after 60` starts the game and ends with no errors in its output. The output is in the report.
- The "By reading the code" check in the spec holds for `scripts/main.gd` and `scripts/ui/tasks_tab.gd`.
- The report lists P1 to P8 of the spec as left for a person to look at in a window, and does not claim them as checked unless they were.
- Only the files in scope are changed. The checks in the top-level README pass, with their output in the report.
