# Order 34: Revise the tribute and daily tick specs: a failed tribute ends the game

- Type: spec
- Maker: analyst-1

- Type: spec
- Specs: hub/specs/imperial-tribute.md and hub/specs/daily-tick.md

## Goal
Both specs state the Stage Q behaviour for a failed tribute, and the simulation's part of the low Materials alert, so that a builder can change `scripts/sim/` and its tests from them. The authority is "Changes from the prototype" in `hub/decisions.md` and Stage Q in `hub/roadmap.md`. Where the behaviour differs from `reference/`, say so and cite the decision.

`hub/specs/main-screen.md` is being revised at the same time in another order. That order relies on the names and behaviour below, so use them exactly.

**Fixed names**
- `ImperialTribute.failed: bool`: `false` in a new game. `handle` sets it to `true` on a miss.
- `GameState.is_game_over() -> bool`: returns `tribute.failed`. There is no second flag.
- `ImperialTribute.is_low_materials_alert(stockpile: ResourceStockpile) -> bool`: `true` when `days_until_due` is exactly 3 and Materials are below `amount`. It changes nothing and makes no draws.

**Failed tribute**
- Nothing is taken. The existing missed log line is kept word for word.
- `days_until_due` is not reset. In normal play it stays at 0. The 7-day grace period is gone.
- The tick ends at once after the missed line: the random event check is not made, so that tick has no event draws. The missed line is the last line the log ever gets.
- Every later call to `advance_tick` changes nothing at all (day, countdown, tasks, subordinates, resources, log) and makes no draws.
- `assign_subordinate_to_task` is unchanged in the simulation. The screen is what blocks Assign after game over.
- A new `GameState` is a fresh game that is not over.

**Low Materials alert**
- The screen asks `is_low_materials_alert` once after each tick, when the tick is complete, so that day's income and event count. The countdown is 3 after only one tick per tribute, so the alert comes at most once per tribute and needs no stored flag. Falling short later, at 2 days or 1 day, gives no alert.

**What to revise**
- `imperial-tribute.md`: the introduction, "What the player sees", the class shape, R5, R7, R9, the edge cases, and tests T3, T4, T5 and T8 to T11, plus anything else that assumes play goes on after a miss. Add rules and tests for `failed` and for the alert.
- `daily-tick.md`: the G4 step table, G5, the draw table notes, the edge cases ("Failed tribute", "No last day"), and the tests. Add a rule and tests for game over.
- Scenario B in `daily-tick.md` misses a tribute on tick 7 and plays on. Say how it changes. Recommended: one scenario keeps the recorded ticks up to the failure and then shows that further ticks change nothing, and a second scenario keeps the coverage that would otherwise be lost (every random event kind that Scenario B now covers, the need bonus, completion followed by a new assignment, the progress cap). Say where the result matches the prototype and where it stops matching, including the event draw that is no longer made on the failing tick.
- Check every other multi-tick test in the two specs for a tribute that would now be missed, in particular daily-tick T8 (40 ticks) and T9 (200 ticks). Change the setup of any that would end early, for example by setting Materials before each tick.
- Take answered questions out of "Open questions". List the choices above that the owner has not made (the tick ends at once, the countdown stays at 0, the missed line's text is kept, the alert is judged at the end of the tick), each with its default.

## Scope
Only `hub/specs/imperial-tribute.md` and `hub/specs/daily-tick.md`. No other spec, no game files and no tests. If another spec contradicts the new rule, name the place in the report and leave it alone.

## Done when
- Both specs use the three fixed names with the meanings above, and agree with each other.
- No sentence in either file still says that a miss resets the countdown to 7, that the game goes on after a miss, or that the counter is always above 0 when a tick returns, except where the prototype's old behaviour is described as replaced.
- Each changed rule says that it differs from `reference/` and cites `hub/decisions.md`.
- The failing tick is fully specified: step order, draws made, log lines, and every field afterwards.
- There are tests with exact expected values for: a miss at 29 Materials and a payment at 30; ten further ticks after a miss, with every field and `rng.state` unchanged; the missed line being last in the log; and a new `GameState` after a game over.
- There are tests for the alert with the countdown at 4, 3, 2 and 1, and with Materials at 29, 30 and 31 when it is 3. One whole-tick test shows that it is `true` after exactly one tick of a tribute period.
- Every number in a new or changed scenario table was obtained by running it, in Godot 4.8 or by the recording method in `daily-tick.md`, using throwaway code that is not committed. The report says how. Numbers that could not be run are named as such.
- The specs name the existing test methods in `tests/test_imperial_tribute.gd` and `tests/test_daily_tick.gd` that record the old behaviour and must change in the code order.
- Payment, the starting values, the amount, and the order of steps on a day without a miss are unchanged.
- Only the two files in scope are changed, and the checks in the top-level README pass, with their output in the report.
