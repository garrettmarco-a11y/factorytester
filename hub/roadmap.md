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

## Stage Q: first changes after the playtest (finished)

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

Finished on 2026-12-23: all six changes are merged and the owner has played them.
Game over and the low Materials alert could not occur with the prototype's
numbers; Stage B changes the numbers so that they can.

## Stage B: the city eats, tasks pay, tribute climbs (current)

**Goal:** where the player puts three subordinates decides how long the
administration lasts. The rules are under "Stage B" in `hub/decisions.md`.

Order of work:

1. **Specs first.** Revise `tasks.md`, `resources.md`, `imperial-tribute.md`,
   `daily-tick.md` and `main-screen.md`, and say what becomes of the parity
   scenarios now that the rules leave the prototype behind.
2. **Simulation.** Repeatable paying tasks, population and food, the famine
   ending, the climbing tribute, and the balance numbers gathered in one place.
3. **Interface.** Population and food on screen, the new task list, payouts in
   the log, and a game-over message that says whether tribute or famine ended it.

Acceptance:

- A new game lists `Foundry Quota`, `Hydroponics Harvest` and `Test Action: Administrative Audit`, and no other task.
- Finishing `Foundry Quota` adds 12 Materials; finishing `Hydroponics Harvest` adds 12 Biologics. Each writes a log line naming the payout, frees the subordinate, and goes back to 0% in the task list, ready to be assigned again.
- The status panel shows the population, 4,000. Each day the population eats 4 Biologics.
- On a day when Biologics are short of what the population eats, what is left is eaten, the log says the city went hungry, and the day counts as a hungry day. A day with full rations sets the count back to 0.
- Three hungry days in a row end the game. The game-over message says the city starved, and differs from the failed-tribute message.
- The first tribute is 30 Materials, handled on Day 8. After each paid tribute the next falls due 10 days later and is 10 Materials larger.
- Every balance number in this stage (payouts, progress needed, population, food per head, tribute amount, interval and growth, hungry-day limit) is a named constant in one script.
- Over 200 games with fixed seeds, a test shows: with nobody assigned, the game ends in famine with a median day between 13 and 18; with the simple policy below, no game ends before Day 40 and the median is past Day 80. The policy: best Logistics dice on `Foundry Quota`, second best on `Hydroponics Harvest`, the third on Harvest when fewer than 6 days of food are left and on Quota otherwise.
- Every test still passes. Tests and recorded tables that depend on rules this stage changes are updated in the order that changes the rule.

Out of scope for Stage B: Security and Intelligence tasks, Minerals having a
use, a changing population, experience for subordinates, unlocks, improvements,
trading, need fulfilment, a win condition, and any change to the clock's speeds.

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
