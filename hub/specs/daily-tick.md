# The daily tick

`GameState` holds the whole simulation. One call to `advance_tick` moves it
forward by one day.

**Authority.** The Godot game is the authority on its own behaviour
(`hub/decisions.md`, "Stage B"). The rules marked "Stage B" or "Stage C" come from the
entry named beside them there. "Roadmap" means the acceptance lines under "Stage C" in
`hub/roadmap.md`, followed by the line's first words. "A failed tribute ends the game" and "The whole log can be
read" are entries under "Changes from the prototype" in the same file. The other
rules came from `reference/grimdark_system_admin.py`, which is now only a record;
the function names in brackets say where each of those was read.

This spec owns what `GameState` holds, the order of steps within a day, both ways a
game can end, the log as a list, the recorded scenarios and the balance check over 200
games.
Related specs:

- `subordinates.md`: the starting subordinates and rolls.
- `tasks.md`: the starting tasks, assignment, the work done on each task, payouts.
- `resources.md`: the stockpiles, daily income, the population, the meal, famine,
  and the table of `Balance` constants.
- `imperial-tribute.md`: the tribute counter, payment and failure.
- `threats.md`: the threat step, raids, riots, their log lines, and the Stage C
  constants in `Balance`.
- `random-events.md`: the event check, the events and their effects.
- `main-screen.md`: play, pause, speed, and how the state is shown.

## What the player sees

- A new game starts on day 1, with an empty log.
- Each tick is one day. The day number goes up by one, and the tribute
  countdown, task progress, resources, threat and log all change together. The player
  never sees a half-finished day. (`GDSAGui._advance_tick`)
- Each log line starts with the day it happened on, for example
  `Day 8: Imperial tribute of 30 Materials paid.`
