# Order 31: Interface: the main screen, and removal of the placeholder

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/main-screen.md

## Goal
The game launches to the real main screen, where the player can assign a subordinate to a task, run the clock and read the completion in the log. This is part 8 of "Parts that can be built separately" in `hub/specs/main-screen.md`: rules M1, M5, the messages in M9, M11 and M12, and the clock table in M3 as it applies to the whole screen. The placeholder `Counter` script and its test are removed in the same order, because the placeholder main scene is the only thing that uses them. Use the method and node names under "How the parts connect" as written, and take the default for each open question.

**Scene**
- Replace the contents of `scenes/main.tscn` and `scripts/main.gd`. The root becomes a `Control` that fills the window, with a dark background behind everything.
- From top to bottom: the heading `GRIMDARK SYSTEM ADMIN`; a row with the status panel on the left and the clock controls on the right; then the tabs, filling the rest.
- Instance the merged scenes from `scenes/ui/`. Do not copy or change them.
- Nodes with "Access as Unique Name" on: `%StatusPanel`, `%ClockPanel`, `%Tabs` (`TabContainer`), `%ResourcesTab`, `%SubordinatesTab`, `%TasksTab`, `%EventsTab`, `%MessageDialog` (`AcceptDialog`) and `%NewGameDialog` (`ConfirmationDialog`).
- The tab titles are `Resources`, `Subordinates`, `Tasks` and `Events Log`, in that order, with Resources open at launch. They differ from the node names, so set them explicitly.
- `%NewGameDialog` has the title and text in M5 and buttons `Yes` and `No`.
- `scenes/ui/theme.tres` is the dark theme, set on the root. It defines the label variations `HeadingLabel` and `NameLabel`, which the merged tabs already use, so that headings and names stand out. Use `HeadingLabel` for the main heading too.

**Script**
- The main screen owns the generator, the game (`game`), the `TickClock` (`clock`) and the two dialogs.
- `start(rng: RandomNumberGenerator) -> void` makes the game with this generator and refreshes everything. `_ready` makes one generator, calls `randomize()` on it once and passes it to `start`. New Game passes the same generator to the new `GameState` and never reseeds it.
- `_process(delta)` does one tick and refreshes if `clock.advance(delta)` is `true`.
- Single Tick does one tick and refreshes. It does not touch the clock, so the current wait goes on unchanged.
- Play/Pause and the speed buttons change the clock and refresh only the clock controls.
- New Game asks first. No, or closing the question, changes nothing. Yes calls `clock.stop()`, makes the new game and refreshes. The chosen speed, the open tab and the two assignment choices are kept.
- Assign follows the table in M9. With either id empty, the simulation is not called. After a success, refresh first and then show the message, using display names. After a refusal or a missing choice, do not refresh.
- The clock keeps running while a message or the New Game question is open.
- The only calls that change the game are the three in M1. The screen never sets a field of a simulation object and never judges for itself whether an assignment is allowed.
- Leave out the "Insufficient materials" pop-up and everything else under "Left out" in the spec.
- Follow "Notes for the builder" in the spec. In the tests `_ready` does not run: look nodes up when they are used, connect signals in the scene file, and set a dialog's title and text before opening it, which happens only if `is_inside_tree()`.

**Removal**
- Delete `scripts/counter.gd`, `scripts/counter.gd.uid`, `tests/test_counter.gd` and `tests/test_counter.gd.uid`. This order approves removing those four tests. No other test may be removed or changed.

## Scope
Only these files, plus the `.uid` file Godot makes for each new script:
- `scenes/main.tscn`
- `scripts/main.gd`
- `scenes/ui/theme.tres`
- `tests/test_main_screen.gd`
- the four `Counter` files listed above, to delete

Do not change `project.godot`, `scripts/sim/`, `scripts/ui/`, the merged panel and tab scenes, or any other test. If a merged part has a fault that stops this order, leave it as it is and report the fault and how to reproduce it.

## Done when
- `tests/test_main_screen.gd` covers T24 to T28 of `hub/specs/main-screen.md` with the steps and expected results given there. Each test method or failure message names the spec test it covers.
- T24 checks the tab titles, the open tab and all the launch texts the spec lists.
- T25 checks every step of the clock table on one screen, including that Single Tick does not restart the wait.
- T26 checks both answers to the New Game question, that the Tasks tab stays open, and that the speed is kept.
- T27 checks the title and text of the message for all six rows, and that the day and the log do not change.
- T28 checks every column after each of the five calls, the exact log, and the refusal at the end.
- A test shows that New Game goes on with the same generator: after `start` with seed 2 and a confirmed New Game, the subordinates match those of the second of two `GameState` objects made in a row from another generator with seed 2.
- A test shows that the assignment choices are kept after New Game.
- A test checks the main heading and that the theme defines `HeadingLabel` and `NameLabel` as variations of `Label`.
- Each test instantiates `scenes/main.tscn`, does not add it to the tree, and calls `free()` on it at the end. The test output has no script errors.
- `godot --headless --quit-after 60` starts the game and ends with no errors in its output. The output is in the report.
- The launch, `_ready`, both dialogs opening and closing, and the walkthrough in T28 were also tried in a running scene tree with throwaway code, which is not committed. The report says what was tried and what happened.
- No file under `scripts/`, `scenes/` or `tests/` refers to the `Counter` class or `counter.gd`, and the import after the removal gives no errors.
- Reading `scripts/main.gd` shows that it holds no rules and makes only the three calls in M1 to change the game.
- Behaviour agrees with `GDSAGui` in `reference/grimdark_system_admin.py`, apart from what the spec changes or lists under "Left out".
- The report lists P1 to P8 of the spec as left for a person to look at in a window, and does not claim them as checked unless they were.
- No file outside the scope is changed.
- The checks in the top-level README pass, including all remaining tests, and their output is in the report.
