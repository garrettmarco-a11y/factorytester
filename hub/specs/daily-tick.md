# The daily tick

`GameState` holds the whole simulation. One call to `advance_tick` moves it
forward by one day.

**Authority.** The Godot game is the authority on its own behaviour
(`hub/decisions.md`, "Stage B"). The rules marked "Stage B", "Stage C" or "Stage D" come
from the entry named beside them there. "Roadmap" means the acceptance lines under "Stage C"
in `hub/roadmap.md`, followed by the line's first words, and "Roadmap D" those under
"Stage D". A rule marked "default" is a working choice, listed under "Open questions".
"A failed tribute ends the game" and "The whole log can be read" are entries under "Changes from the prototype" in the same file. The other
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
- `favours.md`: the three tasks that arrive, informants, favours, calling one in, the log
  lines of all of these, and the Stage D constants in `Balance`.
- `random-events.md`: the event check, the events and their effects.
- `main-screen.md`: play, pause, speed, and how the state is shown.

## What the player sees

- A new game starts on day 1, with an empty log.
- Each tick is one day. The day number goes up by one, and the tribute
  countdown, task progress, resources, threat, informants, favours and log all change
  together. The player never sees a half-finished day. (`GDSAGui._advance_tick`)
- Each log line starts with the day it happened on, for example
  `Day 8: Imperial tribute of 30 Materials paid.`
- Within a day, log lines always come in the same order: tasks, then hunger, then the
  threat, then tribute, then a random event. The line that says a threat was averted or a
  riot was put down is a task line. (Stage B, "The population eats"; Stage C, "Threats
  count down" and "Threats strike after the meal and before tribute")
- The line of a new task comes with what brought it: `Informant Network` after the line of a
  threat that forms, `Court the Garrison` after the last task line or after a raid's strike
  line, `Court the Noble Houses` after the paid line. (Roadmap D, "A new game shows only"; the
  exact places are a default, open question 1)
- A favour is called in between two days. Its lines come after all the lines of the day shown
  and carry that day's number. (Stage D, "Favours, not standing"; the day is a default, open
  question 2)
- Informants finished today already give the longer warning to a threat that forms today. A
  favour earned today comes too late for today's strike or tribute. (G5)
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
| `tribute` | `ImperialTribute` | due in 7 days, 30 Materials, not failed, and `is_delayed`, `is_held` and `alert_passed` all `false`; see `imperial-tribute.md` |
| `threat` | `Threat` | `null`, meaning none; see `threats.md` |
| `frozen_days` | `int` | `0`, meaning that paying work is not frozen; see `threats.md` |
| `informant_days` | `int` | `0`, meaning that informants are not active; see `favours.md` |
| `soldiers_favours` | `int` | `0`; see `favours.md` |
| `nobles_favours` | `int` | `0`; see `favours.md` |

