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

## Stage B: the city eats, tasks pay, tribute climbs (finished)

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

Finished on 2026-12-24: every acceptance line has merged work and the stage is
promoted to `main`.

## Stage C: threats you can see coming (finished)

**Goal:** Security matters. Riots and raids form, count down and strike unless a
subordinate is sent to stop them. The rules are under "Stage C" in
`hub/decisions.md`.

Order of work:

1. **Specs first.** A new `threats.md`; revise `random-events.md` (two events
   retired), `tasks.md` (response tasks), `subordinates.md` (injury),
   `daily-tick.md` (where threats fall in the day, and the balance check) and
   `main-screen.md`.
2. **Simulation.** Threats, response tasks, raids, riots that last, injury, the
   work freeze, and the new numbers in `scripts/sim/balance.gd`.
3. **Interface.** The current threat and its countdown on screen, the response
   task in the Tasks tab, injured subordinates marked, and log lines for every
   threat event.

Acceptance:

- At most one threat exists at a time. While none exists, each day has an 8% chance of one forming, or 24% on a hungry day.
- A new threat is a raid or a riot with equal chance, or a riot three times in four on a hungry day. A raid is an underhive gang or outland bandits with equal chance. Three threats in ten are large.
- A threat is announced in the log when it forms, and the screen shows its kind, size and days until it strikes: 3 for a small threat, 4 for a large one.
- Each threat adds a Security task needing 12 progress (small) or 24 (large). Several subordinates may work it. Reaching the progress before the strike averts the threat: it is removed, with a log line, and the subordinates are freed.
- A raid that strikes takes 15 (small) or 30 (large) of its resource, or all that is left if there is less: Biologics for the gang, Materials for the bandits. Then it and its task are gone.
- A riot that is not averted breaks out and lasts until its task is finished. Each day it lasts, exactly one of these happens: food is destroyed (half the time), work is frozen (35%), or a subordinate is injured (15%).
- Food destroyed is 6 Biologics for a small riot or 10 for a large one, plus 2 for each earlier day the riot has lasted.
- A work freeze stops paying tasks from advancing for one day. Response tasks still advance.
- An injured subordinate is taken off their task and cannot be assigned for 3 days. The Subordinates tab shows who is injured and for how long.
- The `food_riots` and `equipment_malfunction` random events no longer occur. The other three remain, equally likely.
- Every number above is a named constant in `scripts/sim/balance.gd`.
- Over 200 games with fixed seeds, a test shows: with Stage B's simple policy and no threat ever answered, the median last day is between 25 and 60 and most games end in famine; with the same policy plus "the uninjured subordinate with the best Security dice works the response task whenever one exists", the median is past Day 80 and at least 70% of threats are averted.
- Every test still passes. Tests and recorded tables that depend on rules this stage changes are updated in the order that changes the rule.

Out of scope for Stage C: more than one threat at a time, patrols or any other
prevention, other kinds of raid, riots that depend on who riots or where, any
reward for averting a threat, Intelligence tasks, factions, and warnings longer
than 3 or 4 days.

Entry: Stage B finished.

Finished on 2026-12-24: every acceptance line has merged work. Measured over 200
games: threats ignored, median last day 40.5; threats answered, median 98 with
76.9% averted.

## Stage D: favours and informants (current)

**Goal:** Intelligence matters. Informants give earlier warning of threats, and
favours from two factions can be banked and called in. The new tasks appear as
the game goes on, not on Day 1. The rules are under "Stage D" in
`hub/decisions.md`.

Order of work:

1. **Specs first.** A new `favours.md` (unlocking, informants, the two factions,
   earning and calling in); revise `tasks.md`, `threats.md`,
   `imperial-tribute.md`, `daily-tick.md` (including the balance check) and
   `main-screen.md`.
2. **Simulation.** Unlocks, the informant network, favours and their effects, and
   the new numbers in `scripts/sim/balance.gd`.
3. **Interface.** New tasks appearing with a log line, informants and banked
   favours on the status panel, and buttons to call favours in.

Acceptance:

- A new game shows only the Stage C tasks. `Informant Network` appears when the first threat forms; `Court the Garrison` when the first threat is over, averted or not; `Court the Noble Houses` when the first tribute is paid. Each arrival writes a log line.
- All three are Intelligence tasks that repeat and may be shared by several subordinates.
- Finishing `Informant Network` (10 progress) makes informants active for 15 days, counted from that day even if they were already active. A threat that forms while they are active is announced with 3 more days before it strikes: 6 for a small threat, 7 for a large one. The status panel shows whether informants are active and for how many days.
- Finishing `Court the Garrison` (15 progress) banks one soldiers' favour. Finishing `Court the Noble Houses` banks one nobles' favour; it needs 20 progress the first time and 10 more each time after. At most 2 favours of each faction can be banked, and a faction's task cannot be assigned while its bank is full.
- A soldiers' favour can be called in only while a threat exists. It adds 12 progress to the response task at once, and if that finishes the task the threat is averted or the riot put down at once.
- A nobles' favour can be called in in two ways. Delay: the tribute falls due 5 days later; at most once for each tribute. Hold: the next tribute paid does not make the amount grow; at most one hold can be waiting.
- After a tribute is delayed, the low Materials alert is given again when the new countdown reaches 3 days with Materials still below the amount due. `favours.md` and `main-screen.md` are corrected to say so before the interface is built.
- The status panel shows the banked favours of each faction once its task has appeared, and a button for each way of calling one in, enabled only when it can be used. Calling one in writes a log line.
- Every number above is a named constant in `scripts/sim/balance.gd`.
- Over 200 games with fixed seeds, a test shows, against Stage C's "threats answered" policy as the baseline: adding "the third Logistics subordinate works `Informant Network` whenever informants have fewer than 3 days left, at least 6 days of food remain and they are not answering a threat" averts at least 85% of threats; and adding instead "that subordinate works `Court the Noble Houses` under the same conditions while fewer than 2 favours are banked, and a favour is called in to hold the demand whenever none is waiting" gives a median last day at least 30 days later than the baseline.
- Every test still passes. Tests and recorded tables that depend on rules this stage changes are updated in the order that changes the rule.

Out of scope for Stage D: the workers and the church, relations that go wrong,
standing levels, warning of events other than threats, more than one threat at a
time, and any reward for a subordinate.

Entry: Stage C finished.

## Later stages, in no fixed order

- **More threats at once.** First one threat of each type at the same time; then how several of the same type could work.
- **More kinds of raid:** Xeno incursions, aggression from noble houses and other high-born rivals, spies and saboteurs.
- **Riots that depend on who riots and where.**
- **Prevention:** patrols that lower the odds of a threat forming.
- **The other factions:** diplomacy with the workers and the church, each with its own favour. Neglected or offended factions causing trouble, which connects to riots that depend on who riots.
- **Intelligence revealing events other than threats,** once there are events worth preparing for.
- **Task rewards beyond payouts:** experience for subordinates, unlocks, improvements. Need fulfilment.
- **Interconnected pressures:** population contentment and a changing population.
- **Institutions and ideology:** orthodoxy and heresy; Imperial Senate politics; more nuanced tribute and budget pressures.
- **Hidden systems and narrative revelations,** including a possible AGI-related revelation. Out of scope until the core administrative loop supports them.

## Milestone policy

Each stage has a short player-visible goal, a bounded scope, acceptance lines,
tests for the underlying rules, and a playable build at the end. Do not start a
stage because its features are described here; the owner opens each stage.
