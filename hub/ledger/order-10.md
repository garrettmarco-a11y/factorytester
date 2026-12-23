# Order 10: Spec: the main screen

- Type: spec
- Maker: analyst-1

- Type: spec

## Goal
`hub/specs/main-screen.md` states what the player sees and can do in the Godot build, matching the prototype's window.

Read from `reference/grimdark_system_admin.py`: the `GDSAGui` class.

Cover:
- Status: the day, and the tribute countdown with its amount, with a warning mark at 3 days or fewer.
- The clock: Play/Pause, Slow (2 seconds per tick), Normal (1 second), Fast (0.5 seconds), Single Tick, and the speed indicator. State what each control does while running and while paused, including that changing speed while running restarts the wait for the next tick and that the active speed's button is disabled while running.
- The starting state: no speed is chosen, so Play does nothing until the player picks one. Keep this and list it as an open question.
- New Game: asks for confirmation, stops the clock, resets the game and keeps the last chosen speed.
- The four tabs: Resources, Subordinates, Tasks and Events Log. List every piece of information each one shows, the text format, and when it is left out, such as a subordinate with no need or a task with nobody assigned.
- Assigning: choose a subordinate and a task, press Assign, and the message for success, for refusal and for a missing choice.
- The log view shows the latest 50 entries, oldest first, scrolled to the end.
- The display refreshes after each tick, each successful assignment and a new game.
- The "Insufficient materials for Imperial tribute" popup can never appear, because the counter is always reset before the check in `_advance_tick`. Leave it out and list it as an open question.
- The interface calls the simulation and shows its state. It holds no rules.

Use Godot `Control` nodes. Exact colours, fonts and pixel sizes are not required beyond a readable dark theme. Plain text may replace emoji.

Leave to other specs: every rule about what a tick, a roll or an assignment does (`daily-tick.md`, `dice-pools.md`, `subordinates.md`, `tasks.md`, `resources.md`, `imperial-tribute.md`, `random-events.md`).

## Shared conventions (the same in every Stage P spec)
- Simulation classes are `RefCounted`, in `scripts/sim/`: `DicePool`, `Subordinate`, `SimTask`, `ResourceStockpile`, `ImperialTribute`, `RandomEvents`, `GameState`.
- One `RandomNumberGenerator` is passed in. Python `random.randint(a, b)` becomes `rng.randi_range(a, b)`; `random.random()` becomes `rng.randf()`; `random.choice(items)` becomes one `rng.randi_range(0, items.size() - 1)` used as an index.
- Subordinates, tasks and events have an internal id separate from the display name. Logic uses ids; log and screen text use display names.
- Describe only what the prototype does. Oddities and possible improvements go under "Open questions", not in the rules.
- Other specs are being written at the same time. Refer to them by file name and do not restate their rules.

## Scope
`hub/specs/main-screen.md` only.

## Done when
- The file has sections for what the player sees, rules, edge cases, how to test, and open questions.
- Every control and display in `GDSAGui` is either described or listed as left out with a reason, citing the function it came from.
- A table gives the result of each clock control in each state: no speed chosen, paused with a speed chosen, and running.
- The test section separates what a headless test can check from what a person must look at.
- It includes one full walkthrough: launch, assign a subordinate to `Test Action: Administrative Audit`, run the clock for five ticks, and read the completion in the log.
- The spec names the parts of the screen that could be built as separate orders without sharing files.
- No other file is changed, and the checks in the top-level README pass.
