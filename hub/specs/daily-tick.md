# The daily tick

`GameState` holds the whole simulation. One call to `advance_tick` moves it
forward by one day.

**Authority.** The Godot game is the authority on its own behaviour
(`hub/decisions.md`, "Stage B"). The rules marked "Stage B" come from the entry
named beside them there. "A failed tribute ends the game" and "The whole log can be
read" are entries under "Changes from the prototype" in the same file. The other
rules came from `reference/grimdark_system_admin.py`, which is now only a record;
the function names in brackets say where each of those was read.

This spec owns what `GameState` holds, the order of steps within a day, both ways a
game can end, the log as a list, the recorded scenarios and the 200-game check.
Related specs:

- `subordinates.md`: the starting subordinates and rolls.
- `tasks.md`: the starting tasks, assignment, the work done on each task, payouts.
- `resources.md`: the stockpiles, daily income, the population, the meal, famine,
  and the table of `Balance` constants.
- `imperial-tribute.md`: the tribute counter, payment and failure.
- `random-events.md`: the event check, the events and their effects.
- `main-screen.md`: play, pause, speed, and how the state is shown.

## What the player sees

- A new game starts on day 1, with an empty log.
- Each tick is one day. The day number goes up by one, and the tribute
  countdown, task progress, resources and log all change together. The player
  never sees a half-finished day. (`GDSAGui._advance_tick`)
- Each log line starts with the day it happened on, for example
  `Day 8: Imperial tribute of 30 Materials paid.`
- Within a day, log lines always come in the same order: tasks, then hunger, then
  tribute, then a random event. (Stage B, "The population eats")
- What a task pays today can feed the city today and can be used for today's
  tribute. (Stage B, "Tasks pay out and repeat" and "The population eats")
- There are two ways to lose, and no way to win. After either, nothing changes until
  a new game is started. (G8; Stage B, "No win condition yet")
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

- `population` is new, and the task list is new. (Stage B, "The population eats" and
  "The starting task list")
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
  population make none.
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

### G4. The order within a tick

`advance_tick() -> void` does these steps, in this order, and finishes the day
before it returns. (`GameState.advance_tick`; steps 0 and 6 and the early end in
step 7 come from `hub/decisions.md`)

| Step | What happens | When | Owner |
|---|---|---|---|
| 0 | If the game is already over, return at once: steps 1 to 8 are not done | only if `is_game_over()` is `true` | this spec, G8 |
| 1 | `day` goes up by 1 | always | this spec |
| 2 | Days until due goes down by 1 | always | `imperial-tribute.md` |
| 3 | Each task in `tasks` is worked, in list order. A finished paying task pays at once and goes back to 0 | tasks that have someone assigned and are not complete | `tasks.md` |
| 4 | All complete tasks are removed from `tasks`; the rest keep their order. A paying task is at 0 by now, so it stays | always, once, after every task has been worked | `tasks.md` |
| 5 | Income: Materials, Biologics, Minerals | always | `resources.md` |
| 6 | The meal. **If the city starved, the tick ends here** and steps 7 and 8 are not done | always | `resources.md` |
| 7 | Tribute is paid or failed. **If it failed, the tick ends here** and step 8 is not done | only if days until due is 0 or less | `imperial-tribute.md` |
| 8 | The random event check, and the event if it passes | the check always; the event only if it passes | `random-events.md` |

"Always" means in every tick that gets as far as that step. Steps 1 to 6 are the
same whether or not the game then ends.

In step 6, `GameState` appends the lines returned by `population.eat(resources, day)`
to `events_log`, in order. `day` is the new day number.

Where this comes from, in `hub/decisions.md`:

- the payout in step 3, and paying tasks staying in step 4: Stage B, "Tasks pay out
  and repeat";
- several workers on one task in step 3: the acceptance policy under "Stage B" in
  `hub/roadmap.md`, as `tasks.md` explains;
- the meal, after income and before tribute: Stage B, "The population eats";
- the early end in step 6: Stage B, "Famine";
- the early end in step 7: "A failed tribute ends the game".

### G5. What follows from the order

(`GameState.advance_tick`, unless a decision is named)

- **Log lines carry the new day number.** The first tick of a game logs `Day 2`.
  Nothing is ever logged for day 1.
- **The first tribute is handled on the 7th tick, on day 8.** Each payment sets the
  next one 10 days later, so the ones after it fall on days 18, 28, 38 and so on.
  (Stage B, "Tribute climbs")
- **That day's payouts and income count for the meal and for tribute.** With 29
  Materials before the tick on which 30 are due, the day's income of 1 to 3 always
  makes it enough. (Stage B, "The population eats" and "Tasks pay out and repeat")
- **A payout can save the game on the day itself**: a harvest finished on what would
  have been the third hungry day feeds the city, and a quota finished on the day
  tribute is due counts towards it.
- **The meal and tribute do not compete.** One takes Biologics and the other takes
  Materials. The order between them matters only for the log, and because famine
  stops tribute.
- **An event cannot affect the same day's meal or tribute.** What an event takes is
  taken afterwards. It can matter only on a later day.
- **After a payment the counter restarts the same day.** Days until due is set to
  10 in step 7, after that day's decrease, so it is above 0 when that tick
  returns. The amount is already the next one, 10 larger. (Stage B, "Tribute climbs")
- **After a miss the counter is not reset.** In normal play it is 0 when the
  failing tick returns, and it stays 0. ("A failed tribute ends the game")
- **The day the game ends has no random event**, and the missed line or the famine
  line is the last line the log ever gets. ("A failed tribute ends the game";
  Stage B, "Famine")
- **A day of famine has no tribute**, paid or missed, even if one was due.
  (Stage B, "Famine")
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
- Steps 0, 1, 2, 4 and 5 log nothing, and neither does a full meal. A tick can add
  no lines at all.

### G7. No scene needed

`advance_tick` works with no scene loaded and no node in the tree. No class in
`scripts/sim/` uses the scene tree, a node, a timer or a signal from the
interface. The interface calls `advance_tick`; the simulation never calls the
interface. (`hub/decisions.md`, "Simulation and interface are separate")

### G8. Game over

