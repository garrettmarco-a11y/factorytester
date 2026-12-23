# Roadmap

The planner works on the earliest stage that is not finished, and only that one.
A stage is finished when every acceptance line is covered by a merged order in
`hub/ledger/`.

## Stage P: rebuild the prototype in Godot (finished)

**Goal:** the Godot build does everything the Python prototype in `reference/`
does, with the rules covered by headless tests.

Order of work:

1. **Specs first.** One spec per rule area, written from `reference/grimdark_system_admin.py`:
   dice pools and rolls; subordinates and needs; tasks (assignment, progress,
   completion, release); resources; the daily tick; Imperial tribute; random events.
2. **Simulation, with no interface.** Plain GDScript classes under `scripts/sim/`
   that extend `RefCounted` and never touch the scene tree.
3. **Interface.** Godot `Control` scenes that call the simulation and show its
   state: clock with play/pause and speed, subordinates, tasks, resources, log.
4. **Remove the placeholder** `Counter` script, its test, and the placeholder scene.

Acceptance:

- Each of the five tests in `reference/test_game_state.py` has a Godot test that checks the same rule.
- The simulation runs a tick with no scene loaded.
- All randomness goes through one `RandomNumberGenerator` passed into the simulation, so a test can fix the seed.
- With the same sequence of rolls, the Godot simulation and the Python prototype reach the same task progress, resources and tribute state.
- The game launches to a screen where the owner can assign a subordinate to a task, run the clock, and read the completion in the log.

Out of scope for Stage P: any rule the prototype does not have, balance changes, save and load.

Finished on 2026-12-23: every step is merged and the owner has launched and run
the build. The full playtest guide has not been filled in yet; faults it finds
become orders in Stage Q.

## Stage Q: first changes after the playtest (current)

**Goal:** the six changes listed under "Changes from the prototype" in
`hub/decisions.md`, and nothing else.

Order of work:

1. **Revise the specs first.** `imperial-tribute.md`, `daily-tick.md` and
   `main-screen.md` state the new behaviour and move the matching open questions
   out. Where a recorded parity scenario depends on the old behaviour (Scenario B
   in `daily-tick.md` misses a tribute and plays on), the spec says how the
   scenario changes.
2. **Simulation.** The failed-tribute rule, with its tests.
3. **Interface.** Default speed, the paused indicator and button, the full log,
   the game-over state, the low Materials alert, and the `1 day` wording.

Acceptance:

- A new game starts paused with Slow chosen. Pressing Play runs the clock at Slow.
- While paused, the indicator reads `Speed: <speed> (paused)` and the chosen speed's button is marked.
- The Events Log shows every entry and scrolls back to the first. A player who has scrolled up is not moved by a tick; a player at the end still sees each new entry.
- When a tribute cannot be paid, the game is over: `advance_tick` changes nothing from then on and makes no draws, the clock stops, a message is shown, and Play, the speed buttons, Single Tick and Assign do nothing. New Game starts a fresh game. The tabs and log can still be read.
- When the countdown reaches 3 days with Materials below the amount due, one pop-up appears and the clock pauses. It does not appear again before that tribute is handled.
- One day left reads `1 day`.
- Every test still passes, and tests that recorded the old behaviour are updated in the same order that changes it.

Out of scope for Stage Q: need fulfilment, log tags or filters, balance changes,
and any other difference from the prototype.

## Stage B: meaningful administration

**Goal:** one resource-linked task that makes an administrative decision matter.

Proposed first feature: a simple food inventory or food-production action. Keep
it narrow: define the resource, task cost and output, completion effect, display,
and tests. No supply-chain simulation in this stage.

Entry: Stage Q finished.

## Stage C: interconnected pressures

Candidates: population contentment; a security threat or instability; a recurring
financial or Imperial obligation; consequences that connect resources and agent
actions. Add a system only when the player can understand its inputs,
consequences and feedback.

## Stage D: institutions and ideology

Candidates: orthodoxy and heresy; Imperial Senate or noble political
relationships; more nuanced tribute, budget and political pressures.

## Stage E: hidden systems and narrative revelations

Hidden information, concealed systemic causes, and a possible AGI-related
revelation. Out of scope until the core administrative loop supports them.

## Milestone policy

Each stage has a short player-visible goal, a bounded scope, acceptance lines,
tests for the underlying rules, and a playable build at the end. Do not start a
stage because its features are described here; the owner opens each stage.