- Within a day, log lines always come in the same order: tasks, then hunger, then the
  threat, then tribute, then a random event. The line that says a threat was averted or a
  riot was put down is a task line. (Stage B, "The population eats"; Stage C, "Threats
  count down"; the place of the threat is a default, open question 1)
- What a task pays today can feed the city today and can be used for today's
  tribute. (Stage B, "Tasks pay out and repeat" and "The population eats")
- A response task finished today stops a threat that would have struck today. A bandit
  raid that does strike can take the Materials for a tribute due the same day. (Stage C,
  "Threats count down" and "Raids strike once and leave")
- There are two ways to lose, and no way to win. After either, nothing changes until
  a new game is started. A threat can lead to either, but never ends a game by itself.
  (G8; Stage B, "No win condition yet")
  - If a tribute cannot be paid, that day ends with the warning line.
  - On the third hungry day in a row, that day ends with the famine line.

## Rules

### G1. What `GameState` holds

`GameState` extends `RefCounted` and lives in `scripts/sim/game_state.gd`.
(`GameState.__init__`)

| Field | Type in Godot | Value in a new game |
|---|---|---|
| `rng` | `RandomNumberGenerator` | the one passed in |
| `day` | `int` | `1` |
| `resources` | `ResourceStockpile` | 50 Materials, 30 Biologics, 20 Minerals; see `resources.md` |
| `population` | `Population` | `size` 4000, `hungry_days` 0, `starved` `false`; see `resources.md` |
| `subordinates` | `Array[Subordinate]` | the starting three; see `subordinates.md` |
| `tasks` | `Array[SimTask]` | the three starting tasks: `quota`, `harvest`, `audit`; see `tasks.md` |
| `completed_tasks` | `Array[SimTask]` | empty |
| `events_log` | `Array[String]` | empty |
| `tribute` | `ImperialTribute` | due in 7 days, 30 Materials, not failed; see `imperial-tribute.md` |
| `threat` | `Threat` | `null`, meaning none; see `threats.md` |
| `frozen_days` | `int` | `0`, meaning that paying work is not frozen; see `threats.md` |

- `threat` and `frozen_days` are new in Stage C. (Stage C, "One threat at a time, to
  start" and "Riots last until put down")
- Each subordinate also has `injured_days`, 0 in a new game (`subordinates.md`; Stage C,
  "Injury is temporary"). A task has `is_response`, `false` for the starting three
  (`tasks.md`; Stage C, "Threats count down").
- The numbers for the population and the tribute come from `Balance`. (Stage B,
  "Balance numbers live in one script")
- Below, "days until due" means `tribute.days_until_due` and "the amount" means
  `tribute.amount`.
- Whether the game is over is not a field here. `game_over_cause()` works it out
  from `population.starved` and `tribute.failed` (G8).
- All fields can be read and replaced from outside.

### G2. Starting a new game

`GameState.new(rng)` gives a full new game: every value in G1, including the
starting tasks, with nobody assigned. (`GameState.__init__`, `GDSAGui._new_game`)

- The only draws are those of the starting subordinates. Adding tasks and making the
  population make none, and no threat check is made. The first one is made in the first
  tick.
- Construction logs nothing and does not advance the day.
- To start another new game, make a new `GameState`. Nothing carries over except
  the generator's position, if the same generator is passed in.

### G3. Making a state for a test

There is no second constructor. A test does this:

1. Make a generator and call `GameState.new(rng)`.
2. Replace `subordinates`, and replace `tasks` with an empty list.
   `completed_tasks` and `events_log` are already empty.
3. Set any resource amounts, days until due and `population.hungry_days` the test
   needs.
4. Add tasks with `add_task` and assign them.
5. Set `rng.seed`. This comes after construction because construction makes
   draws. Setting `seed` restarts the generator, so the first draw of the first
   tick is the first draw of that seed.

**A threat in a test state.** Let the game form one, so that the test uses only the names
in `threats.md`:

1. Do steps 1, 2 and 4 above, without the assignments. Leave the resources as in a new
   game, so that the day is not hungry.
2. Set the seed from this table and tick once. It is now day 2, and the threat and its
   task exist. The seeds are those of `threats.md`, T4. They hold with any tasks, as long
   as nobody is assigned.

   | Seed | Threat |
   |---|---|
   | 63 | small gang raid |
   | 85 | small bandit raid |
   | 18 | small riot |

3. Set the resources, days until due, `hungry_days` and `threat.days_left` the test
   needs, and clear `events_log`. With `days_left` 1, the next tick is the strike day,
   day 3.
4. Make the assignments, then set the test's own seed.

### G4. The order within a tick

`advance_tick() -> void` does these steps, in this order, and finishes the day
before it returns. (`GameState.advance_tick`; steps 0, 5, 7 and 8, the injuries in step 2
and the early end in step 9 come from `hub/decisions.md`)

| Step | What happens | When | Owner |
|---|---|---|---|
| 0 | If the game is already over, return at once: steps 1 to 10 are not done | only if `is_game_over()` is `true` | this spec, G8 |
| 1 | `day` goes up by 1 | always | this spec |
| 2 | Days until due goes down by 1. Every `injured_days` above 0 goes down by 1 | always | `imperial-tribute.md`, `subordinates.md` |
| 3 | Each task in `tasks` is worked, in list order. A finished paying task pays at once and goes back to 0. A finished response task ends the threat at once | tasks that have someone assigned and are not complete. While `frozen_days` is above 0, paying tasks are skipped | `tasks.md`, `threats.md` |
| 4 | All complete tasks are removed from `tasks`; the rest keep their order. A paying task is at 0 by now, so it stays | always, once, after every task has been worked | `tasks.md` |
| 5 | `frozen_days` goes down by 1 | only if it is above 0 | `threats.md` |
| 6 | Income: Materials, Biologics, Minerals | always | `resources.md` |
| 7 | The meal. **If the city starved, the tick ends here** and steps 8 to 10 are not done | always | `resources.md` |
| 8 | The threat step: the forming check, the countdown, a strike, or a day of riot | always, exactly one of them | `threats.md` |
| 9 | Tribute is paid or failed. **If it failed, the tick ends here** and step 10 is not done | only if days until due is 0 or less | `imperial-tribute.md` |
| 10 | The random event check, and the event if it passes | the check always; the event only if it passes | `random-events.md` |

"Always" means in every tick that gets as far as that step. Steps 1 to 7 are the
same whether or not the game then ends.

In step 7, `GameState` appends the lines returned by `population.eat(resources, day)`
to `events_log`, in order. `day` is the new day number.

In step 8, `hungry` is `true` when `population.hungry_days` is above 0. Step 7 has just
set it, so it speaks of today's meal. (Roadmap, "At most one threat")

Where this comes from, in `hub/decisions.md`:

- the payout in step 3, and paying tasks staying in step 4: Stage B, "Tasks pay out
  and repeat";
- several workers on one task in step 3: Stage B, "Several subordinates may work the
  same paying task", and Stage C, "Several subordinates may share a response task";
- the meal, after income and before tribute: Stage B, "The population eats";
- the early end in step 7: Stage B, "Famine";
- the early end in step 9: "A failed tribute ends the game";
- the injuries in step 2: Stage C, "Injury is temporary";
- the end of a threat in step 3: Stage C, "Threats count down";
- the freeze in steps 3 and 5: Stage C, "Riots last until put down", and Roadmap, "A work
  freeze";
- the threat step: Stage C, "Threats count down", "Raids strike once and leave" and
  "Riots last until put down". Its place is a default (open question 1).

### G5. What follows from the order

(`GameState.advance_tick`, unless a decision is named)

- **Log lines carry the new day number.** The first tick of a game logs `Day 2`.
  Nothing is ever logged for day 1.
- **The first tribute is handled on the 7th tick, on day 8.** Each payment sets the
  next one 10 days later, so the ones after it fall on days 18, 28, 38 and so on.
  (Stage B, "Tribute climbs")
- **That day's payouts and income count for the meal and for tribute.** With 29
  Materials before the tick on which 30 are due, the day's income of 1 to 3 always
  makes it enough, unless a bandit raid strikes that day. (Stage B, "The population eats"
  and "Tasks pay out and repeat")
- **A payout can save the game on the day itself**: a harvest finished on what would
  have been the third hungry day feeds the city, and a quota finished on the day
  tribute is due counts towards it.
- **The meal and tribute do not compete.** One takes Biologics and the other takes
  Materials. The order between them matters only for the log, for the threat step between
  them, and because famine stops both that step and tribute.
- **A bandit raid can take the Materials for a tribute due that day.** It strikes in
  step 8, before tribute. A payout from the same day is in the stockpile by then, so it
  can be taken, and it can also be what still pays the tribute. (Stage C, "Raids strike
  once and leave")
- **Food that a threat destroys is missed at the next day's meal,** never the same day's.
  This holds for a gang raid and for a riot. (Stage C, "Raids strike once and leave" and
  "Riots last until put down")
- **A response task finished on the strike day is in time.** Task work comes before the
  threat step, so there is no strike. The threat step then finds no threat and makes the
  ordinary forming check, so a new threat can be announced the same day. (Stage C,
  "Threats count down"; Roadmap, "Each threat adds")
- **Tasks pay before a threat strikes.** What is paid today can be lost today. (The same
  entries)
- **A freeze covers the next day's work.** It is set in step 8, holds in the next tick's
  step 3, and is taken off in that tick's step 5. (Roadmap, "A work freeze")
- **An injury costs three days of work.** It comes after that day's work, and the count
  goes down before each later day's. (Stage C, "Injury is temporary")
- **A day of hunger raises the odds of a threat the same day,** because the check comes
  after the meal. (Stage C, "Riots follow hunger")
- **A random event takes nothing** and cannot affect the same day's meal, threat or
  tribute. (Stage C, "The food riots and equipment malfunction random events are retired")
- **After a payment the counter restarts the same day.** Days until due is set to
  10 in step 9, after that day's decrease, so it is above 0 when that tick
  returns. The amount is already the next one, 10 larger. (Stage B, "Tribute climbs")
- **After a miss the counter is not reset.** In normal play it is 0 when the
  failing tick returns, and it stays 0. ("A failed tribute ends the game")
- **The day the game ends has no random event**, and the missed line or the famine
  line is the last line the log ever gets. ("A failed tribute ends the game";
  Stage B, "Famine")
- **A day of famine has no tribute**, paid or missed, even if one was due.
  (Stage B, "Famine")
- **A day of famine has no threat step.** Nothing forms, counts down, strikes or riots,
  even if a threat was due to strike. (Stage B, "Famine")
- **A day on which a tribute is missed has had its threat step.** A threat may have formed
  or struck that day. ("A failed tribute ends the game")
- **Finished tasks have let everyone go when the tick returns.** The subordinates can
  be assigned again before the next tick, also to the same paying task. (Stage B,
  "Tasks pay out and repeat")
- **Task work comes before income**, so the task rolls use the first draws of
  the day.

### G6. The log

`events_log` is a list of plain text lines. (`GameState.__init__`,
`GameState.advance_tick`)

- New lines are added at the end, so the oldest is first.
- Every line starts with `Day <day>: `. The rest of each line's text belongs to
  the spec that owns the step.
- The simulation never removes, changes, reorders or shortens a line, however
  long the log gets, and there is no limit. The screen shows every entry
  (`hub/decisions.md`, "The whole log can be read"), so none may be lost here.
- Steps 0, 1, 2, 4, 5 and 6 log nothing. Neither does a full meal, a countdown that does
  not reach 0, or a forming check that forms nothing. A tick can add no lines at all.

### G7. No scene needed

`advance_tick` works with no scene loaded and no node in the tree. No class in
`scripts/sim/` uses the scene tree, a node, a timer or a signal from the
interface. The interface calls `advance_tick`; the simulation never calls the
interface. (`hub/decisions.md`, "Simulation and interface are separate")

### G8. Game over

Two things end the game: a missed tribute (`hub/decisions.md`, "A failed tribute
ends the game") and a famine (`hub/decisions.md`, Stage B, "Famine"). Nothing else
does. Stage C adds no third way: raids and riots only take what the other two need.

`GameState` declares `enum GameOverCause { NONE, TRIBUTE, FAMINE }`.
`game_over_cause() -> GameOverCause` returns:

| Value | When |
|---|---|
| `FAMINE` | `population.starved` is `true` |
| `TRIBUTE` | `tribute.failed` is `true` |
| `NONE` | neither |

`is_game_over() -> bool` is `true` when the cause is not `NONE`. Neither method stores
anything, and there is no other flag.

**Only one cause can ever be set.** Famine ends the tick before tribute is handled,
and either one stops every later tick. So it does not matter which is looked at first.

**The day the game ends.** The steps up to the end happen as usual. When the tick
returns:

| Field | Missed tribute | Famine |
|---|---|---|
| `day` | one more than before the tick | the same |
| `tribute.days_until_due` | one less than before the tick: 0 in normal play | one less than before the tick, whatever that is |
| `tribute.amount` | unchanged: the amount that was missed | unchanged |
| `tribute.failed` | `true` | `false` |
| `population.size` | unchanged | unchanged |
| `population.hungry_days` | 0 after a full meal, otherwise one more than before; always below 3 | 3 |
| `population.starved` | `false` | `true` |
| `resources`: Materials | as before the tick, plus payouts and income, less what a bandit raid took that day | as before the tick, plus payouts and income |
| `resources`: Minerals | as before the tick, plus payouts and income | the same |
| `resources`: Biologics | as before the tick, plus payouts and income, less the meal and what a gang raid or riot took that day | 0 |
| `threat` | as the day's threat step left it | as before the tick, or `null` if its task was finished that day. `days_left` and `riot_days` have not moved |
| `frozen_days` | 1 if a riot froze work that day, otherwise 0 | 0 |
| each `injured_days` | one less than before the tick, if it was above 0; 3 for someone injured that day | one less than before the tick, if it was above 0 |
| `tasks`, `completed_tasks`, `subordinates` | as after an ordinary day's work and threat step (steps 3, 4 and 8) | as after an ordinary day's work (steps 3 and 4) |
| `events_log` | that day's task lines, the hungry line if there was one, the threat lines if there were any, then the missed line, last | that day's task lines, the hungry line, then the famine line, last |
| `rng` | after that day's task, income and threat draws; no event draws | after that day's task and income draws only |

**After it.** Every later call to `advance_tick` returns at step 0. It changes
nothing at all: not the day, the countdown, tasks, subordinates, resources, the
population, the threat, the freeze, injuries or the log. It makes no draws. A threat that
was open stays open and never strikes.

**What still works.** The state can be read as before.
`assign_subordinate_to_task` is unchanged: it can still return `true` and record
the assignment, but no work follows. The screen is what blocks Assign after game
over (`main-screen.md`).

**A new game.** A new `GameState` is a fresh game that is not over, also when it
is given the same generator. It has no threat, no response task, no freeze and nobody
injured, whatever the old one had. The old one stays over.

**The low Materials alert.** After each tick has returned, the screen asks
`tribute.is_low_materials_alert(resources)` once. `advance_tick` neither asks nor
stores anything about it. The rule is in `imperial-tribute.md`, R10.

## Random draws, in order

Every draw in one tick. All of them use `rng`. (`GameState.advance_tick`) "Always"
means in every tick that reaches that step (G4).

| # | Step | Draw | When | Owner |
|---|---|---|---|---|
| 1 | 3 | One `randi_range(1, sides)` per die, in pool order, for each worker in the order they were assigned, for each worked task in list order | only for a skill-based task, and only for workers who take a turn: once a roll finishes the task, the workers after that one make no draws. Paying tasks make none while `frozen_days` is above 0 | `tasks.md`, `dice-pools.md` |
| 2 | 6 | `randi_range(1, 3)`, Materials | always | `resources.md` |
| 3 | 6 | `randi_range(1, 2)`, Biologics | always | `resources.md` |
| 4 | 6 | `randi_range(0, 2)`, Minerals | always | `resources.md` |
| 5 | 8 | `randf()`; a threat forms if it is `< 0.08`, or `< 0.24` on a hungry day | only if there is no threat when step 8 starts | `threats.md` |
| 6 | 8 | `randf()`; a riot if it is `< 0.5`, or `< 0.75` on a hungry day, otherwise a raid | only if draw 5 passed | `threats.md` |
| 7 | 8 | `randf()`; the gang if it is `< 0.5`, otherwise the bandits | only if draw 6 gave a raid | `threats.md` |
| 8 | 8 | `randf()`; large if it is `< 0.3`, otherwise small | only if draw 5 passed | `threats.md` |
| 9 | 8 | `randf()`, the riot's effect: food `< 0.5`, freeze `< 0.85`, otherwise injury | only on a day a riot breaks out or goes on | `threats.md` |
| 10 | 8 | `randi_range(0, n - 1)`, who is injured, with n uninjured subordinates | only if draw 9 gave an injury and n is above 0 | `threats.md` |
| 11 | 10 | `randf()`; an event happens if it is `< 0.1` | always | `random-events.md` |
| 12 | 10 | `randi_range(0, 2)`, which event | only if draw 11 passed | `random-events.md` |
| 13 | 10 | `randi_range(3, 8)`, the Minerals from `asteroid_mining` | only if draw 12 gave 0 | `random-events.md` |

- Draws 5 to 8 and draws 9 and 10 never fall on the same day. A day that only counts down,
  and the day a raid strikes, make none of the six. (Stage C, "One threat at a time, to
  start")
- Steps 0, 1, 2, 4, 5, 7 and 9 make no draws. The meal, the payouts, tribute and a raid's
  loss use no generator.
- **A day of famine** makes draws 1 to 4 only. (`hub/decisions.md`, Stage B, "Famine")
- **A day on which a tribute is missed** makes draws 1 to 10, as far as they apply, and
  none of 11 to 13. (`hub/decisions.md`, "A failed tribute ends the game")
- **A tick after game over** makes no draws. (The same entries)
- A skipped draw is not made at all. It is not drawn and thrown away.
- With no dice to roll, no threat, nothing forming and no event, a tick makes exactly 5
  draws: 3 for income and one for each check. It makes 3 if the city starves on it and 4
  if a tribute is missed on it.
- The numbers in the table are repeated here only to show the full sequence.
  The owner's spec is the authority for them.

## Edge cases

- **No tasks, or nobody assigned.** Steps 5 to 10 still happen, within the limits of
  G4.
- **No subordinates.** Same. A task assigned to someone missing is handled by
  `tasks.md`.
- **Tribute counter already 0 or less before a tick.** It goes down once more and
  tribute is handled in that tick. If it fails, the counter stays below 0. Only a
  test can set this up: in normal play a counter of 0 means the game is over, and
  then a tick does nothing.
- **Famine on the day a tribute is due.** The cause is `FAMINE`, whatever the
  Materials. Nothing is taken, `tribute.failed` stays `false`, the amount does not
  grow, there is no tribute line, and the counter stays at 0. (`hub/decisions.md`,
  Stage B, "Famine")
- **A first or second hungry day on the day a tribute is due.** The hungry line comes
  first, then tribute is handled as usual. If it is missed, the cause is `TRIBUTE`.
  (`hub/decisions.md`, Stage B, "Famine")
- **A task finished on the day the game ends.** It counts. It pays or is listed as
  completed, it is logged before the last line, and everyone on it is free. If its
  payout was not enough, the game ends all the same.
- **Tribute paid and an event on the same day.** Both happen, and both are logged, in
  that order.
- **A payout, a raid and a tribute on the same day.** They happen in that order. The
  tribute is judged on what is left after the raid. (G5)
- **A threat was due to strike on the day of a famine.** It does not strike. It stays open
  with `days_left` 1, its task stays in `tasks`, and there is no threat line.
  (`hub/decisions.md`, Stage B, "Famine")
- **The response task is finished on the day of a famine.** The threat is averted, or the
  riot put down, and logged before the hungry line. No forming check follows.
- **A threat forms on the day a tribute is missed.** Its line comes before the missed
  line, and its task is in `tasks`. Nothing comes of it.
- **A riot freezes work on the day a tribute is missed.** `frozen_days` stays at 1.
- **A gang raid or a riot leaves too little food.** The next day is the hungry one, never
  the same day.
- **A freeze when nobody is on a paying task.** It passes in the same way, on the next day.
- **Assigning between ticks.** It takes effect in the next tick. It makes no draws
  and logs nothing. This includes moving a busy subordinate to the response task
  (`tasks.md`).
- **No last day, unless a tribute is missed or the city starves.** There is no limit
  on `day`. (`hub/decisions.md`, Stage B, "No win condition yet")

## How to test

Tests go in `tests/test_daily_tick.gd`, except T24 and T25, which go in
`tests/test_balance.gd`. They need no scene.

"Standard setup" is G3 with one subordinate: id `agent`, name
"Test Administrator", each pool one D6, no need. "The second subordinate" has id
`second`, name "Second Administrator", and each pool one D10. Resources, days until
due and `hungry_days` are those of a new game unless the test sets them. A test that says
"with a small bandit raid" makes the threat as in G3. Its tested tick is then on day 3.

Every seeded value in this spec was produced in Godot 4.8 stable by a throwaway copy
of the simulation with these rules. Expected values are for the numbers in `Balance`
today: if the owner tunes one, the tests that depend on it change with it.

These lines have short names below:

| Name | Text |
|---|---|
| the missed line for day 2 | `Day 2: WARNING: Failed to pay Imperial tribute! Consequences incoming...` |
| the paid line for day 2 and 30 | `Day 2: Imperial tribute of 30 Materials paid.` |
| the hungry line for day 2, had 3 | `Day 2: The city went hungry. It needed 4 Biologics and had 3.` |
| the famine line for day 2 | `Day 2: FAMINE: The city has starved.` |
| the convoy line for day 2 | `Day 2: Merchant convoy arrives with trade opportunities.` |
| the raid line for day 3 | `Day 3: The small outland bandit raid struck and took 15 Materials.` |

For another day the number changes and nothing else.

### Whole days

**T1 (G1, G2, G8). New game.** Construct a `GameState` with seed 8. Expect every value
in G1: day 1, resources 50, 30 and 20, a population of 4000 with `hungry_days` 0 and
`starved` `false`, three subordinates, the tasks `quota`, `harvest` and `audit` with
progress 0 and nobody assigned, an empty `completed_tasks`, an empty `events_log`,
tribute due in 7 days and 30 Materials, `tribute.failed` `false`, `threat` `null`,
`frozen_days` 0, every `injured_days` 0, `is_response` `false` on every task,
`game_over_cause()` `NONE` and `is_game_over()` `false`. The next `rng.randi_range(1, 1000)` returns 10.

**T2 (G3). A test state.** Use the standard setup. `subordinates` holds only
`agent` and `tasks` is empty. Construct another `GameState`: it has the starting
three and the three tasks, so the first state's changes did not leak.

**T3 (G4, G5). Step order: a payout, a raid, a tribute and an event on one day.** Standard
setup with the second subordinate and a small bandit raid. Before the raid is made, add two
paying tasks, both Logistics and required 1: `forge`, "Forge", pays 5 Materials, and
`farm`, "Farm", pays 3 Biologics. After it is made, set resources to 37, 0 and 20,
`hungry_days` to 2, days until due to 1 and `days_left` to 1. Assign `agent` to `forge` and
`second` to `farm`. Set seed 112 and tick once. Expect the log to be exactly:

```
Day 3: Test Administrator made 4 progress on Forge
Day 3: Task 'Forge' completed! +5 Materials.
Day 3: Second Administrator made 1 progress on Farm
Day 3: Task 'Farm' completed! +3 Biologics.
Day 3: The small outland bandit raid struck and took 15 Materials.
Day 3: Imperial tribute of 30 Materials paid.
Day 3: Merchant convoy arrives with trade opportunities.
```

Also expect day 3, `forge` and `farm` still in `tasks` at progress 0 and no other task, both
subordinates free, `completed_tasks` empty, `threat` `null`, days until due 10, the amount
40, `hungry_days` 0, the cause `NONE`, and resources 0, 0 and 21. The draws are 4; 1, then
3, 1, 1, then 0.0491, 1. No forming check is made on the day a raid strikes. The next
`rng.randi_range(1, 1000)` returns 182.

The payouts, the income, the meal, the raid and the tribute fit exactly: 0 + 3 + 1 = 4
Biologics, and 37 + 5 + 3 = 45 = 15 + 30 Materials. What a wrong order gives here:

| Mistake | Result |
|---|---|
| Day goes up last | Lines say `Day 2` |
| Counter goes down after the tribute check | No tribute line |
| Meal before income | 3 Biologics: famine |
| Meal before task work | At most 1 Biologics: famine |
| Tribute before the raid | The paid line comes before the raid line |
| Raid and tribute before income | 42 - 15 = 27 Materials: missed |
| Raid and tribute before task work | At most 40 - 15 = 25 Materials: missed |
| Event before tribute | The convoy line comes before the paid line |

T21 and T22 catch a meal that comes after tribute, T18 and T27 a threat step that comes
before the meal, and T18 a raid that comes after tribute.

**T4 (G5). Income counts, for any roll.** For each seed from 1 to 100: standard
setup with no tasks, Materials 29, days until due 1. Set the seed and tick once.
Exactly one line contains `tribute`, and it is the paid line for day 2 and 30. It is the
first line, except with seeds 2, 18, 24, 26, 63, 77 and 85: there a threat forms, and the
paid line is the second, after a line that contains `THREAT`.

**T5 (G5). Not due yet.** Standard setup with no tasks, days until due 2, seed 1. Tick
once: days until due is 1 and the log is empty. Tick again: it is 10, the amount is 40, and
the log is exactly:

```
Day 3: THREAT: A large outland bandit raid is forming. It strikes in 4 days.
Day 3: Imperial tribute of 30 Materials paid.
```

**T6 (edge case). Overdue counter.** Standard setup with no tasks, days until due
0, seed 1. Tick once. The tribute is paid, days until due is 10 and the amount is 40.
Do it again from a new state with Materials 0: the only log line is the missed line for
day 2, days until due is -1, the amount is 30, and the cause is `TRIBUTE`.

**T7 (draw table).** For each seed from 1 to 100: standard setup with the second
subordinate and a third, id `third`, name "Third Administrator", each pool one D3. Add
these Logistics tasks:

| `id` | Required | Pays | Assigned, in this order |
|---|---|---|---|
| `a` | 100 | nothing | `agent` |
| `b` | 100 | nothing | nobody |
| `c` | 8 | 1 Mineral | `second`, `third` |

Set the seed, then tick once. On a second generator with the same seed, make by
hand the draws in the table: `randi_range(1, 6)`; `randi_range(1, 10)`; then
`randi_range(1, 3)` only if the one before it was below 8; the three income draws;
`randf()` for the forming check, and if it is below 0.08 the rest of draws 6 to 8;
`randf()` for the event check; and the event draws if it is below 0.1. The progress of `a`
is the first draw and `b` stays at 0. The progress of `c` is the sum of its rolls, or 0 if
that is 8 or more. `threat` is set exactly when the forming check passed. The two
generators' `state` values are equal. `third` makes no draw with 32 of the 100 seeds, a
threat forms with 12, and an event happens with 15.

T29 (Scenario D) covers the draws of a riot, `threats.md` T5 those of forming on a hungry
day.

**T8 (same seed, same result).** Do the following twice, each time from scratch
with a new generator with seed 28: construct a `GameState` and tick 40 times. Before
each tick:

1. If there is a response task with nobody on it, and `illyana` is uninjured, assign
   `illyana` to it, whether busy or free.
2. Go through `vex`, `korrath` and `illyana` in that order and assign each one who is free
   and uninjured: `vex` to `quota`, `korrath` and `illyana` to `harvest`.

Both runs have the same day, `events_log`, resources, days until due, amount,
`hungry_days`, threat, `frozen_days`, every `injured_days`, progress of every task, ids in
`completed_tasks`, and `rng.state`.

Neither run ends early. In both, the day is 41, the cause is `NONE`, no line contains
`went hungry`, resources are 128, 44 and 69, days until due is 7 and the amount is 70.
There is no threat, `frozen_days` is 0 and nobody is injured. The tribute lines and the
Materials after those ticks are:

| Tick | Day | Paid | Materials after the tick |
|---|---|---|---|
| 7 | 8 | 30 | 72 |
| 17 | 18 | 40 | 90 |
| 27 | 28 | 50 | 108 |
| 37 | 38 | 60 | 113 |

Four threats form, on Days 7, 17, 23 and 27. The first and third are averted, on Days 10
and 26. The second, a large gang raid, takes 30 Biologics on Day 21. The last, a large
riot, breaks out on Day 31 and is put down on Day 33 after 2 days.

The assignments have to be repeated because everyone is freed at each payout. Left
alone, the city would starve long before tick 40.

**T9 (G6). The log is never trimmed.** Standard setup with task `watch`,
"Long Watch", Logistics, duration 1000, assigned to `agent`, and seed 1. Set Materials
to 1000 and Biologics to 1000 before each tick, so that no tribute can be missed and no
day can be hungry with any seed: the largest tribute in the test is 220, and a raid takes at
most 30 on top of it. Nobody answers any threat. Tick 200 times.
After each tick, the lines that were there before the tick are unchanged and
still at the start of the log. At the end there are at least 200 lines (250 with this
seed), the first is `Day 2: Test Administrator made 1 progress on Long Watch`, and
every line starts with `Day `. The day is 201, the amount is 230 and `is_game_over()` is
`false`.

A small riot breaks out on Day 61 and is never put down, so `threat.riot_days` is 141 at
the end. It injures `agent` on Day 62, and nobody assigns `agent` again, so `watch` stays
at 61. From then on the riot writes at least one line every day.

**T10 (G7). No scene.** In a test, check that
`(Engine.get_main_loop() as SceneTree).current_scene` is `null`, then construct a
`GameState` and tick it once. The day is 2. The runner in `tests/run_tests.gd`
loads no scene. The verifier also checks by reading that every class in
`scripts/sim/` that is not only constants extends `RefCounted`, and that none uses a
node or scene tree.

**T11, T12, T13 and T29** are the recorded scenarios below: A, B, C and D.

**T18 (G5, edge cases). A payout, a raid and a tribute: paid, starved and missed.** The setup
of T3, with seed 112 and the payouts below. In every column the income is 3, 1 and 1.

| | Forge 5, Farm 3 | Forge 5, Farm 2 | Forge 4, Farm 3 |
|---|---|---|---|
| Biologics at the meal | 4: full | 3: the third hungry day | 4: full |
| Materials when the raid is due | 45: it takes 15 | 45: it does not strike | 44: it takes 15 |
| Materials at the tribute check | 30: paid | not checked | 29: missed |
| `game_over_cause()` | `NONE` | `FAMINE` | `TRIBUTE` |
| Resources after | 0, 0, 21 | 45, 0, 21 | 29, 0, 21 |
| `hungry_days` | 0 | 3 | 0 |
| Days until due; amount | 10; 40 | 0; 30 | 0; 30 |
| `threat` | `null` | the raid, `days_left` 1 | `null` |
| `tasks` | `forge`, `farm` | `forge`, `farm`, `response` | `forge`, `farm` |
| Lines after the four task lines | the raid line, the paid line for day 3 and 30, the convoy line | the hungry line for day 3, had 3; the famine line | the raid line, the missed line |
| Next `rng.randi_range(1, 1000)` | 182 | 275 | 275 |

The second column is a famine on a day a threat was due to strike. In the third, the 44
Materials would have paid the tribute if it came before the raid.

**T26 (G5). A response task finished on the strike day.** Standard setup with a small bandit
raid. Set resources to 27, 30 and 20, days until due to 1, `days_left` to 1, and the
progress of `response` as below. Assign `agent` to `response`. Set seed 2187 and tick once.
The roll is 4 and the day's income is 3, 2 and 1.

| | Progress 8 of 12 | Progress 7 of 12 |
|---|---|---|
| After task work | 12: averted | 11: one short |
| Materials at the tribute check | 30: paid | 30 - 15 = 15: missed |
| Resources after | 0, 28, 21 | 15, 28, 21 |
| Days until due; amount | 10; 40 | 0; 30 |
| `game_over_cause()` | `NONE` | `TRIBUTE` |
| `threat`; `tasks`; `completed_tasks` | `null`; empty; empty | the same |
| `agent`'s `current_task` | `""` | `""` |
| Draws | 4; 3, 2, 1; 0.5230; 0.0729, 1 | 4; 3, 2, 1 |
| Next `rng.randi_range(1, 1000)` | 838 | 640 |

The logs:

```
Day 3: Test Administrator made 4 progress on Stop the Bandit Raid
Day 3: Task 'Stop the Bandit Raid' completed!
Day 3: The small outland bandit raid was averted.
Day 3: Imperial tribute of 30 Materials paid.
Day 3: Merchant convoy arrives with trade opportunities.
```

```
Day 3: Test Administrator made 4 progress on Stop the Bandit Raid
Day 3: The small outland bandit raid struck and took 15 Materials.
Day 3: WARNING: Failed to pay Imperial tribute! Consequences incoming...
```

The 0.5230 is the forming check, which is made because the threat is gone by then.

**T27 (G4, G5). Lost food is missed the next day.** Standard setup with the threat below.
Set resources to 50, "Biologics" and 20, and `days_left` to 1. Assign nobody. Set the seed
and tick twice.

| | Small gang raid | Small riot |
|---|---|---|
| Biologics | 17 | 8 |
| Seed | 11 | 15 |
| Day 3: income; at the strike | 2, 1, 0; 14 | 1, 1, 0; 5 |
| Resources after Day 3 | 52, 0, 20 | 51, 0, 20 |
| `hungry_days` after Day 3 | 0 | 0 |
| Resources after Day 4 | 55, 0, 22 | 53, 0, 21 |
| `hungry_days` after Day 4 | 1 | 1 |
| Threat after Day 4 | a new small riot, `days_left` 3 | the same riot, `riot_days` 2 |
| `frozen_days` after Day 4 | 0 | 1 |
| Next `rng.randi_range(1, 1000)` | 49 | 145 |

The logs:

```
Day 3: The small underhive gang raid struck and took 14 Biologics.
Day 4: The city went hungry. It needed 4 Biologics and had 1.
Day 4: THREAT: A small riot is forming. It strikes in 3 days.
```

```
Day 3: The small riot has broken out.
Day 3: The riot destroyed 5 Biologics.
Day 4: The city went hungry. It needed 4 Biologics and had 1.
Day 4: The riot froze work. Paying tasks will not advance tomorrow.
```

If the threat step came before the meal, 15 and 6 Biologics would be taken and Day 3 would
already be hungry. In the first column the forming check on Day 4 draws 0.0942. That forms a
threat only because the day's meal, just before it, was short.

### A missed tribute

**T14 (G4, G8). The failing tick.** Standard setup. Add task `push`, "Last Push",
Logistics, required 1, which does not pay, and assign `agent`. Set days until due to 1
and the Materials below. Set seed 2187 and tick once. The day's income is 3, 2 and 1.

| | Materials 26 | Materials 27 |
|---|---|---|
| At the tribute check | 29: missed | 30: paid |
| `day` | 2 | 2 |
| Resources after | 29, 28, 21 | 0, 28, 21 |
| `tribute.days_until_due` | 0 | 10 |
| `tribute.amount` | 30 | 40 |
| `tribute.failed`, `is_game_over()` | `true`, `true` | `false`, `false` |
| `game_over_cause()` | `TRIBUTE` | `NONE` |
| `population.hungry_days`, `starved` | 0, `false` | 0, `false` |
| `tasks`; `completed_tasks` | empty; `push` | empty; `push` |
| `agent`'s `current_task` | `""` | `""` |
| `threat`; `frozen_days` | `null`; 0 | `null`; 0 |
| Draws | 4; 3, 2, 1; 0.5230 | 4; 3, 2, 1; 0.5230; 0.0729, 1 |
| Next `rng.randi_range(1, 1000)` | 602 | 838 |

Both logs start with:

```
Day 2: Test Administrator made 4 progress on Last Push
Day 2: Task 'Last Push' completed!
```

With 26 the third and last line is the missed line for day 2. With 27 two more lines
follow: the paid line for day 2 and 30, and the convoy line for day 2.

With 26, `rng.state` equals that of a second generator with seed 2187 after
`randi_range(1, 6)`, `randi_range(1, 3)`, `randi_range(1, 2)`, `randi_range(0, 2)` and one
`randf()`, the forming check. The event check that is not made would have passed, as the
other column shows.

**T15 (G8). Nothing changes after a miss.** Take the state of T14 with 26
Materials after its tick. Add task `later`, "Later", Logistics, required 10, and
assign `agent` to it: this returns `true`. Note every field in the G8 table, with
each subordinate's `current_task` and `injured_days`, each task's progress and `assigned_subordinates`,
the cause, and `rng.state`. Tick ten more times. After each tick all of them are
as noted: day 2, days until due 0, resources 29, 28 and 21, `later` at progress 0
and still assigned to `agent`, three log lines. The missed line for day 2 is still
the last.

**T16 (G8). A miss for any roll.** For each seed from 1 to 100: standard setup with
no tasks, Materials 26, days until due 1. Set the seed and tick once. The last line is the
missed line for day 2. It is the only line, except with the seven seeds named in T4: there
it is the second of two, after a line that contains `THREAT`. On a second generator with the
same seed make `randi_range(1, 3)`, `randi_range(1, 2)` and `randi_range(0, 2)`, then the
forming check and, if it passes, the rest of draws 6 to 8. Materials are 26 plus the first
of these, and the two `state` values are equal.

**T17 (G8). A new game after game over.** Do this twice, once for each cause. Make a
generator with seed 8 and a `GameState` with it. Set the values below and tick once.

| Cause | Set | Resources after | Log |
|---|---|---|---|
| `TRIBUTE` | Materials 0, days until due 1 | 2, 28, 20 | the missed line for day 2 |
| `FAMINE` | Biologics 0, `hungry_days` 2 | 52, 0, 20 | the hungry line for day 2, had 2; the famine line for day 2 |

Construct a second `GameState` with the same generator. It has every value of a new game
in G1, `hungry_days` 0 and `starved` `false` included, and its cause is `NONE`. Tick it
once: its day is 2, its days until due 6 and its `hungry_days` 0. Its resources are 53, 27
and 28 after `TRIBUTE`, where an asteroid is found, and 53, 27 and 21 after `FAMINE`. The
two differ because the first game made a forming check only when it did not starve. The first
`GameState` is still on day 2 and over, with the same cause.

**T28 (G8). Game over with a threat open, and the new game after it.** Two cases, each with
the second subordinate.

*Famine, with a raid due.* Take the second column of T18 after its tick. Add task `later`,
"Later", Logistics, required 10. Assign `agent` to `later` and `second` to `response`: both
return `true`.

*Missed tribute, in the middle of a riot.* Standard setup with a small riot. Set resources
to 20, 30 and 20, days until due to 1, `days_left` to 0, `riot_days` to 2 and the
`injured_days` of `second` to 3. Assign `agent` to `response`. Set seed 1 and tick once. The
draws are 4; 1, 2, 1; 0.5098, and the log is:

```
Day 3: Test Administrator made 4 progress on Put Down the Riot
Day 3: The riot froze work. Paying tasks will not advance tomorrow.
Day 3: WARNING: Failed to pay Imperial tribute! Consequences incoming...
```

Then add `later` as above, with nobody on it.

| | Famine | Missed tribute |
|---|---|---|
| Day; days until due; amount | 3; 0; 30 | 3; 0; 30 |
| Resources | 45, 0, 21 | 21, 28, 21 |
| `hungry_days` | 3 | 0 |
| `threat` | small bandit raid, `days_left` 1, `riot_days` 0 | small riot, `days_left` 0, `riot_days` 3 |
| `frozen_days` | 0 | 1 |
| `injured_days` of `agent`, `second` | 0, 0 | 0, 2 |
| `response` | 0 of 12, `second` | 4 of 12, `agent` |
| `later` | 0 of 10, `agent` | 0 of 10, nobody |
| Log lines | 6 | 3 |

Note the same values as in T15, `rng.state` included. Tick ten more times. After each tick
all of them are as noted: the raid does not strike, the riot does nothing, the freeze stays
and `second` does not recover.

Then construct a second `GameState` with the same generator. It has every value of a new
game in G1: no threat, three tasks with no response task, `frozen_days` 0, and
`injured_days` 0 for all three. Tick it once, with nobody assigned. Its log is empty, its
threat is `null`, and:

| | After the famine | After the missed tribute |
|---|---|---|
| Resources | 53, 28, 21 | 53, 27, 22 |
| Next `rng.randi_range(1, 1000)` | 134 | 250 |

The first `GameState` is still on day 3 and over, with the same threat.

### Famine

**T19 (G4, G8). The starving day, in full.** The setup of T14, but with Materials 50,
days until due 5, `hungry_days` 2, and the Biologics below. Set seed 2187 and tick once.

| | Biologics 1 | Biologics 2 |
|---|---|---|
| At the meal | 3: the third hungry day | 4: a full meal |
| `day` | 2 | 2 |
| Resources after | 53, 0, 21 | 53, 0, 21 |
| `tribute.days_until_due` | 4 | 4 |
| `tribute.amount`, `failed` | 30, `false` | 30, `false` |
| `population.size` | 4000 | 4000 |
| `population.hungry_days` | 3 | 0 |
| `population.starved` | `true` | `false` |
| `game_over_cause()`, `is_game_over()` | `FAMINE`, `true` | `NONE`, `false` |
| `tasks`; `completed_tasks` | empty; `push` | empty; `push` |
| `agent`'s `current_task` | `""` | `""` |
| Draws | 4; 3, 2, 1 | 4; 3, 2, 1; 0.5230; 0.0729, 1 |
| Next `rng.randi_range(1, 1000)` | 640 | 838 |

With 1, the log is exactly:

```
Day 2: Test Administrator made 4 progress on Last Push
Day 2: Task 'Last Push' completed!
Day 2: The city went hungry. It needed 4 Biologics and had 3.
Day 2: FAMINE: The city has starved.
```

With 2, it is the first two of those lines and then the convoy line for day 2.

With 1, `rng.state` equals that of the second generator in T14 before its `randf()`: a
starving day makes no forming check and no event check.

**T20 (G8). Nothing changes after a famine.** Take the state of T19 with 1 Biologics
after its tick. Add `later` and assign `agent` to it, as in T15: this returns `true`.
Note the same values as in T15. Tick ten more times. After each tick all of them are as
noted, `rng.state` included: day 2, days until due 4, resources 53, 0 and 21,
`hungry_days` 3, `starved` `true`, `later` at progress 0 and still assigned to `agent`,
four log lines, the famine line last. Then set Materials and Biologics to 1000 and tick
once more: again nothing changes, so late food does not bring the game back.

**T21 (G5, edge case). Famine on the day a tribute is due.** The setup of T19 with 1
Biologics, but with days until due 1 and the Materials below. Set seed 2187 and tick
once.

| | Materials 1000 | Materials 0 |
|---|---|---|
| Resources after | 1003, 0, 21 | 3, 0, 21 |

In both: the cause is `FAMINE`, `tribute.failed` is `false`, days until due is 0, the
amount is 30, `hungry_days` is 3, the log is exactly the four lines of T19 with no
tribute line, and the next `rng.randi_range(1, 1000)` returns 640.

**T22 (G4, edge case). A hungry day on the day a tribute is due.** The setup of T14 with
Biologics 1 and `hungry_days` 1. Set seed 2187 and tick once. The forming check, 0.5230, is
too high to form a threat on a hungry day too.

| | Materials 26 | Materials 27 |
|---|---|---|
| Third line | the hungry line for day 2, had 3 | the same |
| Lines after it | the missed line for day 2 | the paid line for day 2 and 30, the convoy line for day 2 |
| `game_over_cause()` | `TRIBUTE` | `NONE` |
| `population.hungry_days`, `starved` | 2, `false` | 2, `false` |
| `tribute.failed` | `true` | `false` |
| Days until due; amount | 0; 30 | 10; 40 |
| Resources after | 29, 0, 21 | 0, 0, 21 |
| Next `rng.randi_range(1, 1000)` | 602 | 838 |

The first two lines are those of T14.

**T23 (G8). A famine for any roll.** For each seed from 1 to 100: standard setup with no
tasks, Biologics 1 and `hungry_days` 2. Set the seed and tick once. On a second generator
with the same seed make `randi_range(1, 3)`, `randi_range(1, 2)` and `randi_range(0, 2)`,
and call the results m, b and n. The log is exactly the hungry line for day 2, had 1 + b,
and the famine line for day 2. Resources are 50 + m, 0 and 20 + n, and the two `state`
values are equal. With no forming check, `threat` is `null` with every seed.

Two parts of the order cannot be seen from outside, so the verifier checks them by
reading the code: step 1 against step 2, and step 4 against steps 5 to 7.

## The recorded scenarios

These are recordings of the Godot game itself. They replace the comparison with the
Python prototype, which is retired: the rules of Stage B have left the prototype
behind, and `reference/` is only a record. (`hub/decisions.md`, "Stage B", first
paragraph)

They catch a change that nobody meant to make. They do not show that a rule is right;
T1 to T28 and the other specs do that. All four were recorded again for Stage C, because
the forming check adds a draw to almost every day and two random events are gone. (Stage C,
"Threats count down" and "The food riots and equipment malfunction random events are
retired")

### What the builder writes

Put the tables below into `tests/test_daily_tick.gd` as constants. For each
scenario:

1. **Check the generator first.** Make a second generator with the scenario's
   seed. Make the draws in the draws table by hand, in order. Compare whole
   numbers exactly and `randf()` values to within 0.0001. If this fails, Godot's
   generator has changed and the tables must be recorded again; the simulation is
   not at fault. Give it its own failure message.
2. **Set up** the state as the scenario says.
3. **Tick.** After each tick, compare every column of the state table: day, the
   progress of each task, the three resources, days until due, the amount,
   `hungry_days`, the threat, `frozen_days` and every `injured_days`. Also compare
   `game_over_cause()` with what the scenario says. Keep a reference to each task from the
   start, because completed tasks leave `tasks`. Look `response` up in `tasks` each time,
   because each threat has a new one.
   Report the tick number and the column of the first difference.
4. **Do the assignments** listed for after that tick, in the order given. Each must
   return `true`.
5. **At the end**, compare the whole `events_log` with the listed lines, and the
   ids in `completed_tasks` with the listed order. Check that `rng.state` equals
   the `state` of the second generator from step 1, which shows that no draw was
   missed or added.

How to read the draws tables:

- "Tasks" has every die rolled and its result: `D10 4` is `randi_range(1, 10)` giving
  4. A comma separates dice in one pool, a slash separates workers on the same task,
  and a semicolon separates tasks. A task that rolls no dice is left out.
- "Resources" is Materials, Biologics, Minerals.
- "Threat" is the threat step. Every number with a decimal point is a `randf()`, in the
  order of draws 5 to 9. `2 of 0 to 2` is `randi_range(0, 2)` giving 2: who is injured.
- "Event" is `randf()`, then which event, then the size.
- A dash means that no draw is made in that step.

How to read the state tables:

- `response` is the progress of the response task, or a dash if there is none.
- "Threat" is its size and kind, then `days_left`, then `riot_days`: `small bandit, 2, 0`.
  A dash is `null`.
- "Frozen" is `frozen_days`. "Injured" is the `injured_days` of each subordinate, in the
  order of `subordinates`.

What the four cover:

| Behaviour | Where |
|---|---|
| Both payouts | A: Foundry Quota on ticks 3, 7, 11, 14, 16 and 18, Hydroponics Harvest on ticks 2, 5, 7, 9, 11, 13, 15 and 17 |
| A task assigned again after it pays | all four |
| Two workers on one task | A from tick 6, B from tick 4, C from tick 7, D from tick 13 |
| A worker who takes no turn because the task was just finished | A on ticks 7, 11 and 14; C on ticks 8, 10 and 12; D on tick 14 |
| The audit | A, ticks 1 to 5; D, ticks 2 to 5 and 9 |
| A task that does not pay, finished | A and D `audit`, B `sweep`, C `tally` |
| The need bonus of 2 | B and C, in every roll of `one` |
| A paid tribute, and the next, larger one | A: 30 on tick 7 and 40 on tick 17 |
| Hungry days, then a full meal | B: ticks 1 and 2, then tick 3, saved by a payout that day |
| An end by a missed tribute | B, tick 7 |
| An end by famine | C, tick 12 |
| Asteroid mining, merchant convoy, heretic cell | A: ticks 6, 12 and 7 |
| Tribute and an event on the same day | A on ticks 7 and 17, C on tick 7 |
| A threat averted | A: a small riot, on tick 10 |
| A bandit raid strikes | B, tick 6: it takes 15, and causes the missed tribute the day after |
| A gang raid strikes | C, tick 9: it takes 12, all there is |
| A riot with all three effects | D: it breaks out on tick 4, freezes on 4 and 6, injures on 5 and 7, destroys food on 8, 9 and 10 |
| A riot put down | D, tick 11, after 7 days |
| Paying tasks that miss a frozen day while the audit goes on | D, tick 5 |
| An injury, recovery and work again | D: `illyana` ticks 5, 8 and 9; `vex` ticks 7, 10 and 11 |
| A busy subordinate moved to the response task, progress kept | A `illyana` after tick 8, B `two` after tick 5, D `korrath` after tick 8 |
| A raid that strikes with someone on its task | B, tick 6 |
| A threat and an event on the same day | B tick 3, C tick 6, D tick 1 |

### Scenario A (T11): a full new game, 18 ticks, two tributes paid and a riot averted

**Setup.** `GameState.new(rng)` with seed 997. Do not set the seed again.

**Assignments**, in this order:

| When | Assign |
|---|---|
| At the start | `vex` to `quota`; `korrath` to `harvest`; `illyana` to `audit` |
| After tick 2 | `korrath` to `harvest` |
| After tick 3 | `vex` to `quota` |
| After tick 5 | `korrath` to `harvest`; `illyana` to `quota` |
| After tick 7 | `vex` to `quota`; `korrath` to `harvest`; `illyana` to `quota` |
| After tick 8 | `illyana` to `response`, leaving `quota` |
| After tick 9 | `korrath` to `harvest` |
| After tick 10 | `illyana` to `quota` |
| After tick 11 | `vex` to `quota`; `korrath` to `harvest`; `illyana` to `quota` |
| After tick 13 | `korrath` to `harvest` |
| After tick 14 | `vex` to `quota`; `illyana` to `quota` |
| After tick 15 | `korrath` to `harvest` |
| After tick 16 | `vex` to `quota`; `illyana` to `quota` |
| After tick 17 | `korrath` to `harvest` |

**Draws at construction** (24; order in `subordinates.md`, S5), and the pools they give:

| Subordinate | Draws | Logistics | Security | Intelligence |
|---|---|---|---|---|
| `vex` | 1, 0, 1, 0.9795, 0.9308, 0.0822, 1, 5 | D6 | D3 | D6, D6 |
| `korrath` | 2, 1, 2, 0.0717, 1, 0.8351, 0.8512, 1 | D10, D6 | D6 | D10 |
| `illyana` | 1, 2, 1, 0.9816, 0.9827, 0.1674, 0, 0 | D6 | D10 | D6, D3 |

**Draws in each tick:**

| Tick | Tasks | Resources | Threat | Event |
|---|---|---|---|---|
| 1 | D6 3; D10 6, D6 4 | 1, 2, 0 | 0.4329 | 0.9689 |
| 2 | D6 6; D10 3, D6 6 | 1, 2, 2 | 0.4801 | 0.7347 |
| 3 | D6 6; D10 1, D6 5 | 3, 2, 0 | 0.0889 | 0.5384 |
| 4 | D6 2; D10 4, D6 1 | 2, 2, 2 | 0.9948 | 0.2658 |
| 5 | D6 6; D10 8, D6 6 | 3, 2, 0 | 0.2199 | 0.3405 |
| 6 | D6 1 / D6 5; D10 6, D6 6 | 1, 2, 1 | 0.4392 | 0.0135, 0, 8 |
| 7 | D6 4; D10 4, D6 5 | 3, 2, 2 | 0.3889 | 0.0888, 2 |
| 8 | D6 2 / D6 3; D10 9, D6 1 | 1, 2, 2 | 0.0522, 0.3982, 0.5800 | 0.9816 |
| 9 | D6 1; D10 3, D6 3; D10 10 | 2, 2, 1 | - | 0.2526 |
| 10 | D6 6; D10 3, D6 4; D10 8 | 1, 1, 1 | 0.7832 | 0.2535 |
| 11 | D6 3; D10 8, D6 6 | 2, 1, 2 | 0.9678 | 0.2809 |
| 12 | D6 1 / D6 4; D10 9, D6 1 | 2, 1, 1 | 0.3722 | 0.0251, 1 |
| 13 | D6 6 / D6 1; D10 4, D6 4 | 1, 2, 1 | 0.2805 | 0.5292 |
| 14 | D6 6; D10 7, D6 1 | 1, 2, 0 | 0.2241 | 0.0733, 1 |
| 15 | D6 1 / D6 6; D10 6, D6 3 | 3, 2, 1 | 0.2137 | 0.2206 |
| 16 | D6 6 / D6 6; D10 7, D6 2 | 1, 2, 1 | 0.6863 | 0.1915 |
| 17 | D6 2 / D6 5; D10 8, D6 5 | 3, 2, 0 | 0.4738 | 0.0282, 1 |
| 18 | D6 6 / D6 3; D10 2, D6 6 | 2, 1, 2 | 0.1127 | 0.3632 |

**State after each tick:**

| Tick | Day | `quota` | `harvest` | `audit` | `response` | Materials | Biologics | Minerals | Days until due | Amount | Hungry days | Threat | Frozen | Injured |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 3 | 10 | 1 | - | 51 | 28 | 20 | 6 | 30 | 0 | - | 0 | 0, 0, 0 |
| 2 | 3 | 9 | 0 | 2 | - | 52 | 38 | 22 | 5 | 30 | 0 | - | 0 | 0, 0, 0 |
| 3 | 4 | 0 | 6 | 3 | - | 67 | 36 | 22 | 4 | 30 | 0 | - | 0 | 0, 0, 0 |
| 4 | 5 | 2 | 11 | 4 | - | 69 | 34 | 24 | 3 | 30 | 0 | - | 0 | 0, 0, 0 |
| 5 | 6 | 8 | 0 | 5 | - | 72 | 44 | 24 | 2 | 30 | 0 | - | 0 | 0, 0, 0 |
| 6 | 7 | 14 | 12 | 5 | - | 73 | 42 | 33 | 1 | 30 | 0 | - | 0 | 0, 0, 0 |
| 7 | 8 | 0 | 0 | 5 | - | 58 | 52 | 35 | 10 | 40 | 0 | - | 0 | 0, 0, 0 |
| 8 | 9 | 5 | 10 | 5 | 0 | 59 | 50 | 37 | 9 | 40 | 0 | small riot, 3, 0 | 0 | 0, 0, 0 |
| 9 | 10 | 6 | 0 | 5 | 10 | 61 | 60 | 38 | 8 | 40 | 0 | small riot, 2, 0 | 0 | 0, 0, 0 |
| 10 | 11 | 12 | 7 | 5 | - | 62 | 57 | 39 | 7 | 40 | 0 | - | 0 | 0, 0, 0 |
| 11 | 12 | 0 | 0 | 5 | - | 76 | 66 | 41 | 6 | 40 | 0 | - | 0 | 0, 0, 0 |
| 12 | 13 | 5 | 10 | 5 | - | 78 | 63 | 42 | 5 | 40 | 0 | - | 0 | 0, 0, 0 |
| 13 | 14 | 12 | 0 | 5 | - | 79 | 73 | 43 | 4 | 40 | 0 | - | 0 | 0, 0, 0 |
| 14 | 15 | 0 | 8 | 5 | - | 92 | 71 | 43 | 3 | 40 | 0 | - | 0 | 0, 0, 0 |
| 15 | 16 | 7 | 0 | 5 | - | 95 | 81 | 44 | 2 | 40 | 0 | - | 0 | 0, 0, 0 |
| 16 | 17 | 0 | 9 | 5 | - | 108 | 79 | 45 | 1 | 40 | 0 | - | 0 | 0, 0, 0 |
| 17 | 18 | 7 | 0 | 5 | - | 71 | 89 | 45 | 10 | 50 | 0 | - | 0 | 0, 0, 0 |
| 18 | 19 | 0 | 8 | 5 | - | 85 | 86 | 47 | 9 | 50 | 0 | - | 0 | 0, 0, 0 |

`game_over_cause()` is `NONE` after every tick.

**At the end.** `completed_tasks` is `audit`: the response task is not in it. `tasks` is
`quota`, with nobody assigned, and `harvest`, with `korrath`. The log is:

```
Day 2: Administrator Vex made 3 progress on Foundry Quota
Day 2: Strategos Korrath made 10 progress on Hydroponics Harvest
Day 2: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 3: Administrator Vex made 6 progress on Foundry Quota
Day 3: Strategos Korrath made 9 progress on Hydroponics Harvest
Day 3: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 3: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 4: Administrator Vex made 6 progress on Foundry Quota
Day 4: Task 'Foundry Quota' completed! +12 Materials.
Day 4: Strategos Korrath made 6 progress on Hydroponics Harvest
Day 4: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 5: Administrator Vex made 2 progress on Foundry Quota
Day 5: Strategos Korrath made 5 progress on Hydroponics Harvest
Day 5: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 6: Administrator Vex made 6 progress on Foundry Quota
Day 6: Strategos Korrath made 14 progress on Hydroponics Harvest
Day 6: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 6: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 6: Task 'Test Action: Administrative Audit' completed!
Day 7: Administrator Vex made 1 progress on Foundry Quota
Day 7: Courtier Illyana made 5 progress on Foundry Quota
Day 7: Strategos Korrath made 12 progress on Hydroponics Harvest
Day 7: Asteroid mining yields extra minerals!
Day 8: Administrator Vex made 4 progress on Foundry Quota
Day 8: Task 'Foundry Quota' completed! +12 Materials.
Day 8: Strategos Korrath made 9 progress on Hydroponics Harvest
Day 8: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 8: Imperial tribute of 30 Materials paid.
Day 8: Heretic cell discovered in the manufacturing district.
Day 9: Administrator Vex made 2 progress on Foundry Quota
Day 9: Courtier Illyana made 3 progress on Foundry Quota
Day 9: Strategos Korrath made 10 progress on Hydroponics Harvest
Day 9: THREAT: A small riot is forming. It strikes in 3 days.
Day 10: Administrator Vex made 1 progress on Foundry Quota
Day 10: Strategos Korrath made 6 progress on Hydroponics Harvest
Day 10: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 10: Courtier Illyana made 10 progress on Put Down the Riot
Day 11: Administrator Vex made 6 progress on Foundry Quota
Day 11: Strategos Korrath made 7 progress on Hydroponics Harvest
Day 11: Courtier Illyana made 8 progress on Put Down the Riot
Day 11: Task 'Put Down the Riot' completed!
Day 11: The small riot was averted.
Day 12: Administrator Vex made 3 progress on Foundry Quota
Day 12: Task 'Foundry Quota' completed! +12 Materials.
Day 12: Strategos Korrath made 14 progress on Hydroponics Harvest
Day 12: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 13: Administrator Vex made 1 progress on Foundry Quota
Day 13: Courtier Illyana made 4 progress on Foundry Quota
Day 13: Strategos Korrath made 10 progress on Hydroponics Harvest
Day 13: Merchant convoy arrives with trade opportunities.
Day 14: Administrator Vex made 6 progress on Foundry Quota
Day 14: Courtier Illyana made 1 progress on Foundry Quota
Day 14: Strategos Korrath made 8 progress on Hydroponics Harvest
Day 14: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 15: Administrator Vex made 6 progress on Foundry Quota
Day 15: Task 'Foundry Quota' completed! +12 Materials.
Day 15: Strategos Korrath made 8 progress on Hydroponics Harvest
Day 15: Merchant convoy arrives with trade opportunities.
Day 16: Administrator Vex made 1 progress on Foundry Quota
Day 16: Courtier Illyana made 6 progress on Foundry Quota
Day 16: Strategos Korrath made 9 progress on Hydroponics Harvest
Day 16: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 17: Administrator Vex made 6 progress on Foundry Quota
Day 17: Courtier Illyana made 6 progress on Foundry Quota
Day 17: Task 'Foundry Quota' completed! +12 Materials.
Day 17: Strategos Korrath made 9 progress on Hydroponics Harvest
Day 18: Administrator Vex made 2 progress on Foundry Quota
Day 18: Courtier Illyana made 5 progress on Foundry Quota
Day 18: Strategos Korrath made 13 progress on Hydroponics Harvest
Day 18: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 18: Imperial tribute of 40 Materials paid.
Day 18: Merchant convoy arrives with trade opportunities.
Day 19: Administrator Vex made 6 progress on Foundry Quota
Day 19: Courtier Illyana made 3 progress on Foundry Quota
Day 19: Task 'Foundry Quota' completed! +12 Materials.
Day 19: Strategos Korrath made 8 progress on Hydroponics Harvest
```

### Scenario B (T12): own state, hungry days, a bandit raid, then a missed tribute on tick 7

**Setup.** Follow G3 with these values. Leave days until due at 7.

| Subordinate `id` | Name | Logistics | Security | Intelligence | `need` | `need_fulfilled` |
|---|---|---|---|---|---|---|
| `one` | Agent One | D10, D6 | D6 | D3 | Rare spices | `true` |
| `two` | Agent Two | D6 | D3, D10 | D6 | `""` | `false` |

| Task `id` | Name | Area | Required | Pays |
|---|---|---|---|---|
| `sweep` | Sweep | Security | 20 | nothing |
| `crop` | Crop | Logistics | 30 | 25 Biologics |

Resources are 25 Materials, 0 Biologics and 0 Minerals. Assign as below, then set seed
88 before the first tick.

**Assignments**, in this order:

| When | Assign |
|---|---|
| At the start | `one` to `crop`; `two` to `sweep` |
| After tick 3 | `one` to `crop`; `two` to `crop` |
| After tick 5 | `two` to `response`, leaving `crop` |
| After tick 6 | `one` to `crop`; `two` to `crop` |

**Draws in each tick:**

| Tick | Tasks | Resources | Threat | Event |
|---|---|---|---|---|
| 1 | D3 3, D10 8; D10 7, D6 2 | 3, 1, 2 | 0.7902 | 0.6303 |
| 2 | D3 2, D10 3; D10 8, D6 6 | 3, 2, 1 | 0.8951 | 0.7448 |
| 3 | D3 3, D10 8; D10 7, D6 3 | 2, 1, 1 | 0.0086, 0.6407, 0.9035, 0.8906 | 0.0863, 1 |
| 4 | D10 3, D6 2 / D6 5 | 2, 2, 1 | - | 0.8429 |
| 5 | D10 2, D6 3 / D6 2 | 1, 2, 0 | - | 0.5261 |
| 6 | D10 6, D6 6; D3 1, D10 2 | 3, 2, 2 | - | 0.5856 |
| 7 | D10 10, D6 5 / D6 6 | 3, 1, 0 | 0.4165 | - |

**State after each tick:**

| Tick | Day | `sweep` | `crop` | `response` | Materials | Biologics | Minerals | Days until due | Amount | Hungry days | Threat | Frozen | Injured |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 11 | 11 | - | 28 | 0 | 2 | 6 | 30 | 1 | - | 0 | 0, 0 |
| 2 | 3 | 16 | 27 | - | 31 | 0 | 3 | 5 | 30 | 2 | - | 0 | 0, 0 |
| 3 | 4 | 20 | 0 | 0 | 33 | 22 | 4 | 4 | 30 | 0 | small bandit, 3, 0 | 0 | 0, 0 |
| 4 | 5 | 20 | 12 | 0 | 35 | 20 | 5 | 3 | 30 | 0 | small bandit, 2, 0 | 0 | 0, 0 |
| 5 | 6 | 20 | 21 | 0 | 36 | 18 | 5 | 2 | 30 | 0 | small bandit, 1, 0 | 0 | 0, 0 |
| 6 | 7 | 20 | 0 | - | 24 | 41 | 7 | 1 | 30 | 0 | - | 0 | 0, 0 |
| 7 | 8 | 20 | 23 | - | 27 | 38 | 7 | 0 | 30 | 0 | - | 0 | 0, 0 |

`game_over_cause()` is `NONE` after ticks 1 to 6 and `TRIBUTE` after tick 7. The tribute is
3 Materials short. Without the raid it would have been paid.

**After tick 7.** `completed_tasks` is `sweep`. `tasks` is `crop`, with `one` and `two`.
The log is:

```
Day 2: Agent Two made 11 progress on Sweep
Day 2: Agent One made 11 progress on Crop
Day 2: The city went hungry. It needed 4 Biologics and had 1.
Day 3: Agent Two made 5 progress on Sweep
Day 3: Agent One made 16 progress on Crop
Day 3: The city went hungry. It needed 4 Biologics and had 2.
Day 4: Agent Two made 11 progress on Sweep
Day 4: Task 'Sweep' completed!
Day 4: Agent One made 12 progress on Crop
Day 4: Task 'Crop' completed! +25 Biologics.
Day 4: THREAT: A small outland bandit raid is forming. It strikes in 3 days.
Day 4: Merchant convoy arrives with trade opportunities.
Day 5: Agent One made 7 progress on Crop
Day 5: Agent Two made 5 progress on Crop
Day 6: Agent One made 7 progress on Crop
Day 6: Agent Two made 2 progress on Crop
Day 7: Agent One made 14 progress on Crop
Day 7: Task 'Crop' completed! +25 Biologics.
Day 7: Agent Two made 3 progress on Stop the Bandit Raid
Day 7: The small outland bandit raid struck and took 15 Materials.
Day 8: Agent One made 17 progress on Crop
Day 8: Agent Two made 6 progress on Crop
Day 8: WARNING: Failed to pay Imperial tribute! Consequences incoming...
```

**Ten more ticks.** After each, every column is the same as in the row for tick 7. After
all ten, `completed_tasks`, the log and `rng.state` are also as they were after tick 7.

### Scenario C (T13): own state, a tribute paid, a gang raid, then a famine on tick 12

**Setup.** The two subordinates of Scenario B, with these tasks:

| Task `id` | Name | Area | Requirement | Pays |
|---|---|---|---|---|
| `ore` | Ore | Logistics | 20 | 10 Materials |
| `tally` | Tally | Logistics | duration 6 | nothing |

Resources are 10 Materials, 35 Biologics and 0 Minerals. Leave days until due at 7.
Assign as below, then set seed 43 before the first tick.

**Assignments**, in this order:

| When | Assign |
|---|---|
| At the start | `one` to `ore`; `two` to `tally` |
| After tick 2 | `one` to `ore` |
| After tick 4 | `one` to `ore` |
| After tick 6 | `one` to `ore`; `two` to `ore` |
| After tick 8 | `one` to `ore`; `two` to `ore` |
| After tick 10 | `one` to `ore`; `two` to `ore` |

On ticks 8, 10 and 12 `one` is first in the list and finishes `ore`, so `two` takes no turn.
Nobody answers the raid.

**Draws in each tick:**

| Tick | Tasks | Resources | Threat | Event |
|---|---|---|---|---|
| 1 | D10 5, D6 2 | 1, 1, 2 | 0.5512 | 0.7972 |
| 2 | D10 8, D6 3 | 2, 2, 1 | 0.6524 | 0.1029 |
| 3 | D10 10, D6 4 | 1, 1, 2 | 0.8439 | 0.4000 |
| 4 | D10 7, D6 4 | 2, 1, 2 | 0.9325 | 0.5231 |
| 5 | D10 5, D6 4 | 1, 1, 1 | 0.7310 | 0.1316 |
| 6 | D10 7, D6 2 | 3, 2, 0 | 0.0403, 0.7828, 0.0407, 0.7046 | 0.0139, 0, 4 |
| 7 | D10 8, D6 1 / D6 2 | 1, 2, 0 | - | 0.0182, 1 |
| 8 | D10 4, D6 6 | 2, 1, 1 | - | 0.4540 |
| 9 | D10 10, D6 6 / D6 1 | 3, 2, 1 | - | 0.3501 |
| 10 | D10 1, D6 2 | 1, 1, 2 | 0.3707 | 0.9266 |
| 11 | D10 7, D6 5 / D6 4 | 3, 1, 2 | 0.9879 | 0.0153, 1 |
| 12 | D10 1, D6 5 | 2, 2, 1 | - | - |

**State after each tick:**

| Tick | Day | `ore` | `tally` | `response` | Materials | Biologics | Minerals | Days until due | Amount | Hungry days | Threat | Frozen | Injured |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 9 | 1 | - | 11 | 32 | 2 | 6 | 30 | 0 | - | 0 | 0, 0 |
| 2 | 3 | 0 | 2 | - | 23 | 30 | 3 | 5 | 30 | 0 | - | 0 | 0, 0 |
| 3 | 4 | 16 | 3 | - | 24 | 27 | 5 | 4 | 30 | 0 | - | 0 | 0, 0 |
| 4 | 5 | 0 | 4 | - | 36 | 24 | 7 | 3 | 30 | 0 | - | 0 | 0, 0 |
| 5 | 6 | 11 | 5 | - | 37 | 21 | 8 | 2 | 30 | 0 | - | 0 | 0, 0 |
| 6 | 7 | 0 | 6 | 0 | 50 | 19 | 12 | 1 | 30 | 0 | small gang, 3, 0 | 0 | 0, 0 |
| 7 | 8 | 13 | 6 | 0 | 21 | 17 | 12 | 10 | 40 | 0 | small gang, 2, 0 | 0 | 0, 0 |
| 8 | 9 | 0 | 6 | 0 | 33 | 14 | 13 | 9 | 40 | 0 | small gang, 1, 0 | 0 | 0, 0 |
| 9 | 10 | 19 | 6 | - | 36 | 0 | 14 | 8 | 40 | 0 | - | 0 | 0, 0 |
| 10 | 11 | 0 | 6 | - | 47 | 0 | 16 | 7 | 40 | 1 | - | 0 | 0, 0 |
| 11 | 12 | 18 | 6 | - | 50 | 0 | 18 | 6 | 40 | 2 | - | 0 | 0, 0 |
| 12 | 13 | 0 | 6 | - | 62 | 0 | 19 | 5 | 40 | 3 | - | 0 | 0, 0 |

`game_over_cause()` is `NONE` after ticks 1 to 11 and `FAMINE` after tick 12.

**After tick 12.** `completed_tasks` is `tally`. `tasks` is `ore`, with nobody assigned,
and both subordinates are free. The log is:

```
Day 2: Agent One made 9 progress on Ore
Day 2: Agent Two made 1 progress on Tally
Day 3: Agent One made 13 progress on Ore
Day 3: Task 'Ore' completed! +10 Materials.
Day 3: Agent Two made 1 progress on Tally
Day 4: Agent One made 16 progress on Ore
Day 4: Agent Two made 1 progress on Tally
Day 5: Agent One made 13 progress on Ore
Day 5: Task 'Ore' completed! +10 Materials.
Day 5: Agent Two made 1 progress on Tally
Day 6: Agent One made 11 progress on Ore
Day 6: Agent Two made 1 progress on Tally
Day 7: Agent One made 11 progress on Ore
Day 7: Task 'Ore' completed! +10 Materials.
Day 7: Agent Two made 1 progress on Tally
Day 7: Task 'Tally' completed!
Day 7: THREAT: A small underhive gang raid is forming. It strikes in 3 days.
Day 7: Asteroid mining yields extra minerals!
Day 8: Agent One made 11 progress on Ore
Day 8: Agent Two made 2 progress on Ore
Day 8: Imperial tribute of 30 Materials paid.
Day 8: Merchant convoy arrives with trade opportunities.
Day 9: Agent One made 12 progress on Ore
Day 9: Task 'Ore' completed! +10 Materials.
Day 10: Agent One made 18 progress on Ore
Day 10: Agent Two made 1 progress on Ore
Day 10: The small underhive gang raid struck and took 12 Biologics.
Day 11: Agent One made 5 progress on Ore
Day 11: Task 'Ore' completed! +10 Materials.
Day 11: The city went hungry. It needed 4 Biologics and had 1.
Day 12: Agent One made 14 progress on Ore
Day 12: Agent Two made 4 progress on Ore
Day 12: The city went hungry. It needed 4 Biologics and had 1.
Day 12: Merchant convoy arrives with trade opportunities.
Day 13: Agent One made 8 progress on Ore
Day 13: Task 'Ore' completed! +10 Materials.
Day 13: The city went hungry. It needed 4 Biologics and had 2.
Day 13: FAMINE: The city has starved.
```

**Ten more ticks.** First assign `one` to `ore`: it returns `true`. After each tick,
every column is the same as in the row for tick 12, so `ore` stays at 0. After all ten,
`completed_tasks`, the log and `rng.state` are also as they were after tick 12.

### Scenario D (T29): a full new game, 15 ticks, a riot of seven days put down

**Setup.** `GameState.new(rng)` with seed 286. Do not set the seed again.

**Assignments**, in this order:

| When | Assign |
|---|---|
| At the start | `vex` to `quota`; `korrath` to `harvest` |
| After tick 1 | `illyana` to `audit` |
| After tick 2 | `vex` to `quota`; `korrath` to `harvest` |
| After tick 4 | `vex` to `quota`; `korrath` to `harvest` |
| After tick 8 | `korrath` to `response`, leaving `harvest`; `illyana` to `audit` |
| After tick 9 | `illyana` to `harvest` |
| After tick 10 | `vex` to `quota` |
| After tick 11 | `korrath` to `harvest` |
| After tick 12 | `korrath` to `harvest`; `illyana` to `harvest` |
| After tick 13 | `vex` to `quota` |
| After tick 14 | `korrath` to `harvest`; `illyana` to `harvest` |

Ticks 5 and 7 are the frozen days. `vex` and `korrath` stay on `quota` and `harvest`, which
do not advance. On tick 5 the audit does. On tick 7 nobody is on a task that can advance, so
no task rolls.

**Draws at construction** (24; order in `subordinates.md`, S5), and the pools they give:

| Subordinate | Draws | Logistics | Security | Intelligence |
|---|---|---|---|---|
| `vex` | 2, 1, 2, 0.0920, 1, 0.0926, 1, 0.8233, 4 | D10, D6 | D6, D6 | D10 |
| `korrath` | 2, 2, 1, 0.1539, 2, 0.6570, 0.5824, 5 | D10, D10 | D10 | D6 |
| `illyana` | 0, 2, 0, 0.3448, 0.5596, 0.5077, 2 | D3 | D10 | D3 |

**Draws in each tick:**

| Tick | Tasks | Resources | Threat | Event |
|---|---|---|---|---|
| 1 | D10 5, D6 5; D10 5, D10 3 | 3, 2, 0 | 0.0399, 0.4443, 0.7947 | 0.0603, 0, 6 |
| 2 | D10 5, D6 6; D10 7, D10 4 | 1, 1, 0 | - | 0.9984 |
| 3 | D10 9, D6 2; D10 4, D10 3 | 3, 2, 2 | - | 0.0388, 0, 4 |
| 4 | D10 8, D6 3; D10 3, D10 6 | 3, 2, 0 | 0.7047 | 0.7450 |
| 5 | - | 1, 2, 2 | 0.9422, 2 of 0 to 2 | 0.7714 |
| 6 | D10 3, D6 4; D10 1, D10 4 | 1, 1, 2 | 0.5628 | 0.9154 |
| 7 | - | 1, 1, 0 | 0.9769, 0 of 0 to 1 | 0.2190 |
| 8 | D10 1, D10 3 | 3, 1, 2 | 0.3510 | 0.7929 |
| 9 | D10 10 | 3, 2, 2 | 0.4998 | 0.3506 |
| 10 | D3 3; D10 1 | 1, 2, 1 | 0.0035 | 0.4325 |
| 11 | D10 3, D6 1; D3 2; D10 4 | 3, 1, 1 | 0.8174 | 0.8758 |
| 12 | D10 1, D6 2; D3 2 | 2, 2, 0 | 0.1234 | 0.9292 |
| 13 | D10 10, D6 2; D10 6, D10 1 / D3 1 | 3, 1, 1 | 0.2971 | 0.8615 |
| 14 | D10 1, D6 1; D10 9, D10 3 | 2, 1, 0 | 0.1723 | 0.0355, 1 |
| 15 | D10 6, D6 6; D10 3, D10 9 / D3 3 | 2, 1, 2 | 0.5406 | 0.7983 |

**State after each tick:**

| Tick | Day | `quota` | `harvest` | `audit` | `response` | Materials | Biologics | Minerals | Days until due | Amount | Hungry days | Threat | Frozen | Injured |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 10 | 8 | 0 | 0 | 53 | 28 | 26 | 6 | 30 | 0 | small riot, 3, 0 | 0 | 0, 0, 0 |
| 2 | 3 | 0 | 0 | 1 | 0 | 66 | 37 | 26 | 5 | 30 | 0 | small riot, 2, 0 | 0 | 0, 0, 0 |
| 3 | 4 | 11 | 7 | 2 | 0 | 69 | 35 | 32 | 4 | 30 | 0 | small riot, 1, 0 | 0 | 0, 0, 0 |
| 4 | 5 | 0 | 0 | 3 | 0 | 84 | 45 | 32 | 3 | 30 | 0 | small riot, 0, 1 | 1 | 0, 0, 0 |
| 5 | 6 | 0 | 0 | 4 | 0 | 85 | 43 | 34 | 2 | 30 | 0 | small riot, 0, 2 | 0 | 0, 0, 3 |
| 6 | 7 | 7 | 5 | 4 | 0 | 86 | 40 | 36 | 1 | 30 | 0 | small riot, 0, 3 | 1 | 0, 0, 2 |
| 7 | 8 | 7 | 5 | 4 | 0 | 57 | 37 | 36 | 10 | 40 | 0 | small riot, 0, 4 | 0 | 3, 0, 1 |
| 8 | 9 | 7 | 9 | 4 | 0 | 60 | 20 | 38 | 9 | 40 | 0 | small riot, 0, 5 | 0 | 2, 0, 0 |
| 9 | 10 | 7 | 9 | 5 | 10 | 63 | 2 | 40 | 8 | 40 | 0 | small riot, 0, 6 | 0 | 1, 0, 0 |
| 10 | 11 | 7 | 12 | 5 | 11 | 64 | 0 | 41 | 7 | 40 | 0 | small riot, 0, 7 | 0 | 0, 0, 0 |
| 11 | 12 | 11 | 14 | 5 | - | 67 | 0 | 42 | 6 | 40 | 1 | - | 0 | 0, 0, 0 |
| 12 | 13 | 14 | 0 | 5 | - | 69 | 10 | 42 | 5 | 40 | 0 | - | 0 | 0, 0, 0 |
| 13 | 14 | 0 | 8 | 5 | - | 84 | 7 | 43 | 4 | 40 | 0 | - | 0 | 0, 0, 0 |
| 14 | 15 | 2 | 0 | 5 | - | 86 | 16 | 43 | 3 | 40 | 0 | - | 0 | 0, 0, 0 |
| 15 | 16 | 14 | 0 | 5 | - | 88 | 25 | 45 | 2 | 40 | 0 | - | 0 | 0, 0, 0 |

`game_over_cause()` is `NONE` after every tick.

**Injuries.** After tick 5, `illyana` is off `audit`, which stays at 4 with nobody on it.
After tick 7, `vex` is off `quota`, which stays at 7. After each of ticks 5, 6 and 7,
assigning `illyana` to `audit` returns `false` and changes nothing.

**At the end.** `completed_tasks` is `audit`. `tasks` is `quota`, with `vex`, and `harvest`,
with nobody assigned. The log is:

```
Day 2: Administrator Vex made 10 progress on Foundry Quota
Day 2: Strategos Korrath made 8 progress on Hydroponics Harvest
Day 2: THREAT: A small riot is forming. It strikes in 3 days.
Day 2: Asteroid mining yields extra minerals!
Day 3: Administrator Vex made 11 progress on Foundry Quota
Day 3: Task 'Foundry Quota' completed! +12 Materials.
Day 3: Strategos Korrath made 11 progress on Hydroponics Harvest
Day 3: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 3: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 4: Administrator Vex made 11 progress on Foundry Quota
Day 4: Strategos Korrath made 7 progress on Hydroponics Harvest
Day 4: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 4: Asteroid mining yields extra minerals!
Day 5: Administrator Vex made 11 progress on Foundry Quota
Day 5: Task 'Foundry Quota' completed! +12 Materials.
Day 5: Strategos Korrath made 9 progress on Hydroponics Harvest
Day 5: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 5: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 5: The small riot has broken out.
Day 5: The riot froze work. Paying tasks will not advance tomorrow.
Day 6: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 6: The riot injured Courtier Illyana, who cannot be assigned for 3 days.
Day 7: Administrator Vex made 7 progress on Foundry Quota
Day 7: Strategos Korrath made 5 progress on Hydroponics Harvest
Day 7: The riot froze work. Paying tasks will not advance tomorrow.
Day 8: The riot injured Administrator Vex, who cannot be assigned for 3 days.
Day 8: Imperial tribute of 30 Materials paid.
Day 9: Strategos Korrath made 4 progress on Hydroponics Harvest
Day 9: The riot destroyed 14 Biologics.
Day 10: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 10: Task 'Test Action: Administrative Audit' completed!
Day 10: Strategos Korrath made 10 progress on Put Down the Riot
Day 10: The riot destroyed 16 Biologics.
Day 11: Courtier Illyana made 3 progress on Hydroponics Harvest
Day 11: Strategos Korrath made 1 progress on Put Down the Riot
Day 11: The riot destroyed 0 Biologics.
Day 12: Administrator Vex made 4 progress on Foundry Quota
Day 12: Courtier Illyana made 2 progress on Hydroponics Harvest
Day 12: Strategos Korrath made 4 progress on Put Down the Riot
Day 12: Task 'Put Down the Riot' completed!
Day 12: The small riot was put down after 7 days.
Day 12: The city went hungry. It needed 4 Biologics and had 1.
Day 13: Administrator Vex made 3 progress on Foundry Quota
Day 13: Courtier Illyana made 2 progress on Hydroponics Harvest
Day 13: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 14: Administrator Vex made 12 progress on Foundry Quota
Day 14: Task 'Foundry Quota' completed! +12 Materials.
Day 14: Strategos Korrath made 7 progress on Hydroponics Harvest
Day 14: Courtier Illyana made 1 progress on Hydroponics Harvest
Day 15: Administrator Vex made 2 progress on Foundry Quota
Day 15: Strategos Korrath made 12 progress on Hydroponics Harvest
Day 15: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 15: Merchant convoy arrives with trade opportunities.
Day 16: Administrator Vex made 12 progress on Foundry Quota
Day 16: Strategos Korrath made 12 progress on Hydroponics Harvest
Day 16: Courtier Illyana made 3 progress on Hydroponics Harvest
Day 16: Task 'Hydroponics Harvest' completed! +12 Biologics.
```

### Recording the tables again

Do this only if Godot's generator changes, a rule or a `Balance` number is changed on
purpose, or a scenario is added. If a scenario fails for any other reason, the code is
wrong, not the table.

It is done by hand, in Godot 4.8, with a script outside the repository, and is not part
of the checks:

1. Copy `project.godot`, `scenes/` and `scripts/` to a folder outside the repository and
   run `godot --headless --import` there once.
2. Write a script that extends `SceneTree`, and run it with `godot --headless -s`. It
   makes the scenario's state and a second generator with the same seed. For Scenarios A
   and D it first makes the construction draws on the second generator.
3. Before each tick, note which tasks have workers, in what order, each task's progress,
   the threat, `frozen_days` and who is injured. From these, make that tick's task rolls on the second generator by following
   the draw table, stopping at the roll that finishes a task. Then make the three income
   draws. Note each result.
4. Tick the game. Unless the city starved, make the draws of the threat step on the second
   generator, following `threats.md`, "Random draws, in order". If the game is not over,
   make `randf()` and any event draws too.
5. Compare the two `state` values. If they differ, stop: the game did not follow the draw
   table, and nothing may be recorded until that is explained.
6. Print the row of draws and the row of state, `randf()` to four decimals. Make the
   assignments for that tick. At the end, print the log.
7. Read the new rows against the rules before putting them in this spec. A recording
   repeats whatever the code did, mistakes included.

To choose a seed for a new scenario, run steps 2 to 5 over many seeds and keep one that
shows the behaviour wanted.

## The balance check

This measures whether the balance numbers give the game the owner asked for. It is the
acceptance line "Over 200 games" of Stage C in `hub/roadmap.md`; the numbers come from
`hub/decisions.md`, Stage C, "The numbers". It has three runs of 200 games, one seed for
each game. The same seeds are used in all three.

**This replaces Stage B's check.** Stage B asked that no game with the simple policy end
before Day 40. That line is gone, because threats now exist: a raid or a riot in the first
weeks can end a game early even when it is answered. The simple policy itself stays, as the
base of two of the runs. (Roadmap, "Over 200 games")

### One game

1. Make a new generator, set its `seed`, and call `GameState.new(rng)`. No generator is
   used for two games, and the seed is not set again.
2. For the two policies, rank the subordinates once (below).
3. Until the game is over: assign, if this run assigns anyone, then tick.
4. The game's **last day** is `day` when `is_game_over()` becomes `true`. If `day` reaches
   1000 first, stop. The test fails and names the seed.

**The average roll** of a pool is the sum over its dice of (sides + 1) / 2: 2 for a D3, 3.5
for a D6, 5.5 for a D10. Needs are ignored, because nothing in the game fulfils one.

**The ranking.** Rank the three subordinates by the average of their Logistics pool, highest
first. With a tie, the one who comes first in `subordinates` ranks higher. The ranking is
fixed for the whole game, whoever is injured or busy.

**Run 1: nobody assigned.** Step 3 only ticks.

**Run 2: threats ignored.** This is Stage B's simple policy. Before each tick, go through
the three in rank order. Skip anyone whose `current_task` is not `""`, and anyone whose
`injured_days` is above 0. Assign the others:

| Rank | Task |
|---|---|
| 1 | `quota` |
| 2 | `harvest` |
| 3 | `harvest` if Biologics at that moment are below 6 x `population.food_needed()`, which is 24; otherwise `quota` |

- The task goes with the rank. If rank 2 is injured, rank 3 does not take over their task.
- The choice for rank 3 is made only when they are free. They stay on that task until it
  pays, or until they are injured.
- Nobody is ever assigned to `response` or to `audit`.

**Run 3: threats answered.** Before each tick:

1. If there is a response task and nobody is on it, take the uninjured subordinate with the
   highest average **Security** pool. With a tie, the one who comes first in `subordinates`.
   Assign them to `response`, whether they are free or busy; if busy, this moves them. If
   nobody is uninjured, skip this step.
2. Then do what run 2 does. The one on `response` is busy, so they are skipped, and
   their usual task is left alone.

- Only one subordinate answers at a time. They stay until the task is finished, the raid
  strikes or a riot injures them. After an injury the next tick's step 1 sends someone else.
- A riot that has broken out still has its response task, so step 1 answers it too.

In both policies, every assignment must return `true`.

**Counting threats.** A threat is formed when its `THREAT:` line is logged, and averted when
its response task was finished before the strike. The log holds every line, so count at the
end of each game:

- formed: the lines that contain `THREAT:`;
- averted: the lines that end with `was averted.`

The share is all averted over all formed in the 200 games. A riot that broke out and was then
put down is not averted. A threat still open when the game ends counts as formed and not as
averted.

### T24. The check

Play 200 games of each run, one for each seed from **1 to 200**. The median of 200 last
days is the average of the 100th and the 101st in sorted order.

| | Nobody assigned | Threats ignored | Threats answered |
|---|---|---|---|
| Every game must end before Day 1000 | yes | yes | yes |
| Median last day must be | from 13 to 18 | from 25 to 60 | above 80 |
| Games that end in `FAMINE` must be | - | more than 100 | - |
| Share of threats averted must be | - | - | 70% or more |
| **Measured:** lowest last day | 9 | 10 | 10 |
| **Measured:** median | 15 | 40.5 | 98 |
| **Measured:** highest last day | 18 | 138 | 168 |
| **Measured:** how they ended | 200 famines | 178 famines, 22 missed tributes | 13 famines, 187 missed tributes |
| **Measured:** threats formed | 184 | 393 | 1351 |
| **Measured:** averted | 0 | 0 | 1039, which is 76.9% |

The test checks the first four rows only. The measured values are for information, so a
small tuning of `Balance` does not break the test. A failure message gives the run, its
lowest, median and highest last day, the seed of the lowest, the number of famines, and the
threats formed and averted.

**Time.** All three runs together, 600 games, took about 1.3 seconds in Godot 4.8, headless,
on the PC it was measured on, or 1.6 seconds with starting Godot. That is short enough to run
with every other test.

### T25. The policies are the ones described

T24 would still pass with slightly different policies. These last days are exact, for the
current `Balance` numbers:

| Seed | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Nobody assigned | 9 | 16 | 15 | 14 | 15 | 15 | 15 | 16 | 15 | 14 |
| Threats ignored | 28 | 58 | 19 | 25 | 88 | 76 | 17 | 24 | 45 | 35 |
| Threats answered | 58 | 128 | 11 | 78 | 108 | 118 | 88 | 88 | 88 | 88 |

### How the seeds were chosen

Seeds 1 to 2000 were measured in Godot and cut into ten blocks of 200. The first block that
meets every line for all three runs is used, whole. That is the first of the ten. No single
seed was picked or left out, and no balance number was changed. All ten blocks meet every
line, so the result does not depend on the choice.

| Seeds | Nobody: lowest, median, highest | Ignored: lowest, median, highest | Ignored: famines | Answered: lowest, median, highest | Answered: averted of formed | Meets every line |
|---|---|---|---|---|---|---|
| **1 to 200** | 9, 15, 18 | 10, 40.5, 138 | 178 | 10, 98, 168 | 1039 of 1351, 76.9% | **yes: used** |
| 201 to 400 | 9, 15, 17 | 13, 41, 138 | 178 | 12, 108, 178 | 1054 of 1343, 78.5% | yes |
| 401 to 600 | 9, 15, 18 | 11, 39.5, 129 | 178 | 22, 98, 168 | 1127 of 1397, 80.7% | yes |
| 601 to 800 | 9, 15, 18 | 12, 38, 138 | 184 | 14, 98, 178 | 1180 of 1474, 80.1% | yes |
| 801 to 1000 | 9, 15, 18 | 11, 38.5, 128 | 178 | 16, 98, 178 | 1062 of 1335, 79.6% | yes |
| 1001 to 1200 | 9, 15, 18 | 11, 41.5, 158 | 178 | 20, 98, 178 | 1057 of 1352, 78.2% | yes |
| 1201 to 1400 | 9, 15, 17 | 13, 38, 128 | 176 | 9, 98, 158 | 1061 of 1354, 78.4% | yes |
| 1401 to 1600 | 9, 15, 18 | 11, 38, 128 | 182 | 22, 98, 168 | 1122 of 1425, 78.7% | yes |
| 1601 to 1800 | 9, 15, 18 | 13, 36, 138 | 181 | 22, 98, 158 | 1133 of 1420, 79.8% | yes |
| 1801 to 2000 | 9, 15, 18 | 10, 39, 123 | 176 | 20, 98, 178 | 1070 of 1372, 78.0% | yes |
| All 2000 | 9, 15, 18 | 10, 38.5, 158 | 1789 | 9, 98, 178 | 10905 of 13823, 78.9% | - |

No game reached Day 1000. With nobody assigned, all 2000 games ended in famine.

**Early ends when threats are answered.** 11 of the 200 games used, and 67 of all 2000, ended
before Day 40. Of the 67, 56 were famines. This is a real property of the rules, and the check
does not test for it.

**Against the planner's model.** A rough model in Python, over 4000 games, gave medians of 15,
38 and 98, 91% famine when threats are ignored, and about 80% averted when they are answered.
All 2000 games here give 15, 38.5 and 98, 89.5% and 78.9%. The two agree.

If a rule or a `Balance` number changes and the check fails, measure again and tell the
owner. Do not look for another block to make it pass.

## Existing tests that must change

The list comes from running every existing test against a throwaway copy with the Stage C
rules. No method stopped on a script error, but `tests/run_tests.gd` would count one as a
pass: search the output for `SCRIPT ERROR` as well as `FAIL`.

In `tests/test_daily_tick.gd`, in the same order as the code:

| Method | Fails? | What changes |
|---|---|---|
| `test_t1_new_game` | no | Gains `threat`, `frozen_days`, `injured_days` and `is_response` |
| `test_t3_step_order` | yes | Replaced by the new T3, with a raid, on day 3 |
| `test_t4_income_counts_for_any_roll` | yes | A forming line comes first with seven seeds |
| `test_t5_not_due_yet` | no | Gains the exact log |
| `test_t7_draw_table` | yes | The forming check, and three events instead of five |
| `test_t8_same_seed_same_result` | yes | Seed 28, a response task to answer, and new values |
| `test_t9_log_is_never_trimmed` | yes | 250 lines instead of 245 |
| `test_t11_scenario_a`, `test_t12_scenario_b`, `test_t13_scenario_c` | yes | New seeds, tables and logs, and more columns |
| `test_t14_failing_tick` | yes | Seed 2187, the forming check, and the convoy instead of the malfunction |
| `test_t15_nothing_changes_after_a_miss` | yes | With seed 198 a threat now forms. Seed 2187, and more values to note |
| `test_t16_a_miss_for_any_roll` | yes | The forming draws, and a forming line with seven seeds |
| `test_t17_new_game_after_game_over` | yes | The second game's Minerals after a tick |
| `test_t18_a_payout_saves_the_day` | yes | The new T18, with a raid, on day 3 |
| `test_t19_starving_day` | yes | Seed 2187; no malfunction takes 4 Materials |
| `test_t20_nothing_changes_after_a_famine`, `test_t21_famine_on_the_day_a_tribute_is_due` | no | They use the same helper, so seed 2187 and a new next draw |
| `test_t22_hungry_on_the_day_a_tribute_is_due` | yes | As T14 |
| `test_t23_a_famine_for_any_roll` | no | Gains the check that `threat` is `null` |

- `test_t2_test_state_does_not_leak`, `test_t6_overdue_counter` and `test_t10_no_scene` hold
  as they are.
- T26 to T29 are new.
- All the constants for scenarios A, B and C are replaced, and those for D are new.
  `MALFUNCTION_DAY_2` goes. `EVENT_SIZES` keeps only `0: [3, 8]`.
- Helpers that change: `_check_new_game` (the new fields), `_forge_and_farm_after_tick` (the
  raid, seed 112, day 3), `_check_tick_draws` (the threat column, and `randi_range(0, 2)` for
  the event), `_check_ticks` (the new columns, and `response` looked up each time),
  `_play_t8`, `_push_state_after_tick` and `_push_rng_state` (seed 2187, and the forming
  check unless the city starved), `_check_push` (the next draw differs between a miss and a
  famine) and `_snapshot` (the threat's fields, `frozen_days` and `injured_days`).
- The comment at the top of the file names T1 to T23. It becomes T1 to T23 and T26 to T29.

In `tests/test_balance.gd`:

| Method or constant | Fails? | What changes |
|---|---|---|
| `test_t24_nobody_assigned` | no | Seeds 1 to 200. Any cause is allowed |
| `test_t24_simple_policy` | yes: it tries to assign an injured subordinate | Replaced by two methods, for threats ignored and threats answered. The Day 40 line goes |
| `test_t25_exact_last_days` | yes, for the same reason | Three runs, seeds 1 to 10 |
| `FIRST_SEED`, `LAST_SEED`, `IDLE_LAST_DAYS`, `POLICY_LAST_DAYS`, `POLICY` | - | New values, and a third run. The comment above the seeds no longer speaks of Day 40 |
| `_play_run`, `_play_game`, `_summary` | - | Count famines and threats formed and averted |
| `_assign_free`, `_average_roll` | - | Skip the injured; an area as an argument; the response step for run 3 |

**Multi-tick tests, checked for a threat that would now change them.** T24 and T25 play each
game to its end on purpose. T1 to T4, T6, T7, T10, T14, T16, T18, T19 and T21 to T23 run one
tick, or one more to make the threat: what a forming check does there is in the test itself.

| Test | Ticks | Does a threat change it? |
|---|---|---|
| T5 | 2 | Yes: a bandit raid forms on the second tick. It takes nothing yet, so the seed stays and the log is now exact |
| T8 | 40 | Yes: threats form, strike and are answered. It gains a step that answers them. With that step seed 8 has hungry days, so the seed is now 28, with none |
| T9 | 200 | Yes: raids strike and a riot never ends. The stock is set to 1000 before every tick, so neither can end the game. Only the number of lines changes |
| T11 (A) | 18 | Yes, on purpose: a riot is averted |
| T12 (B), T13 (C) | 7 and 12, then 10 more | Yes, on purpose: a raid each |
| T15, T20, T28 | 10 or 11 after the end | The game is over, so nothing forms or strikes |
| T17 | 1 in each of two games | No threat forms in any of the four |
| T27 | 2 | On purpose |
| T29 (D) | 15 | On purpose: a riot of seven days |

**Other test files that run whole ticks and break** because of the Stage C day:

| File | Methods | New values in |
|---|---|---|
| `tests/test_imperial_tribute.gd` | `test_t14_judged_when_the_tick_is_complete` | `imperial-tribute.md` |
| `tests/test_population.gd` | `test_t18_whole_days` | `resources.md` |
| `tests/test_random_events.gd` | `test_t7_inside_a_day` | `random-events.md` |
| `tests/test_tasks.gd` | `test_duration_task_completes_on_fifth_tick_and_releases_agent`, `test_t27_the_same_task_again`, `test_t29_three_workers_over_two_days`, `test_t35_the_audit_finishes_as_before` | `tasks.md` |
| `tests/test_main_screen.gd` | `test_t28_walkthrough`, `test_t30_low_materials_alert`, `test_t31_alert_once_per_tribute`, `test_t32_game_over`, `test_t33_blocked_controls`, `test_t33_blocked_controls_refresh_nothing`, `test_t34_new_game_after_game_over`, `test_t35_alert_behind_the_question`, `test_t35_alert_behind_a_message`, `test_m15_oldest_first`, `test_t38_payout_and_the_same_pair_again`, `test_t40_game_over_by_famine`, `test_t41_blocked_controls_and_new_game_after_famine`, `test_t42_a_full_meal_clears_the_hunger_line`, `test_t43_alert_for_the_second_tribute` | `main-screen.md` |

Five more methods in `tests/test_random_events.gd` break only because two events are retired.
`random-events.md` lists them.

## Open questions

Each has a default, so none of them blocks the builder.

1. **Where does the threat step fall in the day?** Default: after the meal and before
   tribute. A bandit raid can then cause a missed tribute the same day, while lost food is
   missed only at the next day's meal. `threats.md` has the same default.
2. **How are averted threats counted?** The roadmap asks for "at least 70% of threats".
   Default: averted before the strike, over all threats formed, including those still open
   when a game ends. A riot put down after it broke out does not count as averted. In the 200
   games 37 threats were still open before their strike; leaving them out would give 79.1%
   instead of 76.9%.
3. **Is it acceptable that a game which answers every threat can still end before Day 40?**
   About 1 in 30 does. Default: yes. The roadmap sets only a median and a share for Stage C.
4. **How are the seeds for the balance check chosen?** The roadmap asks for fixed seeds.
   Default: the first block of 200 consecutive seeds that meets every line, which is 1 to 200.
5. **What does "the best Security dice" mean?** Default: the highest average roll of the
   Security pool, without the need bonus, and list order for ties.
6. **Does the policy also answer a riot that has broken out?** Default: yes. The roadmap says
   "whenever one exists", and the response task is still there.
7. **Does famine end the day at once?** `hub/decisions.md` says that three hungry days end
   the game, not what happens to the rest of that day. Default: yes, as with a missed
   tribute. There is no threat step, no tribute and no event check.
8. **Does the failing day end at once?** Default: yes. The tick stops after the
   missed line, with no event check.
9. **Is the comparison with the prototype retired?** The owner made the Godot game the
   authority on its own behaviour, but did not name this check. Default: yes. The recorded
   scenarios replace it, and nothing is compared with `reference/` any more.
10. **Should `GameState` add the starting tasks itself?** Default: yes, as in G2 and in
    `tasks.md`, so that no interface code is needed to start a game.
11. **Should daily income be logged?** Default: no. See `resources.md`.
12. **What does the countdown show after the game has ended?** Default: it stays where the
    last tick left it, which is 0 after a miss. The same goes for a threat's days.
13. **When is the low Materials alert judged?** Default: when the tick is complete,
    so that day's payouts, income, raid and event count.
14. **Where does the balance check go?** Default: `tests/test_balance.gd`, apart from the
    rule tests, so that the owner can see at once which tests tuning a number may break.