Two things end the game: a missed tribute (`hub/decisions.md`, "A failed tribute
ends the game") and a famine (`hub/decisions.md`, Stage B, "Famine"). Nothing else
does.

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
| `resources`: Materials, Minerals | as before the tick, plus payouts and income | the same |
| `resources`: Biologics | as before the tick, plus payouts and income, less the meal | 0 |
| `tasks`, `completed_tasks`, `subordinates` | as after an ordinary day's work (steps 3 and 4) | the same |
| `events_log` | that day's task lines, the hungry line if there was one, then the missed line, last | that day's task lines, the hungry line, then the famine line, last |
| `rng` | after that day's task and income draws; no event draws | the same |

**After it.** Every later call to `advance_tick` returns at step 0. It changes
nothing at all: not the day, the countdown, tasks, subordinates, resources, the
population or the log. It makes no draws.

**What still works.** The state can be read as before.
`assign_subordinate_to_task` is unchanged: it can still return `true` and record
the assignment, but no work follows. The screen is what blocks Assign after game
over (`main-screen.md`).

**A new game.** A new `GameState` is a fresh game that is not over, also when it
is given the same generator. The old one stays over.

**The low Materials alert.** After each tick has returned, the screen asks
`tribute.is_low_materials_alert(resources)` once. `advance_tick` neither asks nor
stores anything about it. The rule is in `imperial-tribute.md`, R10.

## Random draws, in order

Every draw in one tick. All of them use `rng`. (`GameState.advance_tick`) "Always"
means in every tick that reaches that step (G4).

| # | Step | Draw | When | Owner |
|---|---|---|---|---|
| 1 | 3 | One `randi_range(1, sides)` per die, in pool order, for each worker in the order they were assigned, for each worked task in list order | only for a skill-based task, and only for workers who take a turn: once a roll finishes the task, the workers after that one make no draws | `tasks.md`, `dice-pools.md` |
| 2 | 5 | `randi_range(1, 3)`, Materials | always | `resources.md` |
| 3 | 5 | `randi_range(1, 2)`, Biologics | always | `resources.md` |
| 4 | 5 | `randi_range(0, 2)`, Minerals | always | `resources.md` |
| 5 | 8 | `randf()`; an event happens if it is `< 0.1` | always | `random-events.md` |
| 6 | 8 | `randi_range(0, 4)`, which event | only if draw 5 passed | `random-events.md` |
| 7 | 8 | The size of the effect: `randi_range(3, 8)` for event 0, `randi_range(5, 10)` for event 1, `randi_range(3, 7)` for event 2 | only if draw 6 gave 0, 1 or 2; made even if the loss is then refused | `random-events.md` |

- Steps 0, 1, 2, 4, 6 and 7 make no draws. The meal and the payouts use no
  generator.
- **A tick on which the game ends**, by famine or by a missed tribute, makes draws 1
  to 4 only. (`hub/decisions.md`, Stage B, "Famine", and "A failed tribute ends the
  game")
- **A tick after game over** makes no draws. (The same entries)
- A skipped draw is not made at all. It is not drawn and thrown away.
- A tick with no dice to roll and no event makes exactly 4 draws, or 3 if the game
  ends on it.
- The numbers in the table are repeated here only to show the full sequence.
  The owner's spec is the authority for them.

## Edge cases

- **No tasks, or nobody assigned.** Steps 5 to 8 still happen, within the limits of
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
- **Food riots.** They come after the meal, so they can make the next day a hungry
  one, never the same day.
- **Assigning between ticks.** It takes effect in the next tick. It makes no draws
  and logs nothing.
- **No last day, unless a tribute is missed or the city starves.** There is no limit
  on `day`. (`hub/decisions.md`, Stage B, "No win condition yet")

## How to test

Tests go in `tests/test_daily_tick.gd`, except T24 and T25, which go in
`tests/test_balance.gd`, a new file. They need no scene.

"Standard setup" is G3 with one subordinate: id `agent`, name
"Test Administrator", each pool one D6, no need. "The second subordinate" has id
`second`, name "Second Administrator", and each pool one D10. Resources, days until
due and `hungry_days` are those of a new game unless the test sets them.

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
| the malfunction line for day 2 | `Day 2: Equipment malfunction - materials needed for repairs.` |

### Whole days

**T1 (G1, G2, G8). New game.** Construct a `GameState` with seed 8. Expect every value
in G1: day 1, resources 50, 30 and 20, a population of 4000 with `hungry_days` 0 and
`starved` `false`, three subordinates, the tasks `quota`, `harvest` and `audit` with
progress 0 and nobody assigned, an empty `completed_tasks`, an empty `events_log`,
tribute due in 7 days and 30 Materials, `tribute.failed` `false`, `game_over_cause()`
`NONE` and `is_game_over()` `false`. The next `rng.randi_range(1, 1000)` returns 10.

**T2 (G3). A test state.** Use the standard setup. `subordinates` holds only
`agent` and `tasks` is empty. Construct another `GameState`: it has the starting
three and the three tasks, so the first state's changes did not leak.

**T3 (G4, G5). Step order.** Standard setup with the second subordinate. Set Materials
to 22, Biologics to 0, `hungry_days` to 2 and days until due to 1. Add two paying
tasks, both Logistics and required 1: `forge`, "Forge", pays 5 Materials, and `farm`,
"Farm", pays 3 Biologics. Assign `agent` to `forge` and `second` to `farm`. Set seed
112 and tick once. Expect the log to be exactly:

```
Day 2: Test Administrator made 4 progress on Forge
Day 2: Task 'Forge' completed! +5 Materials.
Day 2: Second Administrator made 1 progress on Farm
Day 2: Task 'Farm' completed! +3 Biologics.
Day 2: Imperial tribute of 30 Materials paid.
Day 2: Equipment malfunction - materials needed for repairs.
```

Also expect day 2, `forge` and `farm` still in `tasks` at progress 0, both
subordinates free, `completed_tasks` empty, days until due 10, the amount 40,
`hungry_days` 0, the cause `NONE`, and resources 0, 0 and 21. The draws are 4; 1, then
3, 1, 1, then 0.0491, 2, 4. The next `rng.randi_range(1, 1000)` returns 172. The
malfunction asks for 4 Materials when there are 0, so nothing is taken.

The payouts, the income, the meal and the tribute fit exactly: 0 + 3 + 1 = 4 Biologics
and 22 + 5 + 3 = 30 Materials. What a wrong order gives here:

| Mistake | Result |
|---|---|
| Day goes up last | Lines say `Day 1` |
| Counter goes down after the tribute check | No tribute line |
| Meal before income | 3 Biologics: famine |
| Meal before task work | At most 1 Biologics: famine |
| Tribute before income | 27 Materials: missed |
| Tribute before task work | At most 25 Materials: missed |
| Event before tribute | 30 - 4 = 26 Materials: missed, after the malfunction line |

T21 and T22 catch a meal that comes after tribute.

**T4 (G5). Income counts, for any roll.** For each seed from 1 to 100: standard
setup with no tasks, Materials 29, days until due 1. Set the seed and tick once.
The log's first line is the paid line for day 2 and 30 every time.

**T5 (G5). Not due yet.** Standard setup with no tasks, days until due 2, seed 1. Tick
once: days until due is 1 and no line contains `tribute`. Tick again: it is 10,
the amount is 40, and one line contains `Imperial tribute`.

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
`randf()`; and the event draws if it is below 0.1. The progress of `a` is the first
draw and `b` stays at 0. The progress of `c` is the sum of its rolls, or 0 if that is 8
or more. The two generators' `state` values are equal. `third` makes no draw with 32
of the 100 seeds.

**T8 (same seed, same result).** Do the following twice, each time from scratch
with a new generator with seed 8: construct a `GameState` and tick 40 times. Before
each tick, go through `vex`, `korrath` and `illyana` in that order and assign each one
who is free: `vex` to `quota`, `korrath` and `illyana` to `harvest`. Both runs have the
same day, `events_log`, resources, days until due, amount, `hungry_days`, progress of
every task, ids in `completed_tasks`, and `rng.state`.

Neither run ends early. In both, the day is 41, the cause is `NONE`, no line contains
`went hungry`, resources are 194, 48 and 64, days until due is 7 and the amount is 70.
The tribute lines and the Materials after those ticks are:

| Tick | Day | Paid | Materials after the tick |
|---|---|---|---|
| 7 | 8 | 30 | 82 |
| 17 | 18 | 40 | 121 |
| 27 | 28 | 50 | 154 |
| 37 | 38 | 60 | 165 |

The assignments have to be repeated because everyone is freed at each payout. Left
alone, the city would starve long before tick 40.

**T9 (G6). The log is never trimmed.** Standard setup with task `watch`,
"Long Watch", Logistics, duration 1000, assigned to `agent`, and seed 1. Set Materials
to 1000 and Biologics to 1000 before each tick, so that no tribute can be missed and no
day can be hungry with any seed. The largest tribute in the test is 220. Tick 200 times.
After each tick, the lines that were there before the tick are unchanged and
still at the start of the log. At the end there are at least 200 lines (245 with this
seed), the first is `Day 2: Test Administrator made 1 progress on Long Watch`, and
every line starts with `Day `. The day is 201, the amount is 230 and `is_game_over()` is
`false`.

**T10 (G7). No scene.** In a test, check that
`(Engine.get_main_loop() as SceneTree).current_scene` is `null`, then construct a
`GameState` and tick it once. The day is 2. The runner in `tests/run_tests.gd`
loads no scene. The verifier also checks by reading that every class in
`scripts/sim/` that is not only constants extends `RefCounted`, and that none uses a
node or scene tree.

**T11, T12 and T13** are the recorded scenarios below: A, B and C.

**T18 (G5). A payout saves the meal, and one saves the tribute.** The setup of T3, with
seed 112 and the payouts below. In every row the income is 3, 1 and 1.

| | Forge 5, Farm 3 | Forge 5, Farm 2 | Forge 4, Farm 3 |
|---|---|---|---|
| Biologics at the meal | 4: full | 3: the third hungry day | 4: full |
| Materials at the tribute check | 30: paid | not checked | 29: missed |
| `game_over_cause()` | `NONE` | `FAMINE` | `TRIBUTE` |
| Resources after | 0, 0, 21 | 30, 0, 21 | 29, 0, 21 |
| `hungry_days` | 0 | 3 | 0 |
| Days until due; amount | 10; 40 | 0; 30 | 0; 30 |
| Lines after the four task lines | the paid line for day 2 and 30, the malfunction line | the hungry line for day 2, had 3; the famine line | the missed line |
| Next `rng.randi_range(1, 1000)` | 172 | 275 | 275 |

### A missed tribute

**T14 (G4, G8). The failing tick.** Standard setup. Add task `push`, "Last Push",
Logistics, required 1, which does not pay, and assign `agent`. Set days until due to 1
and the Materials below. Set seed 198 and tick once. The day's income is 3, 2 and 1.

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
| Draws | 4; 3, 2, 1 | 4; 3, 2, 1; 0.0700, 2, 4 |
| Next `rng.randi_range(1, 1000)` | 1 | 836 |

Both logs start with:

```
Day 2: Test Administrator made 4 progress on Last Push
Day 2: Task 'Last Push' completed!
```

With 26 the third and last line is the missed line for day 2. With 27 two more lines
follow: the paid line for day 2 and 30, and the malfunction line. The malfunction asks
for 4 Materials when there are 0, so nothing is taken.

With 26, `rng.state` equals that of a second generator with seed 198 after
`randi_range(1, 6)`, `randi_range(1, 3)`, `randi_range(1, 2)` and
`randi_range(0, 2)`. The event check that is not made would have passed, as the other
column shows.

**T15 (G8). Nothing changes after a miss.** Take the state of T14 with 26
Materials after its tick. Add task `later`, "Later", Logistics, required 10, and
assign `agent` to it: this returns `true`. Note every field in the G8 table, with
each subordinate's `current_task`, each task's progress and `assigned_subordinates`,
the cause, and `rng.state`. Tick ten more times. After each tick all of them are
as noted: day 2, days until due 0, resources 29, 28 and 21, `later` at progress 0
and still assigned to `agent`, three log lines. The missed line for day 2 is still
the last.

**T16 (G8). A miss for any roll.** For each seed from 1 to 100: standard setup with
no tasks, Materials 26, days until due 1. Set the seed and tick once. The log is
exactly the missed line for day 2. Materials are 26 plus the first of
`randi_range(1, 3)`, `randi_range(1, 2)` and `randi_range(0, 2)` made on a second
generator with the same seed, and the two `state` values are then equal.

**T17 (G8). A new game after game over.** Do this twice, once for each cause. Make a
generator with seed 8 and a `GameState` with it. Set the values below and tick once.

| Cause | Set | Resources after | Log |
|---|---|---|---|
| `TRIBUTE` | Materials 0, days until due 1 | 2, 28, 20 | the missed line for day 2 |
| `FAMINE` | Biologics 0, `hungry_days` 2 | 52, 0, 20 | the hungry line for day 2, had 2; the famine line for day 2 |

Construct a second `GameState` with the same generator. It has every value of a new game
in G1, `hungry_days` 0 and `starved` `false` included, and its cause is `NONE`. Tick it
once: its day is 2, its days until due 6, its resources 53, 27 and 21, and its
`hungry_days` 0. The first `GameState` is still on day 2 and over, with the same cause.

### Famine

**T19 (G4, G8). The starving day, in full.** The setup of T14, but with Materials 50,
days until due 5, `hungry_days` 2, and the Biologics below. Set seed 198 and tick once.

| | Biologics 1 | Biologics 2 |
|---|---|---|
| At the meal | 3: the third hungry day | 4: a full meal |
| `day` | 2 | 2 |
| Resources after | 53, 0, 21 | 49, 0, 21 |
| `tribute.days_until_due` | 4 | 4 |
| `tribute.amount`, `failed` | 30, `false` | 30, `false` |
| `population.size` | 4000 | 4000 |
| `population.hungry_days` | 3 | 0 |
| `population.starved` | `true` | `false` |
| `game_over_cause()`, `is_game_over()` | `FAMINE`, `true` | `NONE`, `false` |
| `tasks`; `completed_tasks` | empty; `push` | empty; `push` |
| `agent`'s `current_task` | `""` | `""` |
| Draws | 4; 3, 2, 1 | 4; 3, 2, 1; 0.0700, 2, 4 |
| Next `rng.randi_range(1, 1000)` | 1 | 836 |

With 1, the log is exactly:

```
Day 2: Test Administrator made 4 progress on Last Push
Day 2: Task 'Last Push' completed!
Day 2: The city went hungry. It needed 4 Biologics and had 3.
Day 2: FAMINE: The city has starved.
```

With 2, it is the first two of those lines and then the malfunction line.

With 1, `rng.state` equals that of the second generator in T14. If the event check were
still made, the malfunction would leave 49 Materials.

**T20 (G8). Nothing changes after a famine.** Take the state of T19 with 1 Biologics
after its tick. Add `later` and assign `agent` to it, as in T15: this returns `true`.
Note the same values as in T15. Tick ten more times. After each tick all of them are as
noted, `rng.state` included: day 2, days until due 4, resources 53, 0 and 21,
`hungry_days` 3, `starved` `true`, `later` at progress 0 and still assigned to `agent`,
four log lines, the famine line last. Then set Materials and Biologics to 1000 and tick
once more: again nothing changes, so late food does not bring the game back.

**T21 (G5, edge case). Famine on the day a tribute is due.** The setup of T19 with 1
Biologics, but with days until due 1 and the Materials below. Set seed 198 and tick
once.

| | Materials 1000 | Materials 0 |
|---|---|---|
| Resources after | 1003, 0, 21 | 3, 0, 21 |

In both: the cause is `FAMINE`, `tribute.failed` is `false`, days until due is 0, the
amount is 30, `hungry_days` is 3, the log is exactly the four lines of T19 with no
tribute line, and the next `rng.randi_range(1, 1000)` returns 1.

**T22 (G4, edge case). A hungry day on the day a tribute is due.** The setup of T14 with
Biologics 1 and `hungry_days` 1. Set seed 198 and tick once.

| | Materials 26 | Materials 27 |
|---|---|---|
| Third line | the hungry line for day 2, had 3 | the same |
| Lines after it | the missed line for day 2 | the paid line for day 2 and 30, the malfunction line |
| `game_over_cause()` | `TRIBUTE` | `NONE` |
| `population.hungry_days`, `starved` | 2, `false` | 2, `false` |
| `tribute.failed` | `true` | `false` |
| Days until due; amount | 0; 30 | 10; 40 |
| Resources after | 29, 0, 21 | 0, 0, 21 |
| Next `rng.randi_range(1, 1000)` | 1 | 836 |

The first two lines are those of T14.

**T23 (G8). A famine for any roll.** For each seed from 1 to 100: standard setup with no
tasks, Biologics 1 and `hungry_days` 2. Set the seed and tick once. On a second generator
with the same seed make `randi_range(1, 3)`, `randi_range(1, 2)` and `randi_range(0, 2)`,
and call the results m, b and n. The log is exactly the hungry line for day 2, had 1 + b,
and the famine line for day 2. Resources are 50 + m, 0 and 20 + n, and the two `state`
values are equal.

Two parts of the order cannot be seen from outside, so the verifier checks them by
reading the code: step 1 against step 2, and step 4 against steps 5 to 8.

## The recorded scenarios

These are recordings of the Godot game itself. They replace the comparison with the
Python prototype, which is retired: the rules of Stage B have left the prototype
behind, and `reference/` is only a record. (`hub/decisions.md`, "Stage B", first
paragraph)

They catch a change that nobody meant to make. They do not show that a rule is right;
T1 to T23 and the other specs do that.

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
   progress of each task, the three resources, days until due, the amount and
   `hungry_days`. Also compare `game_over_cause()` with what the scenario says. Keep a
   reference to each task from the start, because completed tasks leave `tasks`.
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
- "Event" is `randf()`, then which event, then the size. A dash means that no draw is
  made, not even the `randf()`.

What the three cover:

| Behaviour | Where |
|---|---|
| Both payouts | A: Foundry Quota on ticks 7, 10, 14 and 18, Hydroponics Harvest on ticks 5, 10 and 14 |
| A task assigned again after it pays | all three |
| Two workers on one task | A from tick 6, B from tick 5, C from tick 7 |
| A worker who takes no turn because the task was just finished | A on ticks 7, 14 and 18; B on tick 6; C on ticks 7, 9 and 11 |
| The audit | A, ticks 1 to 5 |
| A task that does not pay, finished | A `audit`, B `sweep`, C `tally` |
| The need bonus of 2 | B and C, in every roll of `one` |
| A paid tribute, and the next, larger one | A: 30 on tick 7 and 40 on tick 17 |
| Hungry days, then a full meal | B: ticks 1 and 2, then tick 3, saved by a payout that day |
| An end by a missed tribute | B, tick 7 |
| An end by famine | C, tick 11 |
| Asteroid mining, food riots, malfunction, merchant convoy, heretic cell | A: ticks 11, 8 and 17, 4, 18, 7 |
| Tribute and an event on the same day | A on ticks 7 and 17, C on tick 7 |

### Scenario A (T11): a full new game, 18 ticks, two tributes paid

**Setup.** `GameState.new(rng)` with seed 1678. Do not set the seed again.

**Assignments**, in this order:

| When | Assign |
|---|---|
| At the start | `vex` to `quota`, `korrath` to `harvest`, `illyana` to `audit` |
| After tick 5 | `korrath` to `harvest`, `illyana` to `quota` |
| After tick 7 | `vex` to `quota`, `illyana` to `quota` |
| After tick 10 | `vex` to `quota`, `korrath` to `harvest`, `illyana` to `quota` |
| After tick 14 | `vex` to `quota`, `korrath` to `harvest`, `illyana` to `quota` |

**Draws at construction** (21; order in `subordinates.md`, S5):

| Subordinate | Draws |
|---|---|
| `vex` | 0, 1, 0, 0.4666, 0.8261, 0.8535, 5 |
| `korrath` | 1, 0, 1, 0.3074, 0.9763, 0.7287, 0 |
| `illyana` | 1, 0, 2, 0.9225, 0.5616, 0.5898, 4 |

The Logistics pools are: `vex` D3, `korrath` D6, `illyana` D6.

**Draws in each tick:**

| Tick | Tasks | Resources | Event |
|---|---|---|---|
| 1 | D3 3; D6 5 | 3, 2, 1 | 0.9520 |
| 2 | D3 2; D6 3 | 1, 2, 2 | 0.6786 |
| 3 | D3 1; D6 2 | 1, 2, 0 | 0.3235 |
| 4 | D3 1; D6 2 | 3, 2, 2 | 0.0196, 2, 6 |
| 5 | D3 1; D6 4 | 3, 1, 0 | 0.4722 |
| 6 | D3 2 / D6 4; D6 3 | 1, 2, 1 | 0.6749 |
| 7 | D3 1; D6 6 | 3, 2, 1 | 0.0867, 4 |
| 8 | D3 3 / D6 5; D6 2 | 1, 2, 0 | 0.0374, 1, 6 |
| 9 | D3 1 / D6 1; D6 3 | 3, 2, 0 | 0.8253 |
| 10 | D3 3 / D6 3; D6 6 | 2, 1, 1 | 0.7737 |
| 11 | D3 1 / D6 3; D6 3 | 2, 2, 0 | 0.0259, 0, 7 |
| 12 | D3 2 / D6 4; D6 3 | 2, 2, 1 | 0.2520 |
| 13 | D3 2 / D6 1; D6 6 | 2, 1, 0 | 0.3189 |
| 14 | D3 3; D6 5 | 1, 1, 0 | 0.7063 |
| 15 | D3 1 / D6 1; D6 1 | 1, 1, 2 | 0.7516 |
| 16 | D3 2 / D6 3; D6 4 | 2, 1, 2 | 0.2435 |
| 17 | D3 2 / D6 5; D6 5 | 2, 2, 0 | 0.0838, 1, 5 |
| 18 | D3 2; D6 4 | 3, 2, 1 | 0.0883, 3 |

**State after each tick:**

| Tick | Day | `quota` | `harvest` | `audit` | Materials | Biologics | Minerals | Days until due | Amount | Hungry days |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 3 | 5 | 1 | 53 | 28 | 21 | 6 | 30 | 0 |
| 2 | 3 | 5 | 8 | 2 | 54 | 26 | 23 | 5 | 30 | 0 |
| 3 | 4 | 6 | 10 | 3 | 55 | 24 | 23 | 4 | 30 | 0 |
| 4 | 5 | 7 | 12 | 4 | 52 | 22 | 25 | 3 | 30 | 0 |
| 5 | 6 | 8 | 0 | 5 | 55 | 31 | 25 | 2 | 30 | 0 |
| 6 | 7 | 14 | 3 | 5 | 56 | 29 | 26 | 1 | 30 | 0 |
| 7 | 8 | 0 | 9 | 5 | 41 | 27 | 27 | 10 | 40 | 0 |
| 8 | 9 | 8 | 11 | 5 | 42 | 19 | 27 | 9 | 40 | 0 |
| 9 | 10 | 10 | 14 | 5 | 45 | 17 | 27 | 8 | 40 | 0 |
| 10 | 11 | 0 | 0 | 5 | 59 | 26 | 28 | 7 | 40 | 0 |
| 11 | 12 | 4 | 3 | 5 | 61 | 24 | 35 | 6 | 40 | 0 |
| 12 | 13 | 10 | 6 | 5 | 63 | 22 | 36 | 5 | 40 | 0 |
| 13 | 14 | 13 | 12 | 5 | 65 | 19 | 36 | 4 | 40 | 0 |
| 14 | 15 | 0 | 0 | 5 | 78 | 28 | 36 | 3 | 40 | 0 |
| 15 | 16 | 2 | 1 | 5 | 79 | 25 | 38 | 2 | 40 | 0 |
| 16 | 17 | 7 | 5 | 5 | 81 | 22 | 40 | 1 | 40 | 0 |
| 17 | 18 | 14 | 10 | 5 | 43 | 15 | 40 | 10 | 50 | 0 |
| 18 | 19 | 0 | 14 | 5 | 58 | 13 | 41 | 9 | 50 | 0 |

`game_over_cause()` is `NONE` after every tick.

**At the end.** `completed_tasks` is `audit`. `tasks` is `quota`, with nobody assigned,
and `harvest`, with `korrath`. The log is:

```
Day 2: Administrator Vex made 3 progress on Foundry Quota
Day 2: Strategos Korrath made 5 progress on Hydroponics Harvest
Day 2: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 3: Administrator Vex made 2 progress on Foundry Quota
Day 3: Strategos Korrath made 3 progress on Hydroponics Harvest
Day 3: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 4: Administrator Vex made 1 progress on Foundry Quota
Day 4: Strategos Korrath made 2 progress on Hydroponics Harvest
Day 4: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 5: Administrator Vex made 1 progress on Foundry Quota
Day 5: Strategos Korrath made 2 progress on Hydroponics Harvest
Day 5: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 5: Equipment malfunction - materials needed for repairs.
Day 6: Administrator Vex made 1 progress on Foundry Quota
Day 6: Strategos Korrath made 4 progress on Hydroponics Harvest
Day 6: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 6: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 6: Task 'Test Action: Administrative Audit' completed!
Day 7: Administrator Vex made 2 progress on Foundry Quota
Day 7: Courtier Illyana made 4 progress on Foundry Quota
Day 7: Strategos Korrath made 3 progress on Hydroponics Harvest
Day 8: Administrator Vex made 1 progress on Foundry Quota
Day 8: Task 'Foundry Quota' completed! +12 Materials.
Day 8: Strategos Korrath made 6 progress on Hydroponics Harvest
Day 8: Imperial tribute of 30 Materials paid.
Day 8: Heretic cell discovered in the manufacturing district.
Day 9: Administrator Vex made 3 progress on Foundry Quota
Day 9: Courtier Illyana made 5 progress on Foundry Quota
Day 9: Strategos Korrath made 2 progress on Hydroponics Harvest
Day 9: Food riots in the lower sectors - biologics consumed.
Day 10: Administrator Vex made 1 progress on Foundry Quota
Day 10: Courtier Illyana made 1 progress on Foundry Quota
Day 10: Strategos Korrath made 3 progress on Hydroponics Harvest
Day 11: Administrator Vex made 3 progress on Foundry Quota
Day 11: Courtier Illyana made 3 progress on Foundry Quota
Day 11: Task 'Foundry Quota' completed! +12 Materials.
Day 11: Strategos Korrath made 6 progress on Hydroponics Harvest
Day 11: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 12: Administrator Vex made 1 progress on Foundry Quota
Day 12: Courtier Illyana made 3 progress on Foundry Quota
Day 12: Strategos Korrath made 3 progress on Hydroponics Harvest
Day 12: Asteroid mining yields extra minerals!
Day 13: Administrator Vex made 2 progress on Foundry Quota
Day 13: Courtier Illyana made 4 progress on Foundry Quota
Day 13: Strategos Korrath made 3 progress on Hydroponics Harvest
Day 14: Administrator Vex made 2 progress on Foundry Quota
Day 14: Courtier Illyana made 1 progress on Foundry Quota
Day 14: Strategos Korrath made 6 progress on Hydroponics Harvest
Day 15: Administrator Vex made 3 progress on Foundry Quota
Day 15: Task 'Foundry Quota' completed! +12 Materials.
Day 15: Strategos Korrath made 5 progress on Hydroponics Harvest
Day 15: Task 'Hydroponics Harvest' completed! +12 Biologics.
Day 16: Administrator Vex made 1 progress on Foundry Quota
Day 16: Courtier Illyana made 1 progress on Foundry Quota
Day 16: Strategos Korrath made 1 progress on Hydroponics Harvest
Day 17: Administrator Vex made 2 progress on Foundry Quota
Day 17: Courtier Illyana made 3 progress on Foundry Quota
Day 17: Strategos Korrath made 4 progress on Hydroponics Harvest
Day 18: Administrator Vex made 2 progress on Foundry Quota
Day 18: Courtier Illyana made 5 progress on Foundry Quota
Day 18: Strategos Korrath made 5 progress on Hydroponics Harvest
Day 18: Imperial tribute of 40 Materials paid.
Day 18: Food riots in the lower sectors - biologics consumed.
Day 19: Administrator Vex made 2 progress on Foundry Quota
Day 19: Task 'Foundry Quota' completed! +12 Materials.
Day 19: Strategos Korrath made 4 progress on Hydroponics Harvest
Day 19: Merchant convoy arrives with trade opportunities.
```

### Scenario B (T12): own state, hungry days, then a missed tribute on tick 7

**Setup.** Follow G3 with these values. Leave days until due at 7.

| Subordinate `id` | Name | Logistics | Security | Intelligence | `need` | `need_fulfilled` |
|---|---|---|---|---|---|---|
| `one` | Agent One | D10, D6 | D6 | D3 | Rare spices | `true` |
| `two` | Agent Two | D6 | D3, D10 | D6 | `""` | `false` |

| Task `id` | Name | Area | Required | Pays |
|---|---|---|---|---|
| `sweep` | Sweep | Security | 25 | nothing |
| `crop` | Crop | Logistics | 30 | 25 Biologics |

Resources are 14 Materials, 0 Biologics and 0 Minerals. Assign as below, then set seed
1897 before the first tick.

**Assignments**, in this order:

| When | Assign |
|---|---|
| At the start | `one` to `crop`, `two` to `sweep` |
| After tick 3 | `one` to `crop` |
| After tick 4 | `two` to `crop` |
| After tick 6 | `one` to `crop`, `two` to `crop` |

**Draws in each tick:**

| Tick | Tasks | Resources | Event |
|---|---|---|---|
| 1 | D3 1, D10 1; D10 4, D6 4 | 1, 1, 2 | 0.7581 |
| 2 | D3 3, D10 3; D10 9, D6 3 | 1, 1, 0 | 0.2051 |
| 3 | D3 2, D10 7; D10 7, D6 4 | 1, 1, 2 | 0.0967, 2, 3 |
| 4 | D3 2, D10 9; D10 7, D6 2 | 1, 1, 2 | 0.0358, 1, 8 |
| 5 | D10 5, D6 2 / D6 5 | 3, 1, 2 | 0.7581 |
| 6 | D10 9, D6 6 | 2, 1, 1 | 0.0030, 3 |
| 7 | D10 3, D6 5 / D6 6 | 1, 2, 1 | - |

**State after each tick:**

| Tick | Day | `sweep` | `crop` | Materials | Biologics | Minerals | Days until due | Amount | Hungry days |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 2 | 10 | 15 | 0 | 2 | 6 | 30 | 1 |
| 2 | 3 | 8 | 24 | 16 | 0 | 2 | 5 | 30 | 2 |
| 3 | 4 | 17 | 0 | 14 | 22 | 4 | 4 | 30 | 0 |
| 4 | 5 | 25 | 11 | 15 | 11 | 6 | 3 | 30 | 0 |
| 5 | 6 | 25 | 25 | 18 | 8 | 8 | 2 | 30 | 0 |
| 6 | 7 | 25 | 0 | 20 | 30 | 9 | 1 | 30 | 0 |
| 7 | 8 | 25 | 16 | 21 | 28 | 10 | 0 | 30 | 0 |

`game_over_cause()` is `NONE` after ticks 1 to 6 and `TRIBUTE` after tick 7.

**After tick 7.** `completed_tasks` is `sweep`. `tasks` is `crop`, with `one` and `two`.
The log is:

```
Day 2: Agent Two made 2 progress on Sweep
Day 2: Agent One made 10 progress on Crop
Day 2: The city went hungry. It needed 4 Biologics and had 1.
Day 3: Agent Two made 6 progress on Sweep
Day 3: Agent One made 14 progress on Crop
Day 3: The city went hungry. It needed 4 Biologics and had 1.
Day 4: Agent Two made 9 progress on Sweep
Day 4: Agent One made 13 progress on Crop
Day 4: Task 'Crop' completed! +25 Biologics.
Day 4: Equipment malfunction - materials needed for repairs.
Day 5: Agent Two made 11 progress on Sweep
Day 5: Task 'Sweep' completed!
Day 5: Agent One made 11 progress on Crop
Day 5: Food riots in the lower sectors - biologics consumed.
Day 6: Agent One made 9 progress on Crop
Day 6: Agent Two made 5 progress on Crop
Day 7: Agent One made 17 progress on Crop
Day 7: Task 'Crop' completed! +25 Biologics.
Day 7: Merchant convoy arrives with trade opportunities.
Day 8: Agent One made 10 progress on Crop
Day 8: Agent Two made 6 progress on Crop
Day 8: WARNING: Failed to pay Imperial tribute! Consequences incoming...
```

**Ten more ticks.** After each, every column is the same as in the row for tick 7. After
all ten, `completed_tasks`, the log and `rng.state` are also as they were after tick 7.

### Scenario C (T13): own state, a tribute paid, then a famine on tick 11

**Setup.** The two subordinates of Scenario B, with these tasks:

| Task `id` | Name | Area | Requirement | Pays |
|---|---|---|---|---|
| `ore` | Ore | Logistics | 20 | 10 Materials |
| `tally` | Tally | Logistics | duration 6 | nothing |

Resources are 10 Materials, 20 Biologics and 0 Minerals. Leave days until due at 7.
Assign as below, then set seed 1 before the first tick.

**Assignments**, in this order:

| When | Assign |
|---|---|
| At the start | `one` to `ore`, `two` to `tally` |
| After tick 2 | `one` to `ore` |
| After tick 5 | `one` to `ore` |
| After tick 6 | `two` to `ore` |
| After tick 7 | `one` to `ore`, `two` to `ore` |
| After tick 9 | `one` to `ore`, `two` to `ore` |

On tick 7 `one` is first in the list and finishes `ore`, so `two` takes no turn.

**Draws in each tick:**

| Tick | Tasks | Resources | Event |
|---|---|---|---|
| 1 | D10 8, D6 1 | 2, 1, 0 | 0.7897 |
| 2 | D10 10, D6 4 | 3, 2, 1 | 0.6731 |
| 3 | D10 4, D6 4 | 1, 1, 2 | 0.2961 |
| 4 | D10 1, D6 6 | 2, 1, 2 | 0.7277 |
| 5 | D10 7, D6 3 | 3, 2, 2 | 0.2663 |
| 6 | D10 8, D6 4 | 3, 2, 2 | 0.8281 |
| 7 | D10 2, D6 3 | 3, 1, 2 | 0.0064, 1, 10 |
| 8 | D10 7, D6 5 / D6 1 | 2, 2, 1 | 0.6481 |
| 9 | D10 5, D6 2 | 3, 2, 1 | 0.9643 |
| 10 | D10 10, D6 1 / D6 2 | 2, 2, 2 | 0.1624 |
| 11 | D10 8, D6 4 | 1, 2, 1 | - |

**State after each tick:**

| Tick | Day | `ore` | `tally` | Materials | Biologics | Minerals | Days until due | Amount | Hungry days |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 11 | 1 | 12 | 17 | 0 | 6 | 30 | 0 |
| 2 | 3 | 0 | 2 | 25 | 15 | 1 | 5 | 30 | 0 |
| 3 | 4 | 10 | 3 | 26 | 12 | 3 | 4 | 30 | 0 |
| 4 | 5 | 19 | 4 | 28 | 9 | 5 | 3 | 30 | 0 |
| 5 | 6 | 0 | 5 | 41 | 7 | 7 | 2 | 30 | 0 |
| 6 | 7 | 14 | 6 | 44 | 5 | 9 | 1 | 30 | 0 |
| 7 | 8 | 0 | 6 | 27 | 2 | 11 | 10 | 40 | 0 |
| 8 | 9 | 15 | 6 | 29 | 0 | 12 | 9 | 40 | 0 |
| 9 | 10 | 0 | 6 | 42 | 0 | 13 | 8 | 40 | 1 |
| 10 | 11 | 15 | 6 | 44 | 0 | 15 | 7 | 40 | 2 |
| 11 | 12 | 0 | 6 | 55 | 0 | 16 | 6 | 40 | 3 |

`game_over_cause()` is `NONE` after ticks 1 to 10 and `FAMINE` after tick 11.

**After tick 11.** `completed_tasks` is `tally`. `tasks` is `ore`, with nobody assigned,
and both subordinates are free. The log is:

```
Day 2: Agent One made 11 progress on Ore
Day 2: Agent Two made 1 progress on Tally
Day 3: Agent One made 16 progress on Ore
Day 3: Task 'Ore' completed! +10 Materials.
Day 3: Agent Two made 1 progress on Tally
Day 4: Agent One made 10 progress on Ore
Day 4: Agent Two made 1 progress on Tally
Day 5: Agent One made 9 progress on Ore
Day 5: Agent Two made 1 progress on Tally
Day 6: Agent One made 12 progress on Ore
Day 6: Task 'Ore' completed! +10 Materials.
Day 6: Agent Two made 1 progress on Tally
Day 7: Agent One made 14 progress on Ore
Day 7: Agent Two made 1 progress on Tally
Day 7: Task 'Tally' completed!
Day 8: Agent One made 7 progress on Ore
Day 8: Task 'Ore' completed! +10 Materials.
Day 8: Imperial tribute of 30 Materials paid.
Day 8: Food riots in the lower sectors - biologics consumed.
Day 9: Agent One made 14 progress on Ore
Day 9: Agent Two made 1 progress on Ore
Day 10: Agent One made 9 progress on Ore
Day 10: Task 'Ore' completed! +10 Materials.
Day 10: The city went hungry. It needed 4 Biologics and had 2.
Day 11: Agent One made 13 progress on Ore
Day 11: Agent Two made 2 progress on Ore
Day 11: The city went hungry. It needed 4 Biologics and had 2.
Day 12: Agent One made 14 progress on Ore
Day 12: Task 'Ore' completed! +10 Materials.
Day 12: The city went hungry. It needed 4 Biologics and had 2.
Day 12: FAMINE: The city has starved.
```

**Ten more ticks.** First assign `one` to `ore`: it returns `true`. After each tick,
every column is the same as in the row for tick 11, so `ore` stays at 0. After all ten,
`completed_tasks`, the log and `rng.state` are also as they were after tick 11.

### Recording the tables again

Do this only if Godot's generator changes, a rule or a `Balance` number is changed on
purpose, or a scenario is added. If a scenario fails for any other reason, the code is
wrong, not the table.

It is done by hand, in Godot 4.8, with a script outside the repository, and is not part
of the checks:

1. Copy `project.godot`, `scenes/` and `scripts/` to a folder outside the repository and
   run `godot --headless --import` there once.
2. Write a script that extends `SceneTree`, and run it with `godot --headless -s`. It
   makes the scenario's state and a second generator with the same seed. For Scenario A
   it first makes the construction draws on the second generator.
3. Before each tick, note which tasks have workers, in what order, and each task's
   progress. From these, make that tick's task rolls on the second generator by following
   the draw table, stopping at the roll that finishes a task. Then make the three income
   draws. Note each result.
4. Tick the game. If it is not over, make `randf()` and any event draws on the second
   generator too.
5. Compare the two `state` values. If they differ, stop: the game did not follow the draw
   table, and nothing may be recorded until that is explained.
6. Print the row of draws and the row of state, `randf()` to four decimals. Make the
   assignments for that tick. At the end, print the log.
7. Read the new rows against the rules before putting them in this spec. A recording
   repeats whatever the code did, mistakes included.

To choose a seed for a new scenario, run steps 2 to 5 over many seeds and keep one that
shows the behaviour wanted.

## The 200-game check

This measures whether the balance numbers give the game the owner asked for. It is the
acceptance line for Stage B in `hub/roadmap.md`; the numbers are from
`hub/decisions.md`, Stage B, "Balance numbers live in one script".

### One game

1. Make a new generator, set its `seed`, and call `GameState.new(rng)`. No generator is
   used for two games, and the seed is not set again.
2. For the simple policy, rank the subordinates once (below).
3. Until the game is over: assign, if this run assigns anyone, then tick.
4. The game's **last day** is `day` when `is_game_over()` becomes `true`. If `day` reaches
   1000 first, stop. The test fails and names the seed.

**Run 1: nobody assigned.** Step 3 only ticks.

**Run 2: the simple policy.**

- **Ranking.** The average roll of a pool is the sum over its dice of (sides + 1) / 2: 2
  for a D3, 3.5 for a D6, 5.5 for a D10. Rank the three subordinates by the average of
  their Logistics pool, highest first. With a tie, the one who comes first in
  `subordinates` ranks higher. Needs are ignored, because nothing in the game fulfils
  one.
- **Before each tick**, go through the three in rank order. Skip anyone whose
  `current_task` is not `""`. Assign the others:

| Rank | Task |
|---|---|
| 1 | `quota` |
| 2 | `harvest` |
| 3 | `harvest` if Biologics at that moment are below 6 x `population.food_needed()`, which is 24; otherwise `quota` |

- Every assignment must return `true`.
- The choice for rank 3 is made only when they are free. They stay on that task until it
  pays.
- Nobody is ever assigned to `audit`.

### T24. The check

Play 200 games of each run, one for each seed from **201 to 400**. The median of 200 last
days is the average of the 100th and the 101st in sorted order.

| | Nobody assigned | The simple policy |
|---|---|---|
| Every game ends with | `FAMINE` | either cause |
| Lowest last day must be | - | 40 or more |
| Median last day must be | from 13 to 18 | above 80 |
| **Measured:** lowest last day | 11 | 48 |
| **Measured:** median | 16 | 108 |
| **Measured:** highest last day | 18 | 178 |
| **Measured:** how they ended | 200 famines | 200 missed tributes |

The test checks the first three rows only. The measured values are for information, so a
small tuning of `Balance` does not break the test. A failure message gives the run, its
lowest, median and highest last day, and the seed of the lowest.

**Time.** Both runs together, 400 games, took about 0.8 seconds in Godot 4.8, headless, on
the PC it was measured on, or 1.3 seconds with starting Godot. That is short enough to
run with every other test.

### T25. The policy is the one described

T24 would still pass with a slightly different policy. These last days are exact, for the
current `Balance` numbers:

| Seed | 201 | 202 | 203 | 204 | 205 | 206 | 207 | 208 | 209 | 210 |
|---|---|---|---|---|---|---|---|---|---|---|
| Nobody assigned | 15 | 15 | 15 | 12 | 15 | 16 | 14 | 15 | 17 | 13 |
| The simple policy | 98 | 88 | 98 | 68 | 108 | 88 | 108 | 108 | 128 | 98 |

### How the seeds were chosen

**The line "no game ends before Day 40" does not hold for every seed.** Seeds 1 to 2000
were measured in Godot. With the policy, 9 of the 2000 games (0.45%) ended before Day 40,
all on Day 38, where the fourth tribute, of 60 Materials, is due. They are seeds 98, 726,
751, 770, 814, 910, 939, 1244 and 1958. Eight missed that tribute and one, seed 770,
starved. This is a real property of the rules, and the check does not test for it.

The 2000 seeds were cut into ten blocks of 200. The first block that meets every line for
both runs is used, whole. No single seed was picked or left out, and no balance number was
changed.

| Seeds | Nobody: lowest, median, highest | Policy: lowest, median, highest | Policy games before Day 40 | Meets every line |
|---|---|---|---|---|
| 1 to 200 | 11, 15, 17 | 38, 108, 178 | 1 | no |
| **201 to 400** | 11, 16, 18 | 48, 108, 178 | 0 | **yes: used** |
| 401 to 600 | 11, 16, 18 | 48, 108, 178 | 0 | yes |
| 601 to 800 | 9, 16, 18 | 38, 108, 178 | 3 | no |
| 801 to 1000 | 11, 15, 18 | 38, 108, 188 | 3 | no |
| 1001 to 1200 | 11, 16, 18 | 48, 108, 178 | 0 | yes |
| 1201 to 1400 | 11, 16, 18 | 38, 108, 178 | 1 | no |
| 1401 to 1600 | 11, 15, 17 | 48, 108, 178 | 0 | yes |
| 1601 to 1800 | 9, 16, 18 | 48, 108, 168 | 0 | yes |
| 1801 to 2000 | 11, 16, 17 | 38, 108, 188 | 1 | no |
| All 2000 | 9, 16, 18 | 38, 108, 188 | 9 | - |

With nobody assigned, all 2000 games ended in famine. With the policy, 1997 ended in a
missed tribute and 3 in famine. No game reached Day 1000. The policy's median, 108, is a
little under the "about 120 days" in `hub/decisions.md`, which came from another model.

If a rule or a `Balance` number changes and the check fails, measure again and tell the
owner. Do not look for another block to make it pass.

## Existing tests that must change

In `tests/test_daily_tick.gd`, in the same order as the code. "Stops" means that the
method hits a script error, which `tests/run_tests.gd` counts as a pass: search the output
for `SCRIPT ERROR` as well as `FAIL`.

| Method | What changes |
|---|---|
| `test_t1_new_game` | Stops on `assigned_subordinate`. The new task list, the population and the cause |
| `test_t2_test_state_does_not_leak` | The new task list |
| `test_t3_step_order` | Replaced by the new T3, with other tasks and another seed |
| `test_t5_not_due_yet` | 10 days instead of 30, and the amount |
| `test_t6_overdue_counter` | 10 days instead of 30, the amount and the cause |
| `test_t7_draw_table` | Still passes. Gains task `c` with two workers |
| `test_t8_same_seed_same_result` | Its tasks are gone, and nobody would grow food. New assignments, repeated before every tick, and new values |
| `test_t9_log_is_never_trimmed` | A famine now ends it early. Biologics set to 1000 before every tick |
| `test_t11_parity_scenario_a`, `test_t12_parity_scenario_b`, `test_t13_parity_scenario_c` | Replaced by the new scenarios. Rename them `test_t11_scenario_a` and so on, since nothing is compared with the prototype |
| `test_t14_failing_tick` | Biologics 28 instead of 32, 10 days instead of 30, the amount after a payment, the cause |
| `test_t15_nothing_changes_after_a_miss` | Stops on `assigned_subordinate`. Biologics 28 instead of 32 |
| `test_t17_new_game_after_game_over` | Stops on `assigned_subordinate`. The new task list, and a second pass for famine |

- `test_t4_income_counts_for_any_roll`, `test_t10_no_scene` and
  `test_t16_a_miss_for_any_roll` still hold as they are.
- T18 to T23 are new. T24 and T25 are new, in `tests/test_balance.gd`.
- All the constants for scenarios A, B and C are replaced.
- Helpers that change: `_check_tick_draws` (several workers on a task), `_check_ticks`
  (the new columns, several assignments after one tick, and the cause), `_check_draw` (its
  message speaks of parity tables), `_scenario_b_state`, `_play_t8`,
  `_push_state_after_tick` (T19 to T22 also set Biologics, days until due and
  `hungry_days`) and `_snapshot` (`assigned_subordinates`, `population` and the cause).
- The comments at the top of the file name T1 to T17 and the prototype. Both are out of
  date.

**Multi-tick tests, checked for an early end.** T24 and T25 play each game to its
end on purpose. Every other test in this spec runs one tick, or two (T5 and T17's last
part).

| Test | Ticks | Ends early under the new rules? |
|---|---|---|
| T8 | 40 | With its old setup, yes. With the setup above, no: every meal is full and four tributes are paid |
| T9 | 200 | With its old setup, yes, by famine. With the setup above, no: 20 tributes are paid |
| T11 (A) | 18 | No |
| T12 (B), T13 (C) | 7 and 11, then 10 more | On purpose, on ticks 7 and 11 |
| T15, T20 | 10 or 11 after the end | Already over |

**Other test files that run whole ticks and break** because of the new day. This comes
from running every existing test against a throwaway copy with only the meal, famine and
the new tribute added:

| File | Methods | New values in |
|---|---|---|
| `tests/test_imperial_tribute.gd` | `test_t8_always_paid`, `test_t10_missing_a_later_tribute`, `test_t13_once_per_tribute` | `imperial-tribute.md` |
| `tests/test_random_events.gd` | `test_t7_inside_a_day` | `random-events.md` |
| `tests/test_resource_stockpile.gd` | `test_t8_one_day` | `resources.md` |
| `tests/test_main_screen.gd` | `test_t28_walkthrough`, `test_t31_alert_once_per_tribute`, `test_t32_game_over` | `main-screen.md` |

`tests/test_tasks.gd`, `tests/test_tasks_tab.gd` and more of `tests/test_main_screen.gd`
also break, but because of the renamed field and the new task list. `tasks.md` lists
those.

## Open questions

Each has a default, so none of them blocks the builder.

1. **Does famine end the day at once?** `hub/decisions.md` says that three hungry days end
   the game, not what happens to the rest of that day. Default: yes, as with a missed
   tribute. No tribute is handled and no event check is made.
2. **How are the seeds for the 200-game check chosen?** The roadmap asks for fixed seeds
   and for no game before Day 40, but about 1 game in 220 ends on Day 38. Default: the first
   block of 200 consecutive seeds that meets every line, which is 201 to 400, with the 9
   early games stated openly.
3. **Is the comparison with the prototype retired?** The owner made the Godot game the
   authority on its own behaviour, but did not name this check. Default: yes. The recorded
   scenarios replace it, and nothing is compared with `reference/` any more.
4. **Should `GameState` add the starting tasks itself?** Default: yes, as in G2 and in
   `tasks.md`, so that no interface code is needed to start a game.
5. **Should an event be able to hurt a meal or a tribute due the same day?** Default: no.
   Both come before the event.
6. **Should daily income be logged?** Default: no. See `resources.md`.
7. **Does the failing day end at once?** Default: yes. The tick stops after the
   missed line, with no event check.
8. **What does the countdown show after the game has ended?** Default: it stays where the
   last tick left it, which is 0 after a miss.
9. **When is the low Materials alert judged?** Default: when the tick is complete,
   so that day's payouts, income and event count.
10. **Where does the 200-game check go?** Default: `tests/test_balance.gd`, apart from the
    rule tests, so that the owner can see at once which tests tuning a number may break.
