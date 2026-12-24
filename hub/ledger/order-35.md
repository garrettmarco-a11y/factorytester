# Order 35: Revise the main screen spec for the Stage Q changes

- Type: spec
- Maker: analyst-1

- Type: spec
- Spec: hub/specs/main-screen.md

## Goal
`hub/specs/main-screen.md` states the Stage Q behaviour of the interface, so that builders can change the screen and its tests from it. The authority is "Changes from the prototype" in `hub/decisions.md` and Stage Q in `hub/roadmap.md`. Where the behaviour differs from `reference/`, say so and cite the decision.

`hub/specs/imperial-tribute.md` and `hub/specs/daily-tick.md` are being revised at the same time in another order. That order defines these names; use them exactly:
- `ImperialTribute.failed: bool`: `true` once a tribute has been missed.
- `GameState.is_game_over() -> bool`: returns `tribute.failed`. After that, `advance_tick` changes nothing.
- `ImperialTribute.is_low_materials_alert(stockpile: ResourceStockpile) -> bool`: `true` when `days_until_due` is exactly 3 and Materials are below `amount`.
- On a miss the countdown stays at 0, and the existing missed line is the last line in the log.

**Behaviour to specify**
1. **Default speed.** At launch and after a confirmed New Game the clock is paused with Slow chosen, and Play runs it at Slow. New Game therefore no longer keeps the last speed. The open tab and the assignment choices are still kept. Decide what happens to `TickClock.Speed.NONE`, taking the simplest option.
2. **Chosen speed while paused.** The indicator reads `Speed: <speed> (paused)`, for example `Speed: Slow (paused)`. The chosen speed's button is marked the same way paused as running: it is disabled. While running, the indicator is unchanged.
3. **Full log.** Every entry is shown and can be scrolled back to the first. If the view is at the end before a refresh, it follows the newest entry. If the player has scrolled up, the same lines stay in view. Cover the first opening of the tab, ticks that happen while the tab is hidden (both when it was at the end and when it was scrolled up), a log shorter than the view, and New Game, after which the view follows the end again.
4. **Game over.** After each tick, if `game.is_game_over()` is `true`, the clock stops and a message says that the tribute was not paid and the game is over. Give its exact title and text. Play, the speed buttons, Single Tick and Assign do nothing, and their buttons are disabled. The handlers also ignore the press, because tests can emit `pressed` on a disabled button; an ignored Assign shows no message. New Game still works and enables everything again. Tabs and the log can still be read and scrolled. The message appears once. Specify how the clock controls and the Tasks tab learn that the game is over, including any changed method signature, without either of them holding a rule.
5. **Low Materials alert.** After each tick, automatic or by hand, the screen asks `is_low_materials_alert`. If it is `true`, the clock pauses, keeping the chosen speed, and one pop-up appears. Give its exact title and text, which name the days left, the amount due and the Materials held. The check is made only after a tick, not after an assignment or New Game, so it appears once per tribute. Play goes on afterwards as usual.
6. **Wording.** One day left reads `1 day`. Every other number, including 0, reads `days`.

**Windows that overlap.** The clock can run while an assignment message or the New Game question is open, so the alert or the game-over message can come due while another dialog is showing. Say what the player sees in each case. Check in Godot 4.8 what happens when a second dialog opens over an open one, and choose the simplest behaviour in which neither message is lost and no error is printed. Say also what happens when New Game is confirmed while such a message is waiting.

**Also revise**
- "What the player sees", M1 to M5, M9 to M11, the edge cases, "Left out" (the insufficient materials pop-up), "How the parts connect", "Notes for the builder", tests T1 to T28 where they change, P1 to P8, and the walkthrough for a person.
- "Parts that can be built separately": add a table of the Stage Q changes as parts, each with its rules, the files it changes, the existing tests it breaks and must update, and what must be merged first. Parts meant to be built side by side must not share a file. Remember that `tests/test_main_screen.gd` also checks clock and status texts, so a change to those panels can break it.
- Take answered questions out of "Open questions". List the choices above that the owner has not made (New Game goes back to Slow, the disabled button as the mark, the message texts, overlapping windows), each with its default.

## Scope
Only `hub/specs/main-screen.md`. No other spec, no game files and no tests.

## Done when
- Each Stage Q acceptance line in `hub/roadmap.md` that concerns the interface has a rule and a test, and the report lists which rule and test cover which line.
- No rule, table, test or walkthrough step in the file still states the old behaviour (`Speed: Paused`, no speed chosen at launch, the 50-entry limit, always scrolling to the end, `1 days`, a countdown that never shows 0), except where it is described as replaced.
- The M3 clock table covers every control in three states: paused, running and game over.
- Exact titles and texts are given for the alert and the game-over message, and tests compare them whole.
- Tests with exact steps and expected results cover: launch and Play at Slow; New Game after Fast was chosen; the indicator and buttons for each speed, paused and running; logs of 0, 51 and 200 entries; `0 days`, `1 day` and `2 days`; the alert at 3 days with 29 and with 30 Materials, from the clock and from Single Tick, and no second alert on the next tick; game over followed by each blocked control, with the day, log and assignments unchanged; and New Game after game over.
- For scrolling, the spec separates what the headless runner can check from what needs a running scene tree. It gives steps for both, and a note for the builder on a method that was tried in Godot 4.8 with throwaway code that is not committed.
- Expected values that depend on a seed were obtained by running the game, and the report says how. Tests that need the new simulation members say so, and any value that could not be run yet is named in the report.
- The screen still holds no rules: it only reads `is_game_over()` and `is_low_materials_alert()`, and M1's three calls remain the only ones that change the game.
- Nothing is added beyond the six changes: no log filters or tags, no need fulfilment, no balance changes.
- Only the file in scope is changed, and the checks in the top-level README pass, with their output in the report.