- `threat` and `frozen_days` came with Stage C. (Stage C, "One threat at a time, to
  start" and "Riots last until put down")
- `informant_days`, `soldiers_favours`, `nobles_favours` and the three new fields of `tribute`
  are new in Stage D. (Stage D, "Informants give earlier warning of threats", "Favours, not
  standing" and "The nobles' favour has two uses")
- `alert_passed` is one of the names shared by the Stage D specs. `imperial-tribute.md` and
  `favours.md` own what it does. No step of the day sets it to `true`, and nothing in this
  spec depends on it: it is `false` in every test and scenario here. (Open question 3)
- Each subordinate also has `injured_days`, 0 in a new game (`subordinates.md`; Stage C,
  "Injury is temporary"). A task has `is_response`, `false`, and `grant`, `NONE`, for the
  starting three (`tasks.md`; Stage C, "Threats count down"; Stage D, "Favours, not
  standing").
- A new game holds none of the three tasks that arrive later: `informants`, `garrison` and
  `nobles`. Below they are called by these ids. (Stage D, "Complexity deepens as the game goes
  on")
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
   task exist. `informants` has arrived too, straight after `response` in `tasks`. The seeds
   are those of `threats.md`, T4. They hold with any tasks, as long as nobody is assigned.

   | Seed | Threat |
   |---|---|
   | 63 | small gang raid |
   | 85 | small bandit raid |
   | 18 | small riot |

3. Set the resources, days until due, `hungry_days` and `threat.days_left` the test
   needs, and clear `events_log`. With `days_left` 1, the next tick is the strike day,
   day 3.
4. Make the assignments, then set the test's own seed.

"Add `garrison`" or "add `nobles`" means calling `add_task` with the values in `favours.md`,
F1. This logs nothing.

### G4. The order within a tick

`advance_tick() -> void` does these steps, in this order, and finishes the day
before it returns. (`GameState.advance_tick`; steps 0, 5, 7 and 8, the injuries and informants
in step 2, the arrivals in steps 4, 8 and 9, and the early end in step 9 come from
`hub/decisions.md`)

| Step | What happens | When | Owner |
|---|---|---|---|
| 0 | If the game is already over, return at once: steps 1 to 10 are not done | only if `is_game_over()` is `true` | this spec, G8 |
| 1 | `day` goes up by 1 | always | this spec |
| 2 | Days until due goes down by 1. Every `injured_days` above 0 goes down by 1. `informant_days` goes down by 1 if it is above 0 | always | `imperial-tribute.md`, `subordinates.md`, `favours.md` |
| 3 | Each task in `tasks` is worked, in list order. A finished paying task pays at once and goes back to 0. A finished granting task gives its informants or favour at once and goes back to 0. A finished response task ends the threat at once | tasks that have someone assigned and are not complete. While `frozen_days` is above 0, paying tasks are skipped and no others | `tasks.md`, `threats.md`, `favours.md` |
| 4 | All complete tasks are removed from `tasks`; the rest keep their order. A paying or granting task is at 0 by now, so it stays. Then `garrison` arrives, if the response task was finished in step 3 | always, once, after every task has been worked. The arrival only if `tasks` does not hold `garrison` | `tasks.md`, `favours.md` |
| 5 | `frozen_days` goes down by 1 | only if it is above 0 | `threats.md` |
| 6 | Income: Materials, Biologics, Minerals | always | `resources.md` |
| 7 | The meal. **If the city starved, the tick ends here** and steps 8 to 10 are not done | always | `resources.md` |
| 8 | The threat step: the forming check, the countdown, a strike, or a day of riot. If a threat forms, `informants` arrives after it. If a raid strikes, `garrison` arrives after it | always, exactly one of the four. An arrival only if `tasks` does not hold that task | `threats.md`, `favours.md` |
| 9 | Tribute is paid or failed. **If it failed, the tick ends here** and step 10 is not done. If it was paid, `nobles` arrives | only if days until due is 0 or less. The arrival only if `tasks` does not hold `nobles` | `imperial-tribute.md`, `favours.md` |
| 10 | The random event check, and the event if it passes | the check always; the event only if it passes | `random-events.md` |

"Always" means in every tick that gets as far as that step. Steps 1 to 7 are the
same whether or not the game then ends.

In step 7, `GameState` appends the lines returned by `population.eat(resources, day)`
to `events_log`, in order. `day` is the new day number.

In step 8, `hungry` is `true` when `population.hungry_days` is above 0. Step 7 has just
set it, so it speaks of today's meal. (Roadmap, "At most one threat") Likewise
`informants_active` is `true` when `informant_days` is above 0 at that moment, after steps 2
and 3. (Roadmap D, "Finishing `Informant Network`")

An arriving task is added at the end of `tasks`, with nobody on it, and its line is logged at
that moment. (Roadmap D, "A new game shows only"; `favours.md`, F2)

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
  "Riots last until put down". Its place: Stage C, "Threats strike after the meal and before
  tribute";
- the informants in step 2 and what granting tasks give in step 3: Stage D, "Informants give
  earlier warning of threats" and "Favours, not standing", and Roadmap D, "Finishing
  `Informant Network`" and "Finishing `Court the Garrison`";
- granting tasks that go on during a freeze in step 3: Stage D, "A work freeze does not stop
  Intelligence tasks";
- the arrivals in steps 4, 8 and 9: Stage D, "Complexity deepens as the game goes on", and
  Roadmap D, "A new game shows only". Their exact place is a default (open question 1).

**Between ticks.** The player can assign subordinates and call favours in. `favours.md`, F6 to
F8, owns the three calls. For the day they mean this. (Stage D, "The soldiers' favour" and "The
nobles' favour has two uses"; the day is a default, open question 2)

- A call belongs to the day shown. It does not move the day on, and its lines carry the current
  `day`, after every line of the last tick.
- What it does is complete when it returns, before the next step 1. A delay is in the countdown
  before the next step 2, a hold is waiting before the next step 9, and a threat that the
  garrison ended is gone before the next step 8, which then makes the forming check.
- It makes no draws. Between two ticks `rng.state` never moves.

### G5. What follows from the order

(`GameState.advance_tick`, unless a decision is named)

- **Log lines carry the new day number.** The first tick of a game logs `Day 2`.
  In play nothing is ever logged for day 1.
- **The first tribute is handled on the 7th tick, on day 8.** Each payment sets the
  next one 10 days later, so without a delay the ones after it fall on days 18, 28, 38 and so
  on. (Stage B, "Tribute climbs")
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
- **Informants finished today already warn of a threat that forms today.** They are set to 15
  in step 3, and the forming check is step 8. (Stage D, "Informants give earlier warning of
  threats")
- **Informants on their last day do not warn of a threat that forms the next day.** With
  `informant_days` 1 before a tick, step 2 makes it 0. (Roadmap D, "Finishing `Informant
  Network`")
- **A favour earned today cannot be used before today's strike or tribute.** It is banked in
  step 3, and calls are made only between ticks. A raid that strikes today is gone by then. A
  riot that breaks out today can still be put down after its first effect. A nobles' favour
  serves the next tribute, and none if today's was missed. (Default, open question 4)
- **A threat averted and a tribute paid on one day bring both tasks,** `garrison` first, in step
  4, and `nobles` in step 9. A threat that forms between them puts `response` and, if it is the
  first, `informants` between them in `tasks`. (Roadmap D, "A new game shows only")
- **A task that arrives is worked on the next day at the earliest.** Every arrival comes after
  step 3. (The same entry)
- **Tasks pay before a threat strikes.** What is paid today can be lost today. (The same
  entries)
- **A freeze covers the next day's work.** It is set in step 8, holds in the next tick's
  step 3, and is taken off in that tick's step 5. The three granting tasks go on during it.
  (Roadmap, "A work freeze"; Stage D, "A work freeze does not stop Intelligence tasks")
- **An injury costs three days of work.** It comes after that day's work, and the count
  goes down before each later day's. (Stage C, "Injury is temporary")
- **A day of hunger raises the odds of a threat the same day,** because the check comes
  after the meal. (Stage C, "Riots follow hunger")
- **A random event takes nothing** and cannot affect the same day's meal, threat or
  tribute. (Stage C, "The food riots and equipment malfunction random events are retired")
- **After a payment the counter restarts the same day.** Days until due is set to
  10 in step 9, after that day's decrease, so it is above 0 when that tick
  returns. The amount is already the next one: 10 larger, or the same if a hold was waiting.
  The payment has used up the hold and any delay, so both can be called in again before the
  next tick. (Stage B, "Tribute climbs"; Stage D, "The nobles' favour has two uses")
- **A delay moves every later tribute too.** The next one is counted from the day of the
  payment. (Stage D, the same entry)
- **After a miss the counter is not reset.** In normal play it is 0 when the
  failing tick returns, and it stays 0. ("A failed tribute ends the game")
- **The day the game ends has no random event**, and the missed line or the famine
  line is the last line the log ever gets. ("A failed tribute ends the game";
  Stage B, "Famine")
- **A day of famine has no tribute**, paid or missed, even if one was due.
  (Stage B, "Famine")
- **A day of famine has no threat step.** Nothing forms, counts down, strikes or riots,
  even if a threat was due to strike. (Stage B, "Famine")
- **A day of famine can bring `garrison` but never `informants` or `nobles`.** Task work comes
  before the meal, and the other two arrive after it. (Stage B, "Famine")
- **A day on which a tribute is missed has had its threat step.** A threat may have formed
  or struck that day. ("A failed tribute ends the game")
- **Finished tasks have let everyone go when the tick returns.** The subordinates can
  be assigned again before the next tick, also to the same paying or granting task, unless
  that faction's bank is now full. (Stage B, "Tasks pay out and repeat"; Roadmap D, "Finishing
  `Court the Garrison`")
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
- Steps 0, 1, 2, 5 and 6 log nothing, and step 4 only an arrival. Informants that run out in
  step 2 write no line (`favours.md`, F3). Nothing is logged by a full meal, a countdown that does
  not reach 0, or a forming check that forms nothing. A tick can add no lines at all.
- An accepted call adds its lines between two ticks. A refused call or assignment adds none.
  (Roadmap D, "The status panel shows the banked favours")

### G7. No scene needed

`advance_tick` works with no scene loaded and no node in the tree. No class in
`scripts/sim/` uses the scene tree, a node, a timer or a signal from the
interface. The interface calls `advance_tick`; the simulation never calls the
interface. (`hub/decisions.md`, "Simulation and interface are separate")

### G8. Game over

Two things end the game: a missed tribute (`hub/decisions.md`, "A failed tribute
ends the game") and a famine (`hub/decisions.md`, Stage B, "Famine"). Nothing else
does. Stage C and Stage D add no third way: raids and riots only take what the other two need.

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
| `tribute.is_delayed`, `is_held` | unchanged: they are not used up | unchanged |
| `population.size` | unchanged | unchanged |
| `population.hungry_days` | 0 after a full meal, otherwise one more than before; always below 3 | 3 |
| `population.starved` | `false` | `true` |
| `resources`: Materials | as before the tick, plus payouts and income, less what a bandit raid took that day | as before the tick, plus payouts and income |
| `resources`: Minerals | as before the tick, plus payouts and income | the same |
| `resources`: Biologics | as before the tick, plus payouts and income, less the meal and what a gang raid or riot took that day | 0 |
| `threat` | as the day's threat step left it | as before the tick, or `null` if its task was finished that day. `days_left` and `riot_days` have not moved |
| `frozen_days` | 1 if a riot froze work that day, otherwise 0 | 0 |
| `informant_days` | 15 if `informants` was finished that day, otherwise one less than before the tick, if it was above 0 | the same |
| `soldiers_favours`, `nobles_favours` | as before the tick, plus 1 for one earned that day | the same |
| each `injured_days` | one less than before the tick, if it was above 0; 3 for someone injured that day | one less than before the tick, if it was above 0 |
| `tasks`, `completed_tasks`, `subordinates` | as after an ordinary day's work and threat step (steps 3, 4 and 8), arrivals included. `nobles` does not arrive | as after an ordinary day's work (steps 3 and 4), with `garrison` if a threat ended that day |
| `events_log` | that day's task lines, the hungry line if there was one, the threat lines if there were any, then the missed line, last. Arrival lines are in their usual places | that day's task lines, with the arrival of `garrison` if there was one, the hungry line, then the famine line, last |
| `rng` | after that day's task, income and threat draws; no event draws | after that day's task and income draws only |

**After it.** Every later call to `advance_tick` returns at step 0. It changes
nothing at all: not the day, the countdown, tasks, subordinates, resources, the
population, the threat, the freeze, injuries, informants, favours or the log. It makes no
draws. A threat that was open stays open and never strikes. Informants that were active keep
their days.

**Calling in after it.** All three `can_` methods and all three calls return `false` and
change nothing, whatever is banked. No favour can bring a game back. (Default, open question 5;
`favours.md`, F6 to F8)

**What still works.** The state can be read as before.
`assign_subordinate_to_task` is unchanged: it can still return `true` and record
the assignment, but no work follows. The screen is what blocks Assign after game
over (`main-screen.md`).

**A new game.** A new `GameState` is a fresh game that is not over, also when it
is given the same generator. It has no threat, no freeze, nobody injured, no informants, no
favours, no delay and no hold, and only the three starting tasks, whatever the old one had.
Each later task arrives again when something calls for it. The old one stays over.

**The low Materials alert.** After each tick has returned, the screen asks
`tribute.is_low_materials_alert(resources)` once. `advance_tick` neither asks nor
stores anything about it. The rule is in `imperial-tribute.md`, R10. After a delay the
countdown can reach 3 a second time, and the alert is then given again if Materials are still
below the amount due. (Stage D, "The low Materials alert is given again after a delay"; open
question 3)

## Random draws, in order

Every draw in one tick. All of them use `rng`. (`GameState.advance_tick`) "Always"
means in every tick that reaches that step (G4).

| # | Step | Draw | When | Owner |
|---|---|---|---|---|
| 1 | 3 | One `randi_range(1, sides)` per die, in pool order, for each worker in the order they were assigned, for each worked task in list order | only for a skill-based task, and only for workers who take a turn: once a roll finishes the task, the workers after that one make no draws. Paying tasks make none while `frozen_days` is above 0. Response and granting tasks do | `tasks.md`, `dice-pools.md` |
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
  loss use no generator. Neither do arrivals, what a granting task gives, or calling a favour in.
- Informants change none of draws 5 to 8, only the days of warning. (Roadmap D, "Finishing
  `Informant Network`")
- **Stage D changes no draw of a game that does not work the new tasks.** With nobody on them
  they make none. (Follows from the table; confirmed under "The balance check")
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
  payout was not enough, the game ends all the same. A favour earned that day is banked and
  worth nothing.
- **Tribute paid and an event on the same day.** Both happen, and both are logged, in
  that order.
- **A payout, a raid and a tribute on the same day.** They happen in that order. The
  tribute is judged on what is left after the raid. (G5)
- **A threat was due to strike on the day of a famine.** It does not strike. It stays open
  with `days_left` 1, its task stays in `tasks`, and there is no threat line.
  (`hub/decisions.md`, Stage B, "Famine")
- **The response task is finished on the day of a famine.** The threat is averted, or the
  riot put down, and logged before the hungry line. If `garrison` is not there yet, it arrives,
  also before the hungry line. No forming check follows.
- **A threat forms on the day a tribute is missed.** Its line, and the arrival of `informants`
  if it is the first, come before the missed line. Both tasks are in `tasks`. Nothing comes of
  them.
- **Two tasks arrive on one day.** `garrison` and `nobles` can, and so can `informants` and
  `nobles`. All three cannot: `informants` comes with the first threat, and a threat is never
  over on the day it forms.
- **Informants are finished on the day their last day runs out.** The count goes from 1 to 0 in
  step 2 and to 15 in step 3, so there is no gap.
- **A riot freezes work on the day a tribute is missed.** `frozen_days` stays at 1.
- **A gang raid or a riot leaves too little food.** The next day is the hungry one, never
  the same day.
- **A freeze when nobody is on a paying task.** It passes in the same way, on the next day.
- **Assigning between ticks.** It takes effect in the next tick. It makes no draws
  and logs nothing. This includes moving a busy subordinate to the response task
  (`tasks.md`).
- **Calling in between ticks.** It takes effect at once, in the day shown. Several calls and
  assignments can be made between the same two ticks, in any order. Someone freed by a garrison
  call can be assigned before the next tick.
- **A call before the first tick.** It would log `Day 1`. In play there is nothing to call in
  then.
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
| the informants line for day 2 | `Day 2: NEW TASK: Informant Network is now available.` |
| the garrison line for day 2 | `Day 2: NEW TASK: Court the Garrison is now available.` |
| the nobles line for day 2 | `Day 2: NEW TASK: Court the Noble Houses is now available.` |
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
`frozen_days` 0, every `injured_days` 0, `is_response` `false` and `grant` `NONE` on every task,
`informant_days`, `soldiers_favours` and `nobles_favours` 0, `tribute.is_delayed`, `is_held` and
`alert_passed` `false`, `has_task` `false` for `informants`, `garrison` and `nobles`,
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
Day 3: NEW TASK: Court the Garrison is now available.
Day 3: Imperial tribute of 30 Materials paid.
Day 3: NEW TASK: Court the Noble Houses is now available.
Day 3: Merchant convoy arrives with trade opportunities.
```

Also expect day 3, `tasks` to be `forge`, `farm`, `informants`, `garrison`, `nobles`, all at
progress 0 with nobody on them, both subordinates free, `completed_tasks` empty, `threat`
`null`, days until due 10, the amount 40, `hungry_days` 0, the cause `NONE`, and resources 0, 0
and 21. The draws are 4; 1, then 3, 1, 1, then 0.0491, 1. No forming check is made on the day a
raid strikes. The next `rng.randi_range(1, 1000)` returns 182.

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
| Both arrivals at the end of the day | The garrison line comes after the paid line |

T21 and T22 catch a meal that comes after tribute, T18 and T27 a threat step that comes
before the meal, and T18 a raid that comes after tribute. T30 does for the Stage D steps what
this test does for the others.

**T4 (G5). Income counts, for any roll.** For each seed from 1 to 100: standard
setup with no tasks, Materials 29, days until due 1. Set the seed and tick once.
Exactly one line contains `tribute`, and it is the paid line for day 2 and 30. The nobles line
for day 2 comes straight after it. The paid line is the first line, except with seeds 2, 18, 24,
26, 63, 77 and 85: there a threat forms, and the paid line is the third, after a line that
contains `THREAT` and the informants line for day 2. `tasks` is `nobles`, or with those seven
seeds `response`, `informants`, `nobles`.

**T5 (G5). Not due yet.** Standard setup with no tasks, days until due 2, seed 1. Tick
once: days until due is 1 and the log is empty. Tick again: it is 10, the amount is 40, and
the log is exactly:

```
Day 3: THREAT: A large outland bandit raid is forming. It strikes in 4 days.
Day 3: NEW TASK: Informant Network is now available.
Day 3: Imperial tribute of 30 Materials paid.
Day 3: NEW TASK: Court the Noble Houses is now available.
```

`tasks` is `response`, `informants`, `nobles`.

**T6 (edge case). Overdue counter.** Standard setup with no tasks, days until due
0, seed 1. Tick once. The log is the paid line for day 2 and 30 and the nobles line for day 2,
days until due is 10 and the amount is 40.
Do it again from a new state with Materials 0: the only log line is the missed line for
day 2, days until due is -1, the amount is 30, the cause is `TRIBUTE`, and `tasks` is empty.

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

T29 (Scenario D) covers the draws of a riot, T35 (Scenario E) those of granting tasks,
`threats.md` T5 those of forming on a hungry day.

**T8 (same seed, same result).** Do the following twice, each time from scratch
with a new generator with seed 28: construct a `GameState` and tick 40 times. Before
each tick:

1. If there is a response task with nobody on it, and `illyana` is uninjured, assign
   `illyana` to it, whether busy or free.
2. Go through `vex`, `korrath` and `illyana` in that order and assign each one who is free
   and uninjured: `vex` to `quota`, `korrath` and `illyana` to `harvest`.

Both runs have the same day, `events_log`, resources, days until due, amount,
`hungry_days`, threat, `frozen_days`, every `injured_days`, `informant_days`, both favours, ids
and progress of every task, ids in `completed_tasks`, and `rng.state`.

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

The informants line comes on Day 7, the nobles line on Day 8 and the garrison line on Day 10,
and no arrival line comes again. At the end `tasks` is `quota`, `harvest`, `audit`,
`informants`, `nobles`, `garrison`. Nobody works the last three, so they are at progress 0, and
`informant_days` and both favours are 0.

The assignments have to be repeated because everyone is freed at each payout. Left
alone, the city would starve long before tick 40.

**T9 (G6). The log is never trimmed.** Standard setup with task `watch`,
"Long Watch", Logistics, duration 1000, assigned to `agent`, and seed 1. Set Materials
to 1000 and Biologics to 1000 before each tick, so that no tribute can be missed and no
day can be hungry with any seed: the largest tribute in the test is 220, and a raid takes at
most 30 on top of it. Nobody answers any threat. Tick 200 times.
After each tick, the lines that were there before the tick are unchanged and
still at the start of the log. At the end there are at least 200 lines (253 with this
seed), the first is `Day 2: Test Administrator made 1 progress on Long Watch`, and
every line starts with `Day `. The day is 201, the amount is 230 and `is_game_over()` is
`false`.

A small riot breaks out on Day 61 and is never put down, so `threat.riot_days` is 141 at
the end. It injures `agent` on Day 62, and nobody assigns `agent` again, so `watch` stays
at 61. From then on the riot writes at least one line every day. Three of the lines are
arrivals: the informants line on Day 3, the garrison line on Day 7 and the nobles line on Day 8.

**T10 (G7). No scene.** In a test, check that
`(Engine.get_main_loop() as SceneTree).current_scene` is `null`, then construct a
`GameState` and tick it once. The day is 2. The runner in `tests/run_tests.gd`
loads no scene. The verifier also checks by reading that every class in
`scripts/sim/` that is not only constants extends `RefCounted`, and that none uses a
node or scene tree.

**T11, T12, T13, T29 and T35** are the recorded scenarios below: A, B, C, D and E.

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
| `tasks` | `forge`, `farm`, `informants`, `garrison`, `nobles` | `forge`, `farm`, `response`, `informants` | `forge`, `farm`, `informants`, `garrison` |
| Lines after the four task lines | the raid line, the garrison line, the paid line for day 3 and 30, the nobles line, the convoy line | the hungry line for day 3, had 3; the famine line | the raid line, the garrison line, the missed line |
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
| `threat`; `completed_tasks` | `null`; empty | the same |
| `tasks` | `informants`, `garrison`, `nobles` | `informants`, `garrison` |
| `agent`'s `current_task` | `""` | `""` |
| Draws | 4; 3, 2, 1; 0.5230; 0.0729, 1 | 4; 3, 2, 1 |
| Next `rng.randi_range(1, 1000)` | 838 | 640 |

The logs:

```
Day 3: Test Administrator made 4 progress on Stop the Bandit Raid
Day 3: Task 'Stop the Bandit Raid' completed!
Day 3: The small outland bandit raid was averted.
Day 3: NEW TASK: Court the Garrison is now available.
Day 3: Imperial tribute of 30 Materials paid.
Day 3: NEW TASK: Court the Noble Houses is now available.
Day 3: Merchant convoy arrives with trade opportunities.
```

```
Day 3: Test Administrator made 4 progress on Stop the Bandit Raid
Day 3: The small outland bandit raid struck and took 15 Materials.
Day 3: NEW TASK: Court the Garrison is now available.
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
| `tasks` after Day 4 | `informants`, `garrison`, `response` | `response`, `informants` |
| Next `rng.randi_range(1, 1000)` | 49 | 145 |

The logs:

```
Day 3: The small underhive gang raid struck and took 14 Biologics.
Day 3: NEW TASK: Court the Garrison is now available.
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
| `tasks`; `completed_tasks` | empty; `push` | `nobles`; `push` |
| `agent`'s `current_task` | `""` | `""` |
| `threat`; `frozen_days` | `null`; 0 | `null`; 0 |
| Draws | 4; 3, 2, 1; 0.5230 | 4; 3, 2, 1; 0.5230; 0.0729, 1 |
| Next `rng.randi_range(1, 1000)` | 602 | 838 |

Both logs start with:

```
Day 2: Test Administrator made 4 progress on Last Push
Day 2: Task 'Last Push' completed!
```

With 26 the third and last line is the missed line for day 2. With 27 three more lines
follow: the paid line for day 2 and 30, the nobles line for day 2 and the convoy line for day 2.

With 26, `rng.state` equals that of a second generator with seed 2187 after
`randi_range(1, 6)`, `randi_range(1, 3)`, `randi_range(1, 2)`, `randi_range(0, 2)` and one
`randf()`, the forming check. The event check that is not made would have passed, as the
other column shows.

**T15 (G8). Nothing changes after a miss.** Take the state of T14 with 26
Materials after its tick. Add task `later`, "Later", Logistics, required 10, and
assign `agent` to it: this returns `true`. Note every field in the G8 table, with `alert_passed`,
each subordinate's `current_task` and `injured_days`, each task's progress and `assigned_subordinates`,
the cause, and `rng.state`. Tick ten more times. After each tick all of them are
as noted: day 2, days until due 0, resources 29, 28 and 21, `later` at progress 0
and still assigned to `agent`, three log lines. The missed line for day 2 is still
the last.

**T16 (G8). A miss for any roll.** For each seed from 1 to 100: standard setup with
no tasks, Materials 26, days until due 1. Set the seed and tick once. The last line is the
missed line for day 2. It is the only line, except with the seven seeds named in T4: there
it is the third of three, after a line that contains `THREAT` and the informants line for day 2.
`tasks` never holds `nobles`. On a second generator with the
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
| `tasks` | `forge`, `farm`, `response`, `informants`, `later` | `response`, `informants`, `later` |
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
| Lines after it | the missed line for day 2 | the paid line for day 2 and 30, the nobles line for day 2, the convoy line for day 2 |
| `tasks` | empty | `nobles` |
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

### Informants, favours and arrivals within the day

These tests use the third subordinate too where they say so: id `third`, name "Third
Administrator", each pool one D3. (Rules: G4 and G5; what the tasks give, `favours.md`)

**T30 (G4, G5). The Stage D day, in full: a threat averted, informants finished, a new threat and
a tribute on one day.** Standard setup with the second and third subordinates and a small bandit
raid. After the raid is made, add `forge`, "Forge", Logistics, required 10, which pays 5
Materials. Set resources to 50, 30 and 20, days until due to 1, `informant_days` to 1, the
progress of `response` to 11 and that of `informants` as below. Assign `agent` to `response`,
`second` to `informants` and `third` to `forge`. Set seed 361 and tick once. The draws are 1; 4;
1, then 2, 1, 1, then 0.0464, 0.3467, 0.8901, then 0.0433, 1.

| | `informants` at 9 of 10 | `informants` at 0 of 10 |
|---|---|---|
| `informant_days` after | 15 | 0 |
| `threat` | small riot, `days_left` 6 | small riot, `days_left` 3 |
| `informants` after | 0 of 10, nobody | 4 of 10, `second` |

In both: day 3, resources 22, 27 and 21, days until due 10, the amount 40, both favours 0,
`completed_tasks` empty, and the next `rng.randi_range(1, 1000)` returns 324. `tasks` is
`informants`, `forge` at 1 of 10 with `third`, `garrison`, `response` at 0 of 12 with nobody,
`nobles` at 0 of 20. The first column's log is:

```
Day 3: Test Administrator made 1 progress on Stop the Bandit Raid
Day 3: Task 'Stop the Bandit Raid' completed!
Day 3: The small outland bandit raid was averted.
Day 3: Second Administrator made 4 progress on Informant Network
Day 3: Task 'Informant Network' completed! Informants are active for 15 days.
Day 3: Third Administrator made 1 progress on Forge
Day 3: NEW TASK: Court the Garrison is now available.
Day 3: THREAT: A small riot is forming. It strikes in 6 days.
Day 3: Imperial tribute of 30 Materials paid.
Day 3: NEW TASK: Court the Noble Houses is now available.
Day 3: Merchant convoy arrives with trade opportunities.
```

In the second column the fifth line is missing and the forming line says `3 days`. What a wrong
order gives in the first column:

| Mistake | Result |
|---|---|
| `informant_days` goes down after task work | It is 14, not 15 |
| The forming check uses the count from the start of the day | The riot strikes in 3 days |
| `garrison` arrives straight after the averted line | Its line comes before `Second Administrator` |
| `garrison` arrives after the threat step | Its line comes after the forming line, and `garrison` after `response` in `tasks` |
| `nobles` arrives at the end of the day | Its line comes after the convoy line |

In the second column, if `informant_days` did not go down before the forming check, the riot would
strike in 6 days.

**T31 (G5, edge case). A nobles' favour earned on the day a tribute is due.** Standard setup. Add
`nobles` and set its progress to 19. Set Materials and `tribute.is_held` as below and days until
due to 1. Assign `agent` to `nobles`. Set seed 1 and tick once. The roll is 4.

| | Paid | Paid, with a hold waiting | Missed |
|---|---|---|---|
| Materials; `is_held` before | 50; `false` | 50; `true` | 20; `false` |
| Third and last line | the paid line for day 2 and 30 | the same | the missed line for day 2 |
| Resources after | 21, 28, 21 | 21, 28, 21 | 21, 28, 21 |
| `nobles_favours` | 1 | 1 | 1 |
| Days until due; amount | 10; 40 | 10; 30 | 0; 30 |
| `is_held` | `false` | `false` | `false` |
| `game_over_cause()` | `NONE` | `NONE` | `TRIBUTE` |
| `call_in_tribute_hold()` then returns | `true` | `true` | `false` |
| After it: `is_held`; `nobles_favours` | `true`; 0 | `true`; 0 | `false`; 1 |
| Next `rng.randi_range(1, 1000)` | 52 | 52 | 926 |

Today's favour does nothing for today's tribute: in the first column the amount has grown, and in
the third the game is over. In all three `nobles` is at 0 of 30 with nobody on it, and no arrival
line is logged, because `nobles` was there already. The first column's log after the call is:

```
Day 2: Test Administrator made 4 progress on Court the Noble Houses
Day 2: Task 'Court the Noble Houses' completed! +1 nobles' favour.
Day 2: Imperial tribute of 30 Materials paid.
Day 2: A nobles' favour was called in. The next tribute paid will not make the amount grow.
```

**T32 (G5). A soldiers' favour earned on the strike day.** Standard setup with the threat below. Add
`garrison` and set its progress to 14. Set resources to 50, 30 and 20 and `days_left` to 1. Assign
`agent` to `garrison`. Set seed 1 and tick once. Then call `call_in_garrison()`.

| | Small bandit raid | Small riot |
|---|---|---|
| Resources after the tick | 36, 28, 21 | 51, 28, 21 |
| `threat` after the tick | `null` | small riot, `days_left` 0, `riot_days` 1 |
| `soldiers_favours` after the tick | 1 | 1 |
| The call returns | `false` | `true` |
| `soldiers_favours` after the call | 1 | 0 |
| `threat`; `frozen_days` after the call | `null`; 0 | `null`; 1 |
| `tasks` after the call | `informants`, `garrison` | the same |
| Next `rng.randi_range(1, 1000)` | 926 | 52 |

The logs:

```
Day 3: Test Administrator made 4 progress on Court the Garrison
Day 3: Task 'Court the Garrison' completed! +1 soldiers' favour.
Day 3: The small outland bandit raid struck and took 15 Materials.
```

```
Day 3: Test Administrator made 4 progress on Court the Garrison
Day 3: Task 'Court the Garrison' completed! +1 soldiers' favour.
Day 3: The small riot has broken out.
Day 3: The riot froze work. Paying tasks will not advance tomorrow.
Day 3: A soldiers' favour was called in. The garrison made 12 progress on Put Down the Riot.
Day 3: Task 'Put Down the Riot' completed!
Day 3: The small riot was put down after 1 day.
```

The favour is too late for the first strike. It ends the riot, but the freeze stays.

**T33 (G4, G5, edge case). A famine on a day a threat was averted.** Standard setup with a small
bandit raid. Set resources to 1000, "Biologics" and 20, `hungry_days` to 2, days until due to 1,
`informant_days` to 5 and the progress of `response` to 11. Assign `agent` to `response`. Set seed 1
and tick once.

| | Biologics 0 | Biologics 5 |
|---|---|---|
| `game_over_cause()` | `FAMINE` | `NONE` |
| Resources after | 1001, 0, 21 | 971, 3, 21 |
| `hungry_days` | 3 | 0 |
| Days until due; amount | 0; 30 | 10; 40 |
| `threat`; `informant_days` | `null`; 4 | `null`; 4 |
| `tasks` | `informants`, `garrison` | `informants`, `garrison`, `nobles` |
| Next `rng.randi_range(1, 1000)` | 490 | 52 |

The logs:

```
Day 3: Test Administrator made 4 progress on Stop the Bandit Raid
Day 3: Task 'Stop the Bandit Raid' completed!
Day 3: The small outland bandit raid was averted.
Day 3: NEW TASK: Court the Garrison is now available.
Day 3: The city went hungry. It needed 4 Biologics and had 2.
Day 3: FAMINE: The city has starved.
```

```
Day 3: Test Administrator made 4 progress on Stop the Bandit Raid
Day 3: Task 'Stop the Bandit Raid' completed!
Day 3: The small outland bandit raid was averted.
Day 3: NEW TASK: Court the Garrison is now available.
Day 3: Imperial tribute of 30 Materials paid.
Day 3: NEW TASK: Court the Noble Houses is now available.
```

**T34 (G8). Nothing can be called in after the end, and the new game after it.** Do this twice,
once for each cause. Standard setup with the second subordinate and a small bandit raid. Add
`garrison`, then `nobles`. Set `soldiers_favours` to 1, `nobles_favours` to 2, `informant_days` to 5,
days until due to 1, Minerals to 20 and the values below. Set seed 1 and tick once.

| | `TRIBUTE` | `FAMINE` |
|---|---|---|
| Set Materials, Biologics, `hungry_days` | 0, 30, 0 | 50, 0, 2 |
| Resources after | 1, 27, 21 | 51, 0, 21 |
| `threat` | small bandit raid, `days_left` 2 | small bandit raid, `days_left` 3 |
| Log | the missed line for day 3 | the hungry line for day 3, had 1; the famine line for day 3 |

In both, `informant_days` is 4, `soldiers_favours` 1, `nobles_favours` 2, days until due 0, the
amount 30, and `is_delayed`, `is_held` and `alert_passed` are `false`.

1. Add `later` as in T15. Assign `agent` to `later` and `second` to `response`: both return `true`.
2. Note the same values as in T15, with `informant_days`, both favours, all six fields of
   `tribute`, each task's `required_progress` and `rng.state`.
3. Ask each of the three `can_` methods and make each of the three calls. All six return `false`,
   and everything is as noted.
4. Tick ten more times. After each tick everything is as noted, and step 3 gives the same again.
5. Construct a second `GameState` with the same generator. It has every value of a new game in G1:
   `informant_days` and both favours 0, no delay and no hold, no threat, and only `quota`,
   `harvest` and `audit` in `tasks`.
6. Tick it once with nobody assigned. After either cause its log is empty, it still has only those
   three tasks, its resources are 51, 28 and 22, and the next `rng.randi_range(1, 1000)` returns
   972. The two causes give the same here: with these draws the famine skipped the forming check
   and the raid's countdown needed none.
7. The first `GameState` is still on day 3 and over, with its favours and its informants.

Two parts of the order cannot be seen from outside, so the verifier checks them by
reading the code: step 1 against step 2, and the removal in step 4 against steps 5 to 7. The
arrival in step 4 can be seen: in T33 it comes before the meal.

## The recorded scenarios

These are recordings of the Godot game itself. They replace the comparison with the
Python prototype, which is retired: the rules of Stage B have left the prototype
behind, and `reference/` is only a record. (`hub/decisions.md`, "Stage B", first
paragraph)

They catch a change that nobody meant to make. They do not show that a rule is right;
the other tests and the other specs do that.

**What Stage D changed.** A to D were played again in Godot with the Stage D rules. No draw, no
seed, no assignment and no column that was there before has changed, because nobody works a new
task in them. Only the arrival lines, the new tasks in `tasks` and the new columns are added.
(Roadmap D, "A new game shows only") Scenario E is new. It works the new tasks and calls favours
in.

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
   `hungry_days`, the threat, `frozen_days`, every `injured_days`, `informant_days`, both
   favours, `tribute.is_delayed` and `tribute.is_held`. Also compare
   `game_over_cause()` with what the scenario says. Keep a reference to each task from the
   start, because completed tasks leave `tasks`. Look `response` up in `tasks` each time,
   because each threat has a new one, and `informants`, `garrison` and `nobles` as well,
   because they arrive later.
   Report the tick number and the column of the first difference.
4. **Make the calls and assignments** listed for after that tick, in the order given. Each must
   return `true`, and no call may move `rng.state`. The row of the state table is from before
   them, straight after the tick.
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

- `response` is the progress of the response task, or a dash if there is none. `informants` and
  `garrison` are the same, with a dash until the task has arrived. `nobles` is written with what
  it needs, `4/20`, because that goes up.
- "Threat" is its size and kind, then `days_left`, then `riot_days`: `small bandit, 2, 0`.
  A dash is `null`.
- "Frozen" is `frozen_days`. "Injured" is the `injured_days` of each subordinate, in the
  order of `subordinates`.
- "Favours" is `soldiers_favours`, then `nobles_favours`. "Delayed, held" is
  `tribute.is_delayed`, then `tribute.is_held`. `tribute.alert_passed` is not in the tables. It
  is `false` throughout.

What the five cover:

| Behaviour | Where |
|---|---|
| Both payouts | A: Foundry Quota on ticks 3, 7, 11, 14, 16 and 18, Hydroponics Harvest on ticks 2, 5, 7, 9, 11, 13, 15 and 17 |
| A task assigned again after it pays | all five |
| Two workers on one task | A from tick 6, B from tick 4, C from tick 7, D from tick 13 |
| A worker who takes no turn because the task was just finished | A on ticks 7, 11 and 14; C on ticks 8, 10 and 12; D on tick 14 |
| The audit | A and E, ticks 1 to 5; D, ticks 2 to 5 and 9 |
| A task that does not pay, finished | A, D and E `audit`, B `sweep`, C `tally` |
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
| `informants` arrives | A tick 8, B tick 3, C tick 6, D tick 1, E tick 1 |
| `garrison` arrives after a threat averted, a raid, a riot put down | A tick 10; B tick 6 and C tick 9; D tick 11 and E tick 7 |
| `nobles` arrives | A, C, D and E tick 7 |
| `garrison` and `nobles` arrive on one day | E tick 7 |
| Two and three workers on a granting task | E, ticks 6, 9, 10, 14, 15 and 22; ticks 11 to 13 |
| A granting task worked on a frozen day | E tick 6 |
| Informants finished, and run out | E tick 6 and tick 21 |
| A threat announced with the longer warning | E tick 15: 6 days for a small raid |
| A favour of each faction earned | E: nobles' on ticks 10 and 13, soldiers' on tick 16 |
| The rising price of a nobles' favour | E: 20, 30, then 40 |
| A hold, a delay and the garrison called in | E, after ticks 10, 13 and 16 |
| A garrison call that averts a threat and frees a worker | E, after tick 16 |
| A tribute paid late and held, so the amount does not grow | E tick 22 |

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

| Tick | Day | `quota` | `harvest` | `audit` | `response` | `informants` | `garrison` | `nobles` | Materials | Biologics | Minerals | Days until due | Amount | Hungry days | Threat | Frozen | Injured | Informant days | Favours | Delayed, held |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 3 | 10 | 1 | - | - | - | - | 51 | 28 | 20 | 6 | 30 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 2 | 3 | 9 | 0 | 2 | - | - | - | - | 52 | 38 | 22 | 5 | 30 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 3 | 4 | 0 | 6 | 3 | - | - | - | - | 67 | 36 | 22 | 4 | 30 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 4 | 5 | 2 | 11 | 4 | - | - | - | - | 69 | 34 | 24 | 3 | 30 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 5 | 6 | 8 | 0 | 5 | - | - | - | - | 72 | 44 | 24 | 2 | 30 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 6 | 7 | 14 | 12 | 5 | - | - | - | - | 73 | 42 | 33 | 1 | 30 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 7 | 8 | 0 | 0 | 5 | - | - | - | 0/20 | 58 | 52 | 35 | 10 | 40 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 8 | 9 | 5 | 10 | 5 | 0 | 0 | - | 0/20 | 59 | 50 | 37 | 9 | 40 | 0 | small riot, 3, 0 | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 9 | 10 | 6 | 0 | 5 | 10 | 0 | - | 0/20 | 61 | 60 | 38 | 8 | 40 | 0 | small riot, 2, 0 | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 10 | 11 | 12 | 7 | 5 | - | 0 | 0 | 0/20 | 62 | 57 | 39 | 7 | 40 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 11 | 12 | 0 | 0 | 5 | - | 0 | 0 | 0/20 | 76 | 66 | 41 | 6 | 40 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 12 | 13 | 5 | 10 | 5 | - | 0 | 0 | 0/20 | 78 | 63 | 42 | 5 | 40 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 13 | 14 | 12 | 0 | 5 | - | 0 | 0 | 0/20 | 79 | 73 | 43 | 4 | 40 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 14 | 15 | 0 | 8 | 5 | - | 0 | 0 | 0/20 | 92 | 71 | 43 | 3 | 40 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 15 | 16 | 7 | 0 | 5 | - | 0 | 0 | 0/20 | 95 | 81 | 44 | 2 | 40 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 16 | 17 | 0 | 9 | 5 | - | 0 | 0 | 0/20 | 108 | 79 | 45 | 1 | 40 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 17 | 18 | 7 | 0 | 5 | - | 0 | 0 | 0/20 | 71 | 89 | 45 | 10 | 50 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 18 | 19 | 0 | 8 | 5 | - | 0 | 0 | 0/20 | 85 | 86 | 47 | 9 | 50 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |

`game_over_cause()` is `NONE` after every tick.

**At the end.** `completed_tasks` is `audit`: the response task is not in it. `tasks` is
`quota`, with nobody assigned, `harvest`, with `korrath`, and then `nobles`, `informants` and
`garrison`, with nobody. The log is:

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
Day 8: NEW TASK: Court the Noble Houses is now available.
Day 8: Heretic cell discovered in the manufacturing district.
Day 9: Administrator Vex made 2 progress on Foundry Quota
Day 9: Courtier Illyana made 3 progress on Foundry Quota
Day 9: Strategos Korrath made 10 progress on Hydroponics Harvest
Day 9: THREAT: A small riot is forming. It strikes in 3 days.
Day 9: NEW TASK: Informant Network is now available.
Day 10: Administrator Vex made 1 progress on Foundry Quota
Day 10: Strategos Korrath made 6 progress on Hydroponics Harvest
Day 10: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 10: Courtier Illyana made 10 progress on Put Down the Riot
Day 11: Administrator Vex made 6 progress on Foundry Quota
Day 11: Strategos Korrath made 7 progress on Hydroponics Harvest
Day 11: Courtier Illyana made 8 progress on Put Down the Riot
Day 11: Task 'Put Down the Riot' completed!
Day 11: The small riot was averted.
Day 11: NEW TASK: Court the Garrison is now available.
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

| Tick | Day | `sweep` | `crop` | `response` | `informants` | `garrison` | `nobles` | Materials | Biologics | Minerals | Days until due | Amount | Hungry days | Threat | Frozen | Injured | Informant days | Favours | Delayed, held |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 11 | 11 | - | - | - | - | 28 | 0 | 2 | 6 | 30 | 1 | - | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 2 | 3 | 16 | 27 | - | - | - | - | 31 | 0 | 3 | 5 | 30 | 2 | - | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 3 | 4 | 20 | 0 | 0 | 0 | - | - | 33 | 22 | 4 | 4 | 30 | 0 | small bandit, 3, 0 | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 4 | 5 | 20 | 12 | 0 | 0 | - | - | 35 | 20 | 5 | 3 | 30 | 0 | small bandit, 2, 0 | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 5 | 6 | 20 | 21 | 0 | 0 | - | - | 36 | 18 | 5 | 2 | 30 | 0 | small bandit, 1, 0 | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 6 | 7 | 20 | 0 | - | 0 | 0 | - | 24 | 41 | 7 | 1 | 30 | 0 | - | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 7 | 8 | 20 | 23 | - | 0 | 0 | - | 27 | 38 | 7 | 0 | 30 | 0 | - | 0 | 0, 0 | 0 | 0, 0 | no, no |

`game_over_cause()` is `NONE` after ticks 1 to 6 and `TRIBUTE` after tick 7. The tribute is
3 Materials short. Without the raid it would have been paid.

**After tick 7.** `completed_tasks` is `sweep`. `tasks` is `crop`, with `one` and `two`,
then `informants` and `garrison`, with nobody. The log is:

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
Day 4: NEW TASK: Informant Network is now available.
Day 4: Merchant convoy arrives with trade opportunities.
Day 5: Agent One made 7 progress on Crop
Day 5: Agent Two made 5 progress on Crop
Day 6: Agent One made 7 progress on Crop
Day 6: Agent Two made 2 progress on Crop
Day 7: Agent One made 14 progress on Crop
Day 7: Task 'Crop' completed! +25 Biologics.
Day 7: Agent Two made 3 progress on Stop the Bandit Raid
Day 7: The small outland bandit raid struck and took 15 Materials.
Day 7: NEW TASK: Court the Garrison is now available.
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

| Tick | Day | `ore` | `tally` | `response` | `informants` | `garrison` | `nobles` | Materials | Biologics | Minerals | Days until due | Amount | Hungry days | Threat | Frozen | Injured | Informant days | Favours | Delayed, held |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 9 | 1 | - | - | - | - | 11 | 32 | 2 | 6 | 30 | 0 | - | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 2 | 3 | 0 | 2 | - | - | - | - | 23 | 30 | 3 | 5 | 30 | 0 | - | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 3 | 4 | 16 | 3 | - | - | - | - | 24 | 27 | 5 | 4 | 30 | 0 | - | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 4 | 5 | 0 | 4 | - | - | - | - | 36 | 24 | 7 | 3 | 30 | 0 | - | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 5 | 6 | 11 | 5 | - | - | - | - | 37 | 21 | 8 | 2 | 30 | 0 | - | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 6 | 7 | 0 | 6 | 0 | 0 | - | - | 50 | 19 | 12 | 1 | 30 | 0 | small gang, 3, 0 | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 7 | 8 | 13 | 6 | 0 | 0 | - | 0/20 | 21 | 17 | 12 | 10 | 40 | 0 | small gang, 2, 0 | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 8 | 9 | 0 | 6 | 0 | 0 | - | 0/20 | 33 | 14 | 13 | 9 | 40 | 0 | small gang, 1, 0 | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 9 | 10 | 19 | 6 | - | 0 | 0 | 0/20 | 36 | 0 | 14 | 8 | 40 | 0 | - | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 10 | 11 | 0 | 6 | - | 0 | 0 | 0/20 | 47 | 0 | 16 | 7 | 40 | 1 | - | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 11 | 12 | 18 | 6 | - | 0 | 0 | 0/20 | 50 | 0 | 18 | 6 | 40 | 2 | - | 0 | 0, 0 | 0 | 0, 0 | no, no |
| 12 | 13 | 0 | 6 | - | 0 | 0 | 0/20 | 62 | 0 | 19 | 5 | 40 | 3 | - | 0 | 0, 0 | 0 | 0, 0 | no, no |

`game_over_cause()` is `NONE` after ticks 1 to 11 and `FAMINE` after tick 12.

**After tick 12.** `completed_tasks` is `tally`. `tasks` is `ore`, `informants`, `nobles`
and `garrison`, with nobody assigned, and both subordinates are free. The log is:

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
Day 7: NEW TASK: Informant Network is now available.
Day 7: Asteroid mining yields extra minerals!
Day 8: Agent One made 11 progress on Ore
Day 8: Agent Two made 2 progress on Ore
Day 8: Imperial tribute of 30 Materials paid.
Day 8: NEW TASK: Court the Noble Houses is now available.
Day 8: Merchant convoy arrives with trade opportunities.
Day 9: Agent One made 12 progress on Ore
Day 9: Task 'Ore' completed! +10 Materials.
Day 10: Agent One made 18 progress on Ore
Day 10: Agent Two made 1 progress on Ore
Day 10: The small underhive gang raid struck and took 12 Biologics.
Day 10: NEW TASK: Court the Garrison is now available.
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

| Tick | Day | `quota` | `harvest` | `audit` | `response` | `informants` | `garrison` | `nobles` | Materials | Biologics | Minerals | Days until due | Amount | Hungry days | Threat | Frozen | Injured | Informant days | Favours | Delayed, held |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 10 | 8 | 0 | 0 | 0 | - | - | 53 | 28 | 26 | 6 | 30 | 0 | small riot, 3, 0 | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 2 | 3 | 0 | 0 | 1 | 0 | 0 | - | - | 66 | 37 | 26 | 5 | 30 | 0 | small riot, 2, 0 | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 3 | 4 | 11 | 7 | 2 | 0 | 0 | - | - | 69 | 35 | 32 | 4 | 30 | 0 | small riot, 1, 0 | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 4 | 5 | 0 | 0 | 3 | 0 | 0 | - | - | 84 | 45 | 32 | 3 | 30 | 0 | small riot, 0, 1 | 1 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 5 | 6 | 0 | 0 | 4 | 0 | 0 | - | - | 85 | 43 | 34 | 2 | 30 | 0 | small riot, 0, 2 | 0 | 0, 0, 3 | 0 | 0, 0 | no, no |
| 6 | 7 | 7 | 5 | 4 | 0 | 0 | - | - | 86 | 40 | 36 | 1 | 30 | 0 | small riot, 0, 3 | 1 | 0, 0, 2 | 0 | 0, 0 | no, no |
| 7 | 8 | 7 | 5 | 4 | 0 | 0 | - | 0/20 | 57 | 37 | 36 | 10 | 40 | 0 | small riot, 0, 4 | 0 | 3, 0, 1 | 0 | 0, 0 | no, no |
| 8 | 9 | 7 | 9 | 4 | 0 | 0 | - | 0/20 | 60 | 20 | 38 | 9 | 40 | 0 | small riot, 0, 5 | 0 | 2, 0, 0 | 0 | 0, 0 | no, no |
| 9 | 10 | 7 | 9 | 5 | 10 | 0 | - | 0/20 | 63 | 2 | 40 | 8 | 40 | 0 | small riot, 0, 6 | 0 | 1, 0, 0 | 0 | 0, 0 | no, no |
| 10 | 11 | 7 | 12 | 5 | 11 | 0 | - | 0/20 | 64 | 0 | 41 | 7 | 40 | 0 | small riot, 0, 7 | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 11 | 12 | 11 | 14 | 5 | - | 0 | 0 | 0/20 | 67 | 0 | 42 | 6 | 40 | 1 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 12 | 13 | 14 | 0 | 5 | - | 0 | 0 | 0/20 | 69 | 10 | 42 | 5 | 40 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 13 | 14 | 0 | 8 | 5 | - | 0 | 0 | 0/20 | 84 | 7 | 43 | 4 | 40 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 14 | 15 | 2 | 0 | 5 | - | 0 | 0 | 0/20 | 86 | 16 | 43 | 3 | 40 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 15 | 16 | 14 | 0 | 5 | - | 0 | 0 | 0/20 | 88 | 25 | 45 | 2 | 40 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |

`game_over_cause()` is `NONE` after every tick.

**Injuries.** After tick 5, `illyana` is off `audit`, which stays at 4 with nobody on it.
After tick 7, `vex` is off `quota`, which stays at 7. After each of ticks 5, 6 and 7,
assigning `illyana` to `audit` returns `false` and changes nothing.

**At the end.** `completed_tasks` is `audit`. `tasks` is `quota`, with `vex`, then `harvest`,
`informants`, `nobles` and `garrison`, with nobody assigned. The log is:

```
Day 2: Administrator Vex made 10 progress on Foundry Quota
Day 2: Strategos Korrath made 8 progress on Hydroponics Harvest
Day 2: THREAT: A small riot is forming. It strikes in 3 days.
Day 2: NEW TASK: Informant Network is now available.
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
Day 8: NEW TASK: Court the Noble Houses is now available.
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
Day 12: NEW TASK: Court the Garrison is now available.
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

### Scenario E (T35): a full new game, 22 ticks, informants, both kinds of favour and all three calls

**Setup.** `GameState.new(rng)` with seed 977. Do not set the seed again.

**Calls and assignments**, in this order. A call is in bold:

| When | Do |
|---|---|
| At the start | `vex` to `quota`; `korrath` to `harvest`; `illyana` to `audit` |
| After tick 1 | `vex` to `response`, leaving `quota` |
| After tick 4 | `korrath` to `informants` |
| After tick 5 | `illyana` to `informants` |
| After tick 6 | `illyana` to `quota` |
| After tick 7 | `vex` to `nobles` |
| After tick 8 | `illyana` to `nobles` |
| After tick 9 | `korrath` to `nobles` |
| After tick 10 (before tick 11) | **`call_in_tribute_hold()`**; `vex`, `korrath`, `illyana` to `nobles` |
| After tick 13 (before tick 14) | **`call_in_tribute_delay()`**; `vex` to `harvest`; `korrath` to `garrison`; `illyana` to `garrison` |
| After tick 15 | `vex` to `response`, leaving `harvest` |
| After tick 16 (before tick 17) | **`call_in_garrison()`**; `vex` to `harvest`; `korrath` to `harvest`; `illyana` to `quota` |
| After tick 17 | `vex` to `harvest`; `korrath` to `harvest` |
| After tick 19 | `vex` to `quota`; `korrath` to `harvest` |
| After tick 21 | `vex` to `informants`; `illyana` to `informants` |

Straight after each call, before the assignments beside it:

| Call | Day | Favours | Days until due | Amount | Delayed, held | Also |
|---|---|---|---|---|---|---|
| Hold | 11 | 0, 0 | 7 | 40 | no, yes | |
| Delay | 14 | 0, 0 | 9, from 4 | 40 | yes, yes | |
| Garrison | 17 | 0, 0 | 6 | 40 | yes, yes | `threat` is `null`, `response` is gone from `tasks`, and `vex`, who was on it, is free |

**Draws at construction** (23; order in `subordinates.md`, S5), and the pools they give:

| Subordinate | Draws | Logistics | Security | Intelligence |
|---|---|---|---|---|
| `vex` | 2, 2, 2, 0.7265, 0.3126, 0.8206, 3 | D10 | D10 | D10 |
| `korrath` | 2, 0, 0, 0.3694, 0.4916, 0.7577, 1 | D10 | D3 | D3 |
| `illyana` | 0, 0, 1, 0.3550, 0.0523, 1, 0.0674, 0, 0 | D3 | D3, D6 | D6, D3 |

**Draws in each tick:**

| Tick | Tasks | Resources | Threat | Event |
|---|---|---|---|---|
| 1 | D10 10; D10 6 | 1, 2, 2 | 0.0649, 0.4793, 0.1202 | 0.2036 |
| 2 | D10 2; D10 5 | 3, 2, 1 | - | 0.2603 |
| 3 | D10 4; D10 3 | 2, 1, 0 | - | 0.6471 |
| 4 | D10 10; D10 5 | 2, 2, 0 | - | 0.8412 |
| 5 | D10 1; D3 1 | 1, 2, 0 | 0.6605 | 0.3272 |
| 6 | D10 9; D3 3 / D6 4, D3 2 | 3, 1, 0 | 0.8869, 1 of 0 to 2 | 0.0344, 1 |
| 7 | D3 2; D10 10 | 2, 2, 0 | 0.3749 | 0.5245 |
| 8 | D3 3; D10 4 | 2, 2, 0 | 0.5004 | 0.5242 |
| 9 | D10 5 / D6 1, D3 2 | 2, 2, 0 | 0.8478 | 0.9701 |
| 10 | D10 5 / D6 5, D3 1 | 2, 1, 1 | 0.7521 | 0.5351 |
| 11 | D10 6 / D3 1 / D6 2, D3 2 | 3, 1, 1 | 0.7421 | 0.9347 |
| 12 | D10 7 / D3 2 / D6 2, D3 1 | 3, 2, 0 | 0.1768 | 0.5664 |
| 13 | D10 1 / D3 1 / D6 6, D3 2 | 3, 1, 1 | 0.4886 | 0.4921 |
| 14 | D10 3; D3 2 / D6 2, D3 2 | 1, 1, 1 | 0.5042 | 0.2843 |
| 15 | D10 3; D3 2 / D6 2, D3 3 | 1, 2, 1 | 0.0737, 0.5248, 0.4139, 0.8122 | 0.3923 |
| 16 | D3 2; D10 9 | 2, 1, 0 | - | 0.4129 |
| 17 | D3 1; D10 9 | 2, 2, 0 | 0.1097 | 0.1284 |
| 18 | D3 2; D10 1 / D10 7 | 2, 1, 0 | 0.6495 | 0.5955 |
| 19 | D3 1; D10 5 / D10 7 | 1, 2, 2 | 0.9209 | 0.7377 |
| 20 | D3 1 / D10 5; D10 7 | 3, 2, 1 | 0.3305 | 0.5336 |
| 21 | D3 2 / D10 8; D10 1 | 1, 1, 2 | 0.6512 | 0.6957 |
| 22 | D10 6; D10 3 / D6 2, D3 2 | 2, 1, 0 | 0.9131 | 0.0266, 0, 7 |

**State after each tick**, before the calls and assignments that follow it:

| Tick | Day | `quota` | `harvest` | `audit` | `response` | `informants` | `garrison` | `nobles` | Materials | Biologics | Minerals | Days until due | Amount | Hungry days | Threat | Frozen | Injured | Informant days | Favours | Delayed, held |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 10 | 6 | 1 | 0 | 0 | - | - | 51 | 28 | 22 | 6 | 30 | 0 | large riot, 4, 0 | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 2 | 3 | 10 | 8 | 2 | 5 | 0 | - | - | 54 | 26 | 23 | 5 | 30 | 0 | large riot, 3, 0 | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 3 | 4 | 10 | 12 | 3 | 8 | 0 | - | - | 56 | 23 | 23 | 4 | 30 | 0 | large riot, 2, 0 | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 4 | 5 | 10 | 0 | 4 | 13 | 0 | - | - | 58 | 33 | 23 | 3 | 30 | 0 | large riot, 1, 0 | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 5 | 6 | 10 | 0 | 5 | 14 | 1 | - | - | 59 | 31 | 23 | 2 | 30 | 0 | large riot, 0, 1 | 1 | 0, 0, 0 | 0 | 0, 0 | no, no |
| 6 | 7 | 10 | 0 | 5 | 23 | 0 | - | - | 62 | 28 | 23 | 1 | 30 | 0 | large riot, 0, 2 | 0 | 0, 3, 0 | 15 | 0, 0 | no, no |
| 7 | 8 | 12 | 0 | 5 | - | 0 | 0 | 0/20 | 34 | 26 | 23 | 10 | 40 | 0 | - | 0 | 0, 2, 0 | 14 | 0, 0 | no, no |
| 8 | 9 | 0 | 0 | 5 | - | 0 | 0 | 4/20 | 48 | 24 | 23 | 9 | 40 | 0 | - | 0 | 0, 1, 0 | 13 | 0, 0 | no, no |
| 9 | 10 | 0 | 0 | 5 | - | 0 | 0 | 12/20 | 50 | 22 | 23 | 8 | 40 | 0 | - | 0 | 0, 0, 0 | 12 | 0, 0 | no, no |
| 10 | 11 | 0 | 0 | 5 | - | 0 | 0 | 0/30 | 52 | 19 | 24 | 7 | 40 | 0 | - | 0 | 0, 0, 0 | 11 | 0, 1 | no, no |
| 11 | 12 | 0 | 0 | 5 | - | 0 | 0 | 11/30 | 55 | 16 | 25 | 6 | 40 | 0 | - | 0 | 0, 0, 0 | 10 | 0, 0 | no, yes |
| 12 | 13 | 0 | 0 | 5 | - | 0 | 0 | 23/30 | 58 | 14 | 25 | 5 | 40 | 0 | - | 0 | 0, 0, 0 | 9 | 0, 0 | no, yes |
| 13 | 14 | 0 | 0 | 5 | - | 0 | 0 | 0/40 | 61 | 11 | 26 | 4 | 40 | 0 | - | 0 | 0, 0, 0 | 8 | 0, 1 | no, yes |
| 14 | 15 | 0 | 3 | 5 | - | 0 | 6 | 0/40 | 62 | 8 | 27 | 8 | 40 | 0 | - | 0 | 0, 0, 0 | 7 | 0, 0 | yes, yes |
| 15 | 16 | 0 | 6 | 5 | 0 | 0 | 13 | 0/40 | 63 | 6 | 28 | 7 | 40 | 0 | small gang, 6, 0 | 0 | 0, 0, 0 | 6 | 0, 0 | yes, yes |
| 16 | 17 | 0 | 6 | 5 | 9 | 0 | 0 | 0/40 | 65 | 3 | 28 | 6 | 40 | 0 | small gang, 5, 0 | 0 | 0, 0, 0 | 5 | 1, 0 | yes, yes |
| 17 | 18 | 1 | 0 | 5 | - | 0 | 0 | 0/40 | 67 | 13 | 28 | 5 | 40 | 0 | - | 0 | 0, 0, 0 | 4 | 0, 0 | yes, yes |
| 18 | 19 | 3 | 8 | 5 | - | 0 | 0 | 0/40 | 69 | 10 | 28 | 4 | 40 | 0 | - | 0 | 0, 0, 0 | 3 | 0, 0 | yes, yes |
| 19 | 20 | 4 | 0 | 5 | - | 0 | 0 | 0/40 | 70 | 20 | 30 | 3 | 40 | 0 | - | 0 | 0, 0, 0 | 2 | 0, 0 | yes, yes |
| 20 | 21 | 10 | 7 | 5 | - | 0 | 0 | 0/40 | 73 | 18 | 31 | 2 | 40 | 0 | - | 0 | 0, 0, 0 | 1 | 0, 0 | yes, yes |
| 21 | 22 | 0 | 8 | 5 | - | 0 | 0 | 0/40 | 86 | 15 | 33 | 1 | 40 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | yes, yes |
| 22 | 23 | 0 | 14 | 5 | - | 7 | 0 | 0/40 | 48 | 12 | 40 | 10 | 40 | 0 | - | 0 | 0, 0, 0 | 0 | 0, 0 | no, no |

`game_over_cause()` is `NONE` after every tick.

What to read from it:

- Tick 6 is a frozen day. `informants` is finished on it. No paying task has anybody on it.
- On tick 7 the riot is put down and the first tribute is paid, so `garrison` and `nobles` arrive
  on one day, in that order.
- On tick 16 `korrath` finishes `garrison`, so `illyana` takes no turn.
- Without the delay the second tribute would have fallen due on Day 18. It is paid on Day 23.
  Without the hold the amount would then be 50.

**At the end.** `completed_tasks` is `audit`. `tasks` is `quota`, with nobody assigned,
`harvest`, with `korrath`, `informants`, with `vex` and `illyana`, and then `garrison` and
`nobles`, with nobody. The log is:

```
Day 2: Administrator Vex made 10 progress on Foundry Quota
Day 2: Strategos Korrath made 6 progress on Hydroponics Harvest
Day 2: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 2: THREAT: A large riot is forming. It strikes in 4 days.
Day 2: NEW TASK: Informant Network is now available.
Day 3: Strategos Korrath made 2 progress on Hydroponics Harvest
Day 3: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 3: Administrator Vex made 5 progress on Put Down the Riot
Day 4: Strategos Korrath made 4 progress on Hydroponics Harvest
Day 4: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 4: Administrator Vex made 3 progress on Put Down the Riot
Day 5: Strategos Korrath made 10 progress on Hydroponics Harvest
Day 5: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 5: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 5: Administrator Vex made 5 progress on Put Down the Riot
Day 6: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 6: Task 'Test Action: Administrative Audit' completed!
Day 6: Administrator Vex made 1 progress on Put Down the Riot
Day 6: Strategos Korrath made 1 progress on Informant Network
Day 6: The large riot has broken out.
Day 6: The riot froze work. Paying tasks will not advance tomorrow.
Day 7: Administrator Vex made 9 progress on Put Down the Riot
Day 7: Strategos Korrath made 3 progress on Informant Network
Day 7: Courtier Illyana made 6 progress on Informant Network
Day 7: Task 'Informant Network' completed! Informants are active for 15 days.
Day 7: The riot injured Strategos Korrath, who cannot be assigned for 3 days.
Day 7: Merchant convoy arrives with trade opportunities.
Day 8: Courtier Illyana made 2 progress on Foundry Quota
Day 8: Administrator Vex made 10 progress on Put Down the Riot
Day 8: Task 'Put Down the Riot' completed!
Day 8: The large riot was put down after 2 days.
Day 8: NEW TASK: Court the Garrison is now available.
Day 8: Imperial tribute of 30 Materials paid.
Day 8: NEW TASK: Court the Noble Houses is now available.
Day 9: Courtier Illyana made 3 progress on Foundry Quota
Day 9: Task 'Foundry Quota' completed! +12 Materials.
Day 9: Administrator Vex made 4 progress on Court the Noble Houses
Day 10: Administrator Vex made 5 progress on Court the Noble Houses
Day 10: Courtier Illyana made 3 progress on Court the Noble Houses
Day 11: Administrator Vex made 5 progress on Court the Noble Houses
Day 11: Courtier Illyana made 6 progress on Court the Noble Houses
Day 11: Task 'Court the Noble Houses' completed! +1 nobles' favour.
Day 11: A nobles' favour was called in. The next tribute paid will not make the amount grow.
Day 12: Administrator Vex made 6 progress on Court the Noble Houses
Day 12: Strategos Korrath made 1 progress on Court the Noble Houses
Day 12: Courtier Illyana made 4 progress on Court the Noble Houses
Day 13: Administrator Vex made 7 progress on Court the Noble Houses
Day 13: Strategos Korrath made 2 progress on Court the Noble Houses
Day 13: Courtier Illyana made 3 progress on Court the Noble Houses
Day 14: Administrator Vex made 1 progress on Court the Noble Houses
Day 14: Strategos Korrath made 1 progress on Court the Noble Houses
Day 14: Courtier Illyana made 8 progress on Court the Noble Houses
Day 14: Task 'Court the Noble Houses' completed! +1 nobles' favour.
Day 14: A nobles' favour was called in. The tribute is due 5 days later.
Day 15: Administrator Vex made 3 progress on Hydroponics Harvest
Day 15: Strategos Korrath made 2 progress on Court the Garrison
Day 15: Courtier Illyana made 4 progress on Court the Garrison
Day 16: Administrator Vex made 3 progress on Hydroponics Harvest
Day 16: Strategos Korrath made 2 progress on Court the Garrison
Day 16: Courtier Illyana made 5 progress on Court the Garrison
Day 16: THREAT: A small underhive gang raid is forming. It strikes in 6 days.
Day 17: Strategos Korrath made 2 progress on Court the Garrison
Day 17: Task 'Court the Garrison' completed! +1 soldiers' favour.
Day 17: Administrator Vex made 9 progress on Stop the Gang Raid
Day 17: A soldiers' favour was called in. The garrison made 12 progress on Stop the Gang Raid.
Day 17: Task 'Stop the Gang Raid' completed!
Day 17: The small underhive gang raid was averted.
Day 18: Courtier Illyana made 1 progress on Foundry Quota
Day 18: Administrator Vex made 9 progress on Hydroponics Harvest
Day 18: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 19: Courtier Illyana made 2 progress on Foundry Quota
Day 19: Administrator Vex made 1 progress on Hydroponics Harvest
Day 19: Strategos Korrath made 7 progress on Hydroponics Harvest
Day 20: Courtier Illyana made 1 progress on Foundry Quota
Day 20: Administrator Vex made 5 progress on Hydroponics Harvest
Day 20: Strategos Korrath made 7 progress on Hydroponics Harvest
Day 20: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 21: Courtier Illyana made 1 progress on Foundry Quota
Day 21: Administrator Vex made 5 progress on Foundry Quota
Day 21: Strategos Korrath made 7 progress on Hydroponics Harvest
Day 22: Courtier Illyana made 2 progress on Foundry Quota
Day 22: Administrator Vex made 8 progress on Foundry Quota
Day 22: Task 'Foundry Quota' completed! +12 Materials.
Day 22: Strategos Korrath made 1 progress on Hydroponics Harvest
Day 23: Strategos Korrath made 6 progress on Hydroponics Harvest
Day 23: Administrator Vex made 3 progress on Informant Network
Day 23: Courtier Illyana made 4 progress on Informant Network
Day 23: Imperial tribute of 40 Materials paid.
Day 23: Asteroid mining yields extra minerals!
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
   makes the scenario's state and a second generator with the same seed. For Scenarios A, D
   and E it first makes the construction draws on the second generator.
3. Before each tick, note which tasks have workers, in what order, each task's progress,
   the threat, `frozen_days` and who is injured. From these, make that tick's task rolls on the second generator by following
   the draw table, stopping at the roll that finishes a task. Then make the three income
   draws. Note each result.
4. Tick the game. Unless the city starved, make the draws of the threat step on the second
   generator, following `threats.md`, "Random draws, in order". If the game is not over,
   make `randf()` and any event draws too.
5. Compare the two `state` values. If they differ, stop: the game did not follow the draw
   table, and nothing may be recorded until that is explained.
6. Print the row of draws and the row of state, `randf()` to four decimals. Make the calls and
   assignments for after that tick, and check that a call does not move the game's generator. At
   the end, print the log.
7. Read the new rows against the rules before putting them in this spec. A recording
   repeats whatever the code did, mistakes included.

To choose a seed for a new scenario, run steps 2 to 5 over many seeds and keep one that
shows the behaviour wanted.

## The balance check

This measures whether the balance numbers give the game the owner asked for. It is the
acceptance line "Over 200 games" of Stage C and of Stage D in `hub/roadmap.md`; the numbers come
from `hub/decisions.md`, "The numbers" in both stages. It has five runs of 200 games, one seed for
each game. The same seeds are used in all five.

The first three runs are those of Stage C, with their limits unchanged. The last two are new in
Stage D. Each adds one thing to the "threats answered" run, which is their baseline. (Roadmap D,
"Over 200 games")

**The three Stage C runs give exactly what they gave before.** Nobody works a new task in them,
so the new tasks make no draws. This was confirmed for all 2000 seeds of each run: a build without
the Stage D rules and one with them have the same resources, `rng.state`, freeze, assignments and
injuries, and both have a threat or neither, after every day of every game.

### One game

1. Make a new generator, set its `seed`, and call `GameState.new(rng)`. No generator is
   used for two games, and the seed is not set again.
2. For the four policies, rank the subordinates once (below).
3. Until the game is over: do what the run says, if it does anything, then tick.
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
`injured_days` is above 0. Assign the others to their **usual task**:

| Rank | Usual task |
|---|---|
| 1 | `quota` |
| 2 | `harvest` |
| 3 | `harvest` if Biologics at that moment are below 6 x `population.food_needed()`, which is 24; otherwise `quota` |

- The task goes with the rank. If rank 2 is injured, rank 3 does not take over their task.
- The choice for rank 3 is made only when they are free. They stay on that task until it
  pays, or until they are injured.
- Nobody is ever assigned to `response`, to `audit` or to a task that arrives.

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

**Run 4: informants.** Before each tick:

1. Step 1 of run 3. Answering a threat always comes first.
2. Go through the three in rank order as in run 2, with one exception. When rank 3's turn comes and
   they are free and uninjured, assign them to `informants` instead of their usual task if all of
   these are true:
   - `has_task("informants")`;
   - `informant_days` is below 3. This includes 0, also when informants were never active;
   - Biologics are 24 or more: 6 x `population.food_needed()`.

`garrison` and `nobles` are never worked, and no favour is ever called in.

**Run 5: nobles.** Before each tick:

1. If `can_call_in_tribute_hold()`, call `call_in_tribute_hold()`. (That this comes first is a
   default, open question 9)
2. Step 1 of run 3.
3. Go through the three in rank order as in run 2, with one exception. When rank 3's turn comes and
   they are free and uninjured, assign them to `nobles` instead of their usual task if all of these
   are true:
   - `has_task("nobles")`;
   - `nobles_favours` is below 2;
   - Biologics are 24 or more.

`informants` and `garrison` are never worked, and no delay is ever called in.

**In runs 4 and 5:**

- The conditions are looked at only when rank 3 is free. Once on the new task they stay until it is
  finished, even if food runs low, unless step 1 of run 3 moves them or a riot injures them. The task
  keeps its progress.
- If rank 3 has the best Security pool, they are the one who answers. Nobody else then works the new
  task.

In every policy, every assignment and every call that is made must return `true`.

**Counting threats.** A threat is formed when its `THREAT:` line is logged, and averted when
its response task was finished before the strike. The log holds every line, so count at the
end of each game:

- formed: the lines that contain `THREAT:`;
- averted: the lines that end with `was averted.`

The share is all averted over all formed in the 200 games. A riot that broke out and was then
put down is not averted. A threat still open when the game ends counts as formed and not as
averted. No run calls in the garrison, so every threat averted here was averted by work.

### T24. The check

Play 200 games of each run, one for each seed from **1 to 200**. The median of 200 last
days is the average of the 100th and the 101st in sorted order.

The Stage C runs:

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

The Stage D runs: (Roadmap D, "Over 200 games")

| | Informants | Nobles |
|---|---|---|
| Every game must end before Day 1000 | yes | yes |
| Median last day must be | - | at least 30 days later than in "threats answered" on the same seeds |
| Share of threats averted must be | 85% or more | - |
| **Measured:** lowest last day | 14 | 10 |
| **Measured:** median | 98 | 168, which is 70 days later than 98 |
| **Measured:** highest last day | 168 | 398 |
| **Measured:** how they ended | 6 famines, 194 missed tributes | 19 famines, 181 missed tributes |
| **Measured:** threats formed | 1291 | 2246 |
| **Measured:** averted | 1167, which is 90.4% | 1773, which is 78.9% |
| **Measured:** the new task was finished | 965 times | 1753 times |
| **Measured:** holds called in | 0 | 1746 |

The test checks only the rows above the measured ones. The measured values are for information,
so a small tuning of `Balance` does not break the test. The nobles' limit compares two medians
that the test itself has just measured, never the number 98. A failure message gives the run, its
lowest, median and highest last day, the seed of the lowest, the number of famines, and the
threats formed and averted. For the nobles run it also gives the median of the baseline.

**Time.** The five runs, 1000 games, took about 5 seconds of play in Godot 4.8, headless, on the PC
they were measured on: 0.1, 0.6, 1.2, 1.2 and 2.0 seconds, in the order above. With starting
Godot once for each run it was 7.3 seconds. The nobles test needs the "threats answered" run
again. Play it once and keep the result, or allow 1.2 seconds more. That is short enough to run
with every other test.

### T25. The policies are the ones described

T24 would still pass with slightly different policies. These last days are exact, for the
current `Balance` numbers:

| Seed | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Nobody assigned | 9 | 16 | 15 | 14 | 15 | 15 | 15 | 16 | 15 | 14 |
| Threats ignored | 28 | 58 | 19 | 25 | 88 | 76 | 17 | 24 | 45 | 35 |
| Threats answered | 58 | 128 | 11 | 78 | 108 | 118 | 88 | 88 | 88 | 88 |
| Informants | 58 | 128 | 48 | 88 | 88 | 118 | 14 | 98 | 88 | 88 |
| Nobles | 198 | 198 | 11 | 98 | 178 | 208 | 148 | 108 | 258 | 168 |

### How the seeds were chosen

Seeds 1 to 2000 were measured in Godot for all five runs and cut into ten blocks of 200. The first
block that meets every line for all runs is used, whole. That is the first of the ten. No single
seed was picked or left out, and no balance number, policy or limit was changed. All ten blocks
meet every line, so the result does not depend on the choice.

The Stage C runs:

| Seeds | Nobody: lowest, median, highest | Ignored: lowest, median, highest | Ignored: famines | Answered: lowest, median, highest | Answered: averted of formed |
|---|---|---|---|---|---|
| **1 to 200** | 9, 15, 18 | 10, 40.5, 138 | 178 | 10, 98, 168 | 1039 of 1351, 76.9% |
| 201 to 400 | 9, 15, 17 | 13, 41, 138 | 178 | 12, 108, 178 | 1054 of 1343, 78.5% |
| 401 to 600 | 9, 15, 18 | 11, 39.5, 129 | 178 | 22, 98, 168 | 1127 of 1397, 80.7% |
| 601 to 800 | 9, 15, 18 | 12, 38, 138 | 184 | 14, 98, 178 | 1180 of 1474, 80.1% |
| 801 to 1000 | 9, 15, 18 | 11, 38.5, 128 | 178 | 16, 98, 178 | 1062 of 1335, 79.6% |
| 1001 to 1200 | 9, 15, 18 | 11, 41.5, 158 | 178 | 20, 98, 178 | 1057 of 1352, 78.2% |
| 1201 to 1400 | 9, 15, 17 | 13, 38, 128 | 176 | 9, 98, 158 | 1061 of 1354, 78.4% |
| 1401 to 1600 | 9, 15, 18 | 11, 38, 128 | 182 | 22, 98, 168 | 1122 of 1425, 78.7% |
| 1601 to 1800 | 9, 15, 18 | 13, 36, 138 | 181 | 22, 98, 158 | 1133 of 1420, 79.8% |
| 1801 to 2000 | 9, 15, 18 | 10, 39, 123 | 176 | 20, 98, 178 | 1070 of 1372, 78.0% |
| All 2000 | 9, 15, 18 | 10, 38.5, 158 | 1789 | 9, 98, 178 | 10905 of 13823, 78.9% |

The Stage D runs:

| Seeds | Informants: lowest, median, highest | Informants: averted of formed | Nobles: lowest, median, highest | Nobles: averted of formed | Nobles: median later than answered by | All five runs meet every line |
|---|---|---|---|---|---|---|
| **1 to 200** | 14, 98, 168 | 1167 of 1291, 90.4% | 10, 168, 398 | 1773 of 2246, 78.9% | 70 days | **yes: used** |
| 201 to 400 | 12, 98, 158 | 1170 of 1290, 90.7% | 12, 153, 408 | 1769 of 2238, 79.0% | 45 days | yes |
| 401 to 600 | 20, 98, 168 | 1261 of 1388, 90.9% | 15, 158, 398 | 1907 of 2296, 83.1% | 60 days | yes |
| 601 to 800 | 14, 98, 168 | 1244 of 1361, 91.4% | 14, 158, 358 | 1945 of 2348, 82.8% | 60 days | yes |
| 801 to 1000 | 21, 98, 168 | 1194 of 1315, 90.8% | 21, 148, 418 | 1761 of 2168, 81.2% | 50 days | yes |
| 1001 to 1200 | 21, 98, 158 | 1171 of 1322, 88.6% | 23, 158, 408 | 1727 of 2167, 79.7% | 60 days | yes |
| 1201 to 1400 | 9, 98, 158 | 1188 of 1327, 89.5% | 9, 158, 418 | 1809 of 2267, 79.8% | 60 days | yes |
| 1401 to 1600 | 28, 98, 158 | 1269 of 1411, 89.9% | 14, 148, 438 | 1814 of 2226, 81.5% | 50 days | yes |
| 1601 to 1800 | 22, 98, 148 | 1248 of 1385, 90.1% | 14, 148, 458 | 1883 of 2306, 81.7% | 50 days | yes |
| 1801 to 2000 | 11, 88, 168 | 1180 of 1333, 88.5% | 15, 148, 368 | 1736 of 2167, 80.1% | 50 days | yes |
| All 2000 | 9, 98, 168 | 12092 of 13423, 90.1% | 9, 158, 458 | 18124 of 22429, 80.8% | 60 days | - |

No game of any run reached Day 1000. The longest, in the nobles run, ended on Day 458. With nobody
assigned, all 2000 games ended in famine.

**Early ends when threats are answered.** These games ended before Day 40. This is a real property
of the rules, and the check does not test for it.

| Run | Of the 200 used | Of all 2000 | Famines among the 2000 |
|---|---|---|---|
| Threats answered | 11 | 67 | 56 |
| Informants | 8 | 55 | 37 |
| Nobles | 8 | 77 | 70 |

**Against the owner's figures.** `hub/decisions.md`, Stage D, "The numbers", comes from a different
model. All 2000 games here give:

| | The owner's model | Godot |
|---|---|---|
| Threats averted, baseline | about 79% | 78.9% |
| Threats averted with help | over 90%, with informants and the garrison | 90.1%, with informants alone |
| Median last day, baseline | about 108 | 98 |
| Median last day with holds | about 168 | 158 |
| Holding the tribute adds | about 60 days | 60 days |

- Both agree that informants do not make the game longer: the median is 98 with and without them.
- The two medians are each 10 days lower here, and the gain is the same. Most games end on a day a
  tribute is due, on Day 88, 98, 108 and so on without a delay, so a median moves in steps of about
  10 days and a small difference between the models shows as a whole step. The planner's model for
  Stage C gave the same baseline a median of 98.
- The help is not the same: the owner's 90% includes calling in the garrison, and the informants run
  here never does. So in Godot informants alone do about as much as both did in the model. What
  makes the models differ there was not measured.

If a rule or a `Balance` number changes and the check fails, measure again and tell the
owner. Do not look for another block to make it pass.

## Existing tests that must change

The list comes from running every existing test, 292 methods, against a throwaway copy with the
Stage D rules: 52 fail, all because a task or an arrival line is now there. None stopped on a
script error, but `tests/run_tests.gd` would count one as a pass: search the output for
`SCRIPT ERROR` as well as `FAIL`.

In `tests/test_daily_tick.gd`, in the same order as the code. No draw, resource value or next
draw that a test had before has changed.

| Method | Fails? | What changes |
|---|---|---|
| `test_t1_new_game` | no | Gains the new fields, `grant` and `has_task` |
| `test_t3_step_order` | yes | Two arrival lines and three more tasks |
| `test_t4_income_counts_for_any_roll` | yes | The paid line is the third with seven seeds. The nobles line follows it |
| `test_t5_not_due_yet` | yes | Two arrival lines, and the tasks |
| `test_t6_overdue_counter` | no | Gains the whole log of the first case, and the tasks |
| `test_t8_same_seed_same_result` | no | Gains the days of the arrivals, the tasks at the end and the new fields |
| `test_t9_log_is_never_trimmed` | yes | 253 lines instead of 250 |
| `test_t11_scenario_a`, `test_t12_scenario_b`, `test_t13_scenario_c`, `test_t29_scenario_d` | yes | Arrival lines, more columns and more tasks at the end |
| `test_t14_failing_tick` | yes | With 27 Materials the nobles line and `nobles` |
| `test_t16_a_miss_for_any_roll` | yes | Three lines instead of two with seven seeds |
| `test_t17_new_game_after_game_over` | no | Uses `_check_new_game`, so it gains the new fields |
| `test_t18_a_payout_a_raid_and_a_tribute` | yes | Arrival lines and tasks |
| `test_t22_hungry_on_the_day_a_tribute_is_due` | yes | With 27 Materials the nobles line and `nobles` |
| `test_t26_a_response_task_on_the_strike_day` | yes | Arrival lines and tasks |
| `test_t27_lost_food_is_missed_the_next_day` | yes | The garrison line after the gang raid, and the tasks |
| `test_t28_famine_with_a_raid_due`, `test_t28_missed_tribute_during_a_riot` | yes | `informants` in the tasks |

- `test_t2_test_state_does_not_leak`, `test_t7_draw_table`, `test_t10_no_scene`,
  `test_t15_nothing_changes_after_a_miss`, `test_t19_starving_day`,
  `test_t20_nothing_changes_after_a_famine`, `test_t21_famine_on_the_day_a_tribute_is_due` and
  `test_t23_a_famine_for_any_roll` hold as they are. T15 and T20 use `_snapshot`, so they gain the
  new fields.
- T30 to T35 are new. T35 is Scenario E.
- Constants: `A_STATES`, `B_STATES`, `C_STATES` and `D_STATES` gain seven columns: `informants`,
  `garrison`, `nobles`, informant days, favours, and delayed and held as one. The four `_LOG`
  constants gain their arrival lines. The `_DRAWS` constants do not change. Those for E are new.
- Helpers that change: `_check_new_game` and `_snapshot` (the new fields, and each task's
  `required_progress` in `_snapshot`), `_check_ticks` (the new columns, tasks that arrive looked up
  by id each time, and calls among the things done after a tick), `_check_push` (the tasks, which
  are `nobles` when the tribute was paid), `_check_d_workers` (after ticks 5 and 6 `informants`
  follows `response`; after ticks 7 and 9 `informants` and `nobles` do) and `_play_t8` (the new
  values).
- The comment at the top of the file becomes T1 to T23 and T26 to T35.

In `tests/test_balance.gd` nothing fails.

| Method or constant | What changes |
|---|---|
| `test_t24_nobody_assigned`, `test_t24_threats_ignored`, `test_t24_threats_answered` | Nothing |
| Two new methods, for informants and for nobles | T24, the Stage D runs. The nobles one compares its median with that of "threats answered" |
| `test_t25_exact_last_days`, through `LAST_DAYS` | Two more rows |
| `_play_game` | Knows the two new runs, and calls in the hold in the nobles run |
| `_assign_free` | The exception for rank 3 in the two new runs |
| `FIRST_SEED`, `LAST_SEED` | Still 1 and 200. The comment above them may say that it holds for all five runs |

**Multi-tick tests, checked for a line or task that now arrives.** T24 and T25 play each game to
its end on purpose. T1 to T4, T6, T7, T10, T14, T16, T18, T19, T21 to T23, T26 and T30 to T33 run
one tick, or one more to make the threat: what arrives there is in the test itself.

| Test | Ticks | Does something arrive? |
|---|---|---|
| T5 | 2 | `informants` and `nobles`, both on the second tick |
| T8 | 40 | All three, on Days 7, 8 and 10. Nobody works them, so no other value changes |
| T9 | 200 | All three, on Days 3, 7 and 8. Three more lines |
| T11 (A) | 18 | All three, on ticks 7, 8 and 10 |
| T12 (B) | 7, then 10 more | `informants` on tick 3 and `garrison` on tick 6. The tribute is missed, so no `nobles`. Nothing after the end |
| T13 (C) | 12, then 10 more | All three, on ticks 6, 7 and 9. Nothing after the end |
| T15, T20, T28, T34 | 10 after the end, 11 in T20 | The game is over, so nothing arrives |
| T17 | 1 in each of two games | Nothing in any of the four |
| T27 | 2 | `garrison` on Day 3 after the gang raid. Nothing in the riot column. `informants` came with the threat |
| T29 (D) | 15 | All three, on ticks 1, 7 and 11 |
| T35 (E) | 22 | On purpose: ticks 1 and 7 |

**Other test files that run whole ticks and break** because of the Stage D day:

| File | Methods | New values in |
|---|---|---|
| `tests/test_imperial_tribute.gd` | `test_t14_judged_when_the_tick_is_complete` | `imperial-tribute.md` |
| `tests/test_random_events.gd` | `test_t7_inside_a_day` | `random-events.md` |
| `tests/test_tasks.gd` | `test_t39_the_response_task`, `test_t40_one_two_and_three_workers`, `test_t41_finished_with_nobody_or_somebody_still_to_come`, `test_t42_a_riot_is_put_down`, `test_t43_moved_from_a_shared_paying_task`, `test_t44_moved_from_a_paying_task_held_alone`, `test_t45_moved_from_the_audit`, `test_t47_repeating_an_assignment_to_the_response_task`, `test_t49_a_frozen_day_and_the_day_after`, `test_t52_finished_on_a_frozen_day`, `test_t54_a_raid_strikes`, `test_a_move_from_a_task_that_is_gone` | `tasks.md` |
| `tests/test_threats.gd` | `test_t4_forming_within_a_day`, `test_t4_forming_on_a_hungry_day`, `test_t6_the_countdown`, `test_t7_averted_on_the_last_possible_day`, `test_t8_a_new_threat_on_the_day_one_is_averted`, `test_t9_what_a_raid_takes`, `test_t10_a_riot_of_several_days`, `test_t11_food_on_three_days_then_put_down`, `test_t13_who_is_injured`, `test_t15_a_freeze_and_the_day_after`, `test_t16_put_down_after_one_day`, `test_t18_no_second_threat`, `test_t19_over_long_games`, `test_t20_famine_stops_the_threat_step`, `test_t21_a_bandit_raid_on_tribute_day` | `threats.md` |
| `tests/test_main_screen.gd` | `test_t40_game_over_by_famine`, `test_t49_a_threat_forms`, `test_t50_moving_busy_subordinates_and_a_threat_averted`, `test_t51_a_small_gang_raid_strikes`, `test_t51_a_large_bandit_raid_strikes`, `test_t52_a_riot`, `test_t54_famine_with_a_threat_open` | `main-screen.md` |

## Open questions

Each has a default, so none of them blocks the builder. The owner has settled two that stood here
or would have: a threat strikes after the meal and before tribute (Stage C), and a work freeze does
not stop the granting tasks (Stage D).

New in Stage D:

1. **Where in the day does a new task arrive?** The roadmap says only what brings it. Default:
   `informants` straight after the forming line, `nobles` straight after the paid line, and
   `garrison` straight after a strike line, or after all task work when the threat was ended by
   work. `favours.md` has the same default.
2. **Which day does a call belong to?** Default: the day shown. It happens after everything on that
   day and before anything on the next.
3. **What becomes of `alert_passed`?** The names shared by the Stage D specs include it, to stop a
   second low Materials alert after a delay. The owner has since decided that the alert **is** given
   again. Default: the field stays in the list in G1, no step of the day touches it but the payment,
   and `imperial-tribute.md` says whether it is still needed. If it is dropped, take it out of G1, T1
   and T34. No other value here changes.
4. **Can a favour earned today be used before today's strike or tribute?** Default: no. Calls are
   made only between ticks.
5. **Can a favour be called in after the game is over?** Default: no, not even one that would have
   paid for the missed day.
6. **Who is "the third Logistics subordinate"?** Default: the lowest of the three by average roll
   of the Logistics pool, with list order for ties, fixed for the whole game. This is rank 3 of the
   simple policy.
7. **What does "fewer than 3 days left" include?** Default: 0 days too, whether informants ran out
   or were never active.
8. **What does "at least 6 days of food" mean?** Default: Biologics of at least 6 times what the
   population eats in a day, at the moment of assigning, without counting income. It is the same
   number that sends rank 3 to Harvest in the simple policy.
9. **When in the nobles policy is the hold called in?** Default: first, before anyone is assigned.
   A bank that was full is then open again at once. With the call after the assignments, seeds 1 to
   200 still give a median of 168, so the check does not depend on it, but some games differ.

From before Stage D:

10. **How are averted threats counted?** The roadmap asks for "at least 70% of threats", and in
    Stage D for 85%. Default: averted before the strike, over all threats formed, including those
    still open when a game ends. A riot put down after it broke out does not count as averted. In
    the 200 games of "threats answered" 37 threats were still open before their strike, and in
    those of "informants" 28. Leaving them out would give 79.1% instead of 76.9%, and 92.4%
    instead of 90.4%.
11. **Is it acceptable that a game which answers every threat can still end before Day 40?**
    About 1 in 30 does. Default: yes. The roadmap sets only medians and shares.
12. **How are the seeds for the balance check chosen?** The roadmap asks for fixed seeds.
    Default: the first block of 200 consecutive seeds that meets every line for all five runs, which
    is 1 to 200.
13. **What does "the best Security dice" mean?** Default: the highest average roll of the
    Security pool, without the need bonus, and list order for ties.
14. **Does the policy also answer a riot that has broken out?** Default: yes. The roadmap says
    "whenever one exists", and the response task is still there.
15. **Does famine end the day at once?** `hub/decisions.md` says that three hungry days end
    the game, not what happens to the rest of that day. Default: yes, as with a missed
    tribute. There is no threat step, no tribute and no event check.
16. **Does the failing day end at once?** Default: yes. The tick stops after the
    missed line, with no event check.
17. **Is the comparison with the prototype retired?** The owner made the Godot game the
    authority on its own behaviour, but did not name this check. Default: yes. The recorded
    scenarios replace it, and nothing is compared with `reference/` any more.
18. **Should `GameState` add the starting tasks itself?** Default: yes, as in G2 and in
    `tasks.md`, so that no interface code is needed to start a game.
19. **Should daily income be logged?** Default: no. See `resources.md`.
20. **What does the countdown show after the game has ended?** Default: it stays where the
    last tick left it, which is 0 after a miss. The same goes for a threat's days and for
    informants.
21. **When is the low Materials alert judged?** Default: when the tick is complete,
    so that day's payouts, income, raid and event count.
22. **Where does the balance check go?** Default: `tests/test_balance.gd`, apart from the
    rule tests, so that the owner can see at once which tests tuning a number may break.
