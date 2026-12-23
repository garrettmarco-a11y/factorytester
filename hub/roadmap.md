# Roadmap

The planner works on the earliest stage that is not finished, and only that one.
A stage is finished when every acceptance line is covered by a merged order in
`hub/ledger/`.

## Stage P: rebuild the prototype in Godot (current)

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

## Stage B: meaningful administration

**Goal:** one resource-linked task that makes an administrative decision matter.

Proposed first feature: a simple food inventory or food-production action. Keep
it narrow: define the resource, task cost and output, completion effect, display,
and tests. No supply-chain simulation in this stage.

Entry: Stage P finished.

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
