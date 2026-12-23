# Order 7: Spec: the daily tick

- Type: spec
- Maker: analyst-1

- Type: spec

## Goal
`hub/specs/daily-tick.md` states what `GameState` holds, what one tick does and in what order, and how the Godot simulation is shown to match the prototype.

Read from `reference/grimdark_system_admin.py`: `GameState.__init__`, `GameState.advance_tick`.

Cover:
- The contents and starting values of `GameState`, including day 1, an empty log and an empty completed list.
- A new game: the prototype constructor makes the subordinates, and the interface then adds the four starting tasks. State how a caller gets a full new game and how a test gets a state with its own subordinates and tasks.
- The exact order within a tick: the day goes up, the tribute counter goes down, tasks are worked in list order, completed tasks are removed, resources are generated, tribute is handled if due, then the random event check runs.
- What follows from that order, for example: log lines carry the new day number, that day's income counts towards tribute, and an event cannot affect a tribute handled the same day.
- The log: plain text entries, oldest first, never trimmed by the simulation.
- One table of every random draw in a tick, in order, marking the conditional ones. Name the spec that owns each step.
- How to check parity: a method for giving the Python prototype and the Godot simulation the same sequence of rolls and comparing task progress, resources and tribute state after each tick. The checks do not run anything in `reference/`, so the method must work from recorded expected values. Do not assume that a script can override the built-in methods of `RandomNumberGenerator`.
- A tick runs with no scene loaded.

Leave to other specs: the details inside each step (`tasks.md`, `resources.md`, `imperial-tribute.md`, `random-events.md`), and play, pause and speed (`main-screen.md`).

## Shared conventions (the same in every Stage P spec)
- Simulation classes are `RefCounted`, in `scripts/sim/`: `DicePool`, `Subordinate`, `SimTask`, `ResourceStockpile`, `ImperialTribute`, `RandomEvents`, `GameState`.
- One `RandomNumberGenerator` is passed in. Python `random.randint(a, b)` becomes `rng.randi_range(a, b)`; `random.random()` becomes `rng.randf()`; `random.choice(items)` becomes one `rng.randi_range(0, items.size() - 1)` used as an index.
- Subordinates, tasks and events have an internal id separate from the display name. Logic uses ids; log and screen text use display names.
- Describe only what the prototype does. Oddities and possible improvements go under "Open questions", not in the rules.
- Other specs are being written at the same time. Refer to them by file name and do not restate their rules.

## Scope
`hub/specs/daily-tick.md` only.

## Done when
- The file has sections for what the player sees, rules, edge cases, how to test, and open questions.
- The step order and the draw table agree with `GameState.advance_tick` line by line.
- The test section includes a check of the step order, a check that the same seed gives the same result twice, and a parity scenario of at least 8 ticks that reaches a tribute.
- The parity method is described in enough detail for a builder to carry out without further decisions.
- No other file is changed, and the checks in the top-level README pass.
