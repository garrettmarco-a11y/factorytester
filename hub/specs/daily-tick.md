# The daily tick

`GameState` holds the whole simulation. One call to `advance_tick` moves it
forward by one day.

Source: `reference/grimdark_system_admin.py`, mainly `GameState.__init__` and
`GameState.advance_tick`. Each rule names the function it was read from.

One thing differs from `reference/`: **a failed tribute ends the game** (G4, G5,
G8). In the prototype play went on after a 7-day grace period. "Changes from the
prototype" in `hub/decisions.md` decides this and overrides the prototype.

This spec owns what `GameState` holds, the order of steps within a day, the log
as a list, and the parity check against the prototype. Related specs:

- `subordinates.md`: the starting subordinates and rolls.
- `tasks.md`: the starting tasks, assignment, and the work done on each task.
- `resources.md`: the stockpiles and daily generation.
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
- Within a day, log lines always come in the same order: tasks, then tribute,
  then a random event.
- If a tribute cannot be paid, that day ends with the warning line and the game is
  over. Nothing changes after that until a new game is started. (G8)

## Rules

### G1. What `GameState` holds

`GameState` extends `RefCounted` and lives in `scripts/sim/game_state.gd`.
(`GameState.__init__`)

| Field | Type in Godot | Value in a new game |
|---|---|---|
| `rng` | `RandomNumberGenerator` | the one passed in |
| `day` | `int` | `1` |
| `resources` | `ResourceStockpile` | 50 Materials, 30 Biologics, 20 Minerals; see `resources.md` |
| `subordinates` | `Array[Subordinate]` | the starting three; see `subordinates.md` |
| `tasks` | `Array[SimTask]` | the four starting tasks; see `tasks.md` |
| `completed_tasks` | `Array[SimTask]` | empty |
| `events_log` | `Array[String]` | empty |
| `tribute` | `ImperialTribute` | due in 7 days, 30 Materials, not failed; see `imperial-tribute.md` |

- `rng` is new. The prototype uses Python's global generator.
- `tribute` replaces two prototype fields, `imperial_tribute_due` and
  `imperial_tribute_amount`. Below, "days until due" means the first of these.
- Whether the game is over is not a field here. `is_game_over()` reads it from
  `tribute.failed` (G8).
- All fields can be read and replaced from outside, as in the prototype.

### G2. Starting a new game

`GameState.new(rng)` gives a full new game: every value in G1, including the
starting tasks, with nobody assigned.

- In the prototype, the constructor makes the subordinates and leaves `tasks`
  empty. The interface adds the four tasks straight afterwards, both at launch
  and for a new game. (`GameState.__init__`, `GDSAGui.__init__`,
  `GDSAGui._new_game`)
- In Godot the constructor does both, in that order. `tasks.md` has the same
  rule. The result is the same as a new game in the prototype.
- The only draws are those of the starting subordinates. Adding tasks makes none.
- Construction logs nothing and does not advance the day.
- To start another new game, make a new `GameState`. Nothing carries over except
  the generator's position, if the same generator is passed in.

### G3. Making a state for a test

There is no second constructor. A test does this:

1. Make a generator and call `GameState.new(rng)`.
2. Replace `subordinates`, and replace `tasks` with an empty list.
   `completed_tasks` and `events_log` are already empty.
3. Set any resource amounts and days until due the test needs.
4. Add tasks with `add_task` and assign them.
5. Set `rng.seed`. This comes after construction because construction makes
   draws. Setting `seed` restarts the generator, so the first draw of the first
   tick is the first draw of that seed.

This matches how the prototype's own tests build a state
(`make_state_with_one_agent` in `reference/test_game_state.py`).

### G4. The order within a tick

`advance_tick() -> void` does these steps, in this order, and finishes the day
before it returns. (`GameState.advance_tick`; step 0 and the early end in step 6
are not in the prototype)

| Step | What happens | When | Owner |
|---|---|---|---|
| 0 | If the game is already over, return at once: steps 1 to 7 are not done | only if `is_game_over()` is `true` | this spec, G8 |
| 1 | `day` goes up by 1 | always | this spec |
| 2 | Days until due goes down by 1 | always | `imperial-tribute.md` |
| 3 | Each task in `tasks` is worked, in list order | tasks that are assigned and not complete | `tasks.md` |
| 4 | All complete tasks are removed from `tasks`; the rest keep their order | always, once, after every task has been worked | `tasks.md` |
| 5 | Resources are generated: Materials, Biologics, Minerals | always | `resources.md` |
| 6 | Tribute is paid or failed. **If it failed, the tick ends here** and step 7 is not done | only if days until due is 0 or less | `imperial-tribute.md` |
| 7 | The random event check, and the event if it passes | the check always; the event only if it passes | `random-events.md` |

"Always" means in every tick that gets as far as that step. Steps 1 to 5 are the
same whether or not the tribute then fails.

Steps 0 and 6 differ from `reference/`, where a failed tribute was followed by the
event check and the game went on. See `hub/decisions.md`, "A failed tribute ends
the game".

### G5. What follows from the order

(`GameState.advance_tick`)

- **Log lines carry the new day number.** The first tick of a game logs `Day 2`.
  Nothing is ever logged for day 1.
- **The first tribute is handled on the 7th tick, on day 8.**
- **That day's income counts towards tribute.** With 29 Materials before the tick
  on which 30 are due, the day's 1 to 3 Materials always make it enough.
- **An event cannot affect a tribute handled the same day.** Materials lost to an
  event are lost after the payment. They can matter only for a later tribute.
- **After a payment the counter restarts the same day.** Days until due is set to
  30 in step 6, after that day's decrease, so it is above 0 when that tick
  returns.
- **After a miss the counter is not reset.** In normal play it is 0 when the
  failing tick returns, and it stays 0. This differs from `reference/`, where it
  became 7 (`hub/decisions.md`, "A failed tribute ends the game").
- **A failing day has no random event**, and the missed line is the last line the
  log ever gets. This differs from `reference/` (`hub/decisions.md`, the same
  entry).
- **Finished tasks are gone when the tick returns.** Their subordinates are free,
  so they can be assigned again before the next tick.
- **Task work comes before generation**, so the task rolls use the first draws of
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
- Steps 0, 1, 2, 4 and 5 log nothing. A tick can add no lines at all.

### G7. No scene needed

`advance_tick` works with no scene loaded and no node in the tree. No class in
`scripts/sim/` uses the scene tree, a node, a timer or a signal from the
interface. The interface calls `advance_tick`; the simulation never calls the
interface. This is a rule of the port (`hub/decisions.md`). The prototype's
`GameState` likewise never uses `GDSAGui`.

### G8. Game over

`is_game_over() -> bool` returns `tribute.failed`. There is no second flag, and
nothing else ends the game.

This rule differs from `reference/`, where the game never ended. See
`hub/decisions.md`, "A failed tribute ends the game".

**The failing tick.** Steps 1 to 5 happen as usual, step 6 logs the missed line,
and the tick ends. When it returns:

| Field | Value |
|---|---|
| `day` | one more than before the tick |
| `tribute.days_until_due` | one less than before the tick: 0 in normal play |
| `tribute.amount` | unchanged |
| `tribute.failed` | `true` |
| `resources` | the values before the tick plus that day's income; nothing is taken for tribute |
| `tasks`, `completed_tasks`, `subordinates` | as after an ordinary day's work (steps 3 and 4) |
| `events_log` | that day's task lines, then the missed line, last |
| `rng` | after that day's task and resource draws; no event draws |

**After it.** Every later call to `advance_tick` returns at step 0. It changes
nothing at all: not the day, the countdown, tasks, subordinates, resources or the
log. It makes no draws.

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
| 1 | 3 | One `randi_range(1, sides)` per die, in pool order, for each worked task in list order | only for a skill-based task that is assigned, not complete, and whose subordinate exists | `tasks.md`, `dice-pools.md` |
| 2 | 5 | `randi_range(1, 3)`, Materials | always | `resources.md` |
| 3 | 5 | `randi_range(1, 2)`, Biologics | always | `resources.md` |
| 4 | 5 | `randi_range(0, 2)`, Minerals | always | `resources.md` |
| 5 | 7 | `randf()`; an event happens if it is `< 0.1` | always | `random-events.md` |
| 6 | 7 | `randi_range(0, 4)`, which event | only if draw 5 passed | `random-events.md` |
| 7 | 7 | The size of the effect: `randi_range(3, 8)` for event 0, `randi_range(5, 10)` for event 1, `randi_range(3, 7)` for event 2 | only if draw 6 gave 0, 1 or 2; made even if the loss is then refused | `random-events.md` |

- Steps 0, 1, 2, 4 and 6 make no draws.
- **A tick on which tribute fails** makes draws 1 to 4 only. Draw 5 is not made,
  so neither are draws 6 and 7. This differs from `reference/`
  (`hub/decisions.md`, "A failed tribute ends the game").
- **A tick after game over** makes no draws.
- A skipped draw is not made at all. It is not drawn and thrown away.
- A tick with no dice to roll and no event makes exactly 4 draws, or 3 if tribute
  fails on it.
- The numbers in draws 1 to 7 are repeated here only to show the full sequence.
  The owner's spec is the authority for them.

## Edge cases

- **No tasks, or nobody assigned.** Steps 5 to 7 still happen, within the limits of
  G4.
- **No subordinates.** Same. A task assigned to someone missing is handled by
  `tasks.md`.
- **Tribute counter already 0 or less before a tick.** It goes down once more and
  tribute is handled in that tick. If it fails, the counter stays below 0. Only a
  test can set this up: in normal play a counter of 0 means the game is over, and
  then a tick does nothing.
- **Failed tribute.** The tick ends at once and the game is over (G8). The event
  check is not made. This differs from `reference/` (`hub/decisions.md`).
- **A task finished on the failing day.** It counts: it is completed, listed and
  logged before the missed line, and its subordinate is free.
- **Tribute paid and an event on the same day.** Both happen, and both are logged, in
  that order.
- **Assigning between ticks.** It takes effect in the next tick. It makes no draws
  and logs nothing.
- **No last day, unless a tribute fails.** There is no limit on `day` and no other
  end condition. Ending on a failed tribute differs from `reference/`, which has no
  end condition at all (`hub/decisions.md`).

## How to test

Tests go in `tests/test_daily_tick.gd`. They need no scene.

"Standard setup" is G3 with one subordinate: id `agent`, name
"Test Administrator", each pool one D6, no need. Seeded values were checked with
Godot 4.8 stable. Those that depend on G8 were checked there against a throwaway
copy of the simulation with these rules.

"The missed line for day 2" means
`Day 2: WARNING: Failed to pay Imperial tribute! Consequences incoming...`.

**T1 (G1, G2). New game.** Construct a `GameState` with seed 8. Expect every value
in G1: day 1, resources 50, 30 and 20, three subordinates, the four starting
tasks with progress 0 and nobody assigned, an empty `completed_tasks`, an empty
`events_log`, tribute due in 7 days and 30 Materials, `tribute.failed` `false` and
`is_game_over()` `false`. The next
`rng.randi_range(1, 1000)` returns 10.

**T2 (G3). A test state.** Use the standard setup. `subordinates` holds only
`agent` and `tasks` is empty. Construct another `GameState`: it has the starting
three and the four tasks, so the first state's changes did not leak.

**T3 (G4, G5). Step order.** Standard setup. Set Materials to 29 and days until
due to 1. Add task `push`, "Last Push", Logistics, required 1, and assign
`agent`. Set seed 198 and tick once. Expect the log to be exactly:

```
Day 2: Test Administrator made 4 progress on Last Push
Day 2: Task 'Last Push' completed!
Day 2: Imperial tribute of 30 Materials paid.
Day 2: Equipment malfunction - materials needed for repairs.
```

Also expect day 2, `tasks` empty, `agent` free, days until due 30, and resources
2, 32 and 21. The draws are 4, then 3, 2, 1, then 0.0700, 2, 4. The next
`rng.randi_range(1, 1000)` returns 836.

What a wrong order gives here:

| Mistake | Result |
|---|---|
| Day goes up last | Lines say `Day 1` |
| Counter goes down after the tribute check | No tribute line |
| Tribute before generation | 29 is not enough: the missed line, and the game is over |
| Event before tribute | 29 + 3 - 4 = 28 is not enough: the missed line after the event line, and the game is over |

**T4 (G5). Income counts, for any roll.** For each seed from 1 to 100: standard
setup with no tasks, Materials 29, days until due 1. Set the seed and tick once.
The log's first line is `Day 2: Imperial tribute of 30 Materials paid.` every
time.

**T5 (G5). Not due yet.** Standard setup with no tasks, days until due 2. Tick
once: days until due is 1 and no line contains `tribute`. Tick again: it is 30
and one line contains `Imperial tribute`.

**T6 (edge case). Overdue counter.** Standard setup with no tasks, days until due
0. Tick once. The tribute is paid and days until due is 30. Do it again from a new
state with Materials 0: the only log line is the missed line for day 2, days until
due is -1 and `is_game_over()` is `true`.

**T7 (draw table).** For each seed from 1 to 100: standard setup with Logistics
tasks `a` (assigned to `agent`, required 100) and `b` (unassigned, required 100).
Set the seed, then tick once. On a second generator with the same seed, make by
hand the draws in the table: one `randi_range(1, 6)`, the three resource draws,
`randf()`, and the event draws if it is below 0.1. The progress of `a` equals the
first draw, and the two generators' `state` values are equal.

**T8 (same seed, same result).** Do the following twice, each time from scratch
with a new generator with seed 8: construct a `GameState`, assign `vex` to
`mining`, `korrath` to `patrol` and `illyana` to `nobles`, and tick 40 times.
Both runs have the same day, `events_log`, resources, days until due, progress of
every task, ids in `completed_tasks`, and `rng.state`. Neither run misses a
tribute: the day is 41 and `is_game_over()` is `false` in both. With this seed,
tributes are paid on ticks 7 and 37, which leaves 31 and 47 Materials.

**T9 (G6). The log is never trimmed.** Standard setup with task `watch`,
"Long Watch", Logistics, duration 1000, assigned to `agent`. Set Materials to 1000
before each tick, so that no tribute can be missed with any seed. Tick 200 times.
After each tick, the lines that were there before the tick are unchanged and
still at the start of the log. At the end there are at least 200 lines, the first
is `Day 2: Test Administrator made 1 progress on Long Watch`, and every line
starts with `Day `. The day is 201 and `is_game_over()` is `false`.

**T10 (G7). No scene.** In a test, check that
`(Engine.get_main_loop() as SceneTree).current_scene` is `null`, then construct a
`GameState` and tick it once. The day is 2. The runner in `tests/run_tests.gd`
loads no scene. The verifier also checks by reading that every class in
`scripts/sim/` extends `RefCounted` and uses no node or scene tree.

**T11, T12 and T13** are the parity scenarios below: A, B and C.

**T14 (G4, G8). The failing tick.** The setup of T3, but with the Materials below.
Set seed 198 and tick once. The day's income is 3, 2 and 1.

| | Materials 26 | Materials 27 |
|---|---|---|
| At the tribute check | 29: missed | 30: paid |
| `day` | 2 | 2 |
| Resources after | 29, 32, 21 | 0, 32, 21 |
| `tribute.days_until_due` | 0 | 30 |
| `tribute.amount` | 30 | 30 |
| `tribute.failed`, `is_game_over()` | `true`, `true` | `false`, `false` |
| `tasks`; `completed_tasks` | empty; `push` | empty; `push` |
| `agent`'s `current_task` | `""` | `""` |
| Draws | 4; 3, 2, 1 | 4; 3, 2, 1; 0.0700, 2, 4 |
| Next `rng.randi_range(1, 1000)` | 1 | 836 |

Both logs start with the first two lines of T3. With 26 the third and last line is
the missed line for day 2. With 27 two more lines follow: the paid line and the
equipment malfunction line of T3. The malfunction asks for 4 Materials when there
are 0, so nothing is taken.

With 26, `rng.state` equals that of a second generator with seed 198 after
`randi_range(1, 6)`, `randi_range(1, 3)`, `randi_range(1, 2)` and
`randi_range(0, 2)`. The event check that is not made would have passed: the
prototype, given the same rolls, logs the malfunction after the missed line and
ends with 25 Materials and 7 days until due.

**T15 (G8). Nothing changes after a miss.** Take the state of T14 with 26
Materials after its tick. Add task `later`, "Later", Logistics, required 10, and
assign `agent` to it: this returns `true`. Note every field in the G8 table, with
each subordinate's `current_task` and each task's progress and assigned
subordinate, and `rng.state`. Tick ten more times. After each tick all of them are
as noted: day 2, days until due 0, resources 29, 32 and 21, `later` at progress 0
and still assigned to `agent`, three log lines. The missed line for day 2 is still
the last.

**T16 (G8). A miss for any roll.** For each seed from 1 to 100: standard setup with
no tasks, Materials 26, days until due 1. Set the seed and tick once. The log is
exactly the missed line for day 2. Materials are 26 plus the first of
`randi_range(1, 3)`, `randi_range(1, 2)` and `randi_range(0, 2)` made on a second
generator with the same seed, and the two `state` values are then equal.

**T17 (G8). A new game after game over.** Make a generator with seed 8 and a
`GameState` with it. Set Materials to 0 and days until due to 1, and tick once:
`is_game_over()` is `true`. Construct a second `GameState` with the same generator.
It has day 1, resources 50, 30 and 20, the starting three subordinates, the four
starting tasks with progress 0 and nobody assigned, an empty `completed_tasks`, an
empty log, 7 days until due, amount 30, and `is_game_over()` `false`. Tick it once:
its day is 2 and its days until due 6. The first `GameState` is still on day 2 and
over.

Two parts of the order cannot be seen from outside, so the verifier checks them by
reading the code: step 1 against step 2, and step 4 against steps 5 to 7.

### Existing tests that must change

These record the old behaviour in `tests/test_daily_tick.gd`. They change in the
same order as the code.

| Method | What changes |
|---|---|
| `test_t12_parity_scenario_b` | It misses a tribute on tick 7 and plays on. It becomes Scenario B below, and `B_DRAWS`, `B_STATES` and `B_LOG` are cut to match |
| `test_t9_log_is_never_trimmed` | It never sets Materials. Setup as in T9 above |

- `_check_tick_draws` always makes a `randf()`. For Scenario B it must make none on
  a tick whose "Event" is a dash.
- `test_t1_new_game`, `test_t6_overdue_counter` and `test_t8_same_seed_same_result`
  still hold and gain the checks added above.
- T13 to T17 are new. The other methods stay as they are.
- `tests/test_imperial_tribute.gd` has its own list in `imperial-tribute.md`.

## Parity with the prototype

### Method

The two versions must be given the same rolls. The same seed does not do that,
because Python and Godot use different generators. A test also cannot count on
replacing the methods of `RandomNumberGenerator` with scripted ones. So the rolls
go the other way:

1. Godot's generator, with a fixed seed, decides the rolls.
2. Those same rolls were given to the Python prototype, and its state after each
   tick was recorded. The tables below are that record.
3. The Godot test uses the real generator with the same seed and compares its own
   state with the tables. It runs no Python and reads nothing in `reference/`.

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
   progress of each task, the three resources, and days until due. In Scenarios A
   and C, `is_game_over()` is `false` after every tick. Keep a
   reference to each task from the start, because completed tasks leave `tasks`.
   Report the tick number and the column of the first difference.
4. **Do the assignments** listed for after that tick. Each must return `true`.
5. **At the end**, compare the whole `events_log` with the listed lines, and the
   ids in `completed_tasks` with the listed order. Check that `rng.state` equals
   the `state` of the second generator from step 1, which shows that no draw was
   missed or added.

The range for each draw comes from the draw table above and the pools given. In
the draws tables, "Tasks" lists the task rolls die by die, with a semicolon
between tasks, and a dash means no draw is made. "Resources" is Materials, Biologics,
Minerals. "Event" is `randf()`, then which event, then the size.

### Scenario A (T11): a full new game, 10 ticks, tribute paid

**Setup.** `GameState.new(rng)` with seed 8. Do not set the seed again. Assign
`vex` to `mining`, `korrath` to `patrol`, and `illyana` to `audit`. After tick 5,
assign `illyana` to `nobles`.

**Draws at construction** (24; order in `subordinates.md`, S5):

| Subordinate | Draws |
|---|---|
| `vex` | 2, 1, 2, 0.0909, 2, 0.1606, 0, 0.0870, 1, 1 |
| `korrath` | 0, 0, 1, 0.9422, 0.3880, 0.5431, 3 |
| `illyana` | 0, 1, 1, 0.9753, 0.3813, 0.6312, 2 |

The pools used are: `vex` Logistics D10, D10; `korrath` Security D3; `illyana`
Intelligence D6.

**Draws in each tick:**

| Tick | Tasks | Resources | Event |
|---|---|---|---|
| 1 | 10, 4; 1 | 3, 1, 1 | 0.7002 |
| 2 | 10, 3; 3 | 2, 2, 1 | 0.0435, 2, 3 |
| 3 | 3 | 1, 1, 0 | 0.9236 |
| 4 | 2 | 2, 1, 1 | 0.3404 |
| 5 | 2 | 2, 1, 2 | 0.5219 |
| 6 | 2; 5 | 2, 2, 0 | 0.8340 |
| 7 | 2 | 2, 2, 0 | 0.0671, 0, 8 |
| 8 | 3 | 1, 1, 2 | 0.5602 |
| 9 | 2 | 3, 1, 2 | 0.7104 |
| 10 | 4 | 2, 2, 1 | 0.1401 |

**State after each tick:**

| Tick | Day | `mining` | `patrol` | `nobles` | `audit` | Materials | Biologics | Minerals | Days until due |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 14 | 1 | 0 | 1 | 53 | 31 | 21 | 6 |
| 2 | 3 | 15 | 4 | 0 | 2 | 52 | 33 | 22 | 5 |
| 3 | 4 | 15 | 7 | 0 | 3 | 53 | 34 | 22 | 4 |
| 4 | 5 | 15 | 9 | 0 | 4 | 55 | 35 | 23 | 3 |
| 5 | 6 | 15 | 11 | 0 | 5 | 57 | 36 | 25 | 2 |
| 6 | 7 | 15 | 12 | 5 | 5 | 59 | 38 | 25 | 1 |
| 7 | 8 | 15 | 12 | 7 | 5 | 31 | 40 | 33 | 30 |
| 8 | 9 | 15 | 12 | 10 | 5 | 32 | 41 | 35 | 29 |
| 9 | 10 | 15 | 12 | 12 | 5 | 35 | 42 | 37 | 28 |
| 10 | 11 | 15 | 12 | 16 | 5 | 37 | 44 | 38 | 27 |

**At the end.** `completed_tasks` is `mining`, `audit`, `patrol`. The log is:

```
Day 2: Administrator Vex made 14 progress on Improve Mining Operations
Day 2: Strategos Korrath made 1 progress on Security Patrol Schedule
Day 2: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 3: Administrator Vex made 13 progress on Improve Mining Operations
Day 3: Task 'Improve Mining Operations' completed!
Day 3: Strategos Korrath made 3 progress on Security Patrol Schedule
Day 3: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 3: Equipment malfunction - materials needed for repairs.
Day 4: Strategos Korrath made 3 progress on Security Patrol Schedule
Day 4: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 5: Strategos Korrath made 2 progress on Security Patrol Schedule
Day 5: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 6: Strategos Korrath made 2 progress on Security Patrol Schedule
Day 6: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 6: Task 'Test Action: Administrative Audit' completed!
Day 7: Strategos Korrath made 2 progress on Security Patrol Schedule
Day 7: Task 'Security Patrol Schedule' completed!
Day 7: Courtier Illyana made 5 progress on Noble Relations
Day 8: Courtier Illyana made 2 progress on Noble Relations
Day 8: Imperial tribute of 30 Materials paid.
Day 8: Asteroid mining yields extra minerals!
Day 9: Courtier Illyana made 3 progress on Noble Relations
Day 10: Courtier Illyana made 2 progress on Noble Relations
Day 11: Courtier Illyana made 4 progress on Noble Relations
```

### Scenario B (T12): own state, tribute failed on tick 7

This is the old Scenario B, cut off at the failure. It has the same setup and the
same seed. The old one went on to pay a tribute on tick 14, which can no longer
happen. Scenario C keeps the coverage of its later ticks.

**Setup.** Follow G3 with these values. Leave days until due at 7.

| Subordinate `id` | Name | Logistics | Security | Intelligence | `need` | `need_fulfilled` |
|---|---|---|---|---|---|---|
| `one` | Agent One | D10, D6 | D6 | D3 | Rare spices | `true` |
| `two` | Agent Two | D3 | D3, D10 | D6 | `""` | `false` |

| Task `id` | Name | Area | Requirement |
|---|---|---|---|
| `tally` | Tally | Logistics | duration 20 |
| `sweep` | Sweep | Security | 60 |
| `survey` | Survey | Logistics | 40 |

Resources are 14 Materials, 6 Biologics and 0 Minerals. Assign `two` to `sweep`
and `one` to `survey`, then set seed 159.

**Draws in each tick:**

| Tick | Tasks | Resources | Event |
|---|---|---|---|
| 1 | 2, 2; 7, 5 | 1, 2, 1 | 0.8311 |
| 2 | 1, 9; 1, 6 | 3, 1, 1 | 0.1024 |
| 3 | 1, 7; 1, 6 | 2, 2, 1 | 0.0112, 3 |
| 4 | 1, 8; 10, 3 | 1, 2, 1 | 0.8684 |
| 5 | 3, 1 | 3, 2, 1 | 0.7728 |
| 6 | 3, 10 | 1, 1, 2 | 0.6153 |
| 7 | 3, 1 | 2, 1, 2 | - |

**State after each tick:**

| Tick | Day | `tally` | `sweep` | `survey` | Materials | Biologics | Minerals | Days until due |
|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 0 | 4 | 14 | 15 | 8 | 1 | 6 |
| 2 | 3 | 0 | 14 | 23 | 18 | 9 | 2 | 5 |
| 3 | 4 | 0 | 22 | 32 | 20 | 11 | 3 | 4 |
| 4 | 5 | 0 | 31 | 40 | 21 | 13 | 4 | 3 |
| 5 | 6 | 0 | 35 | 40 | 24 | 15 | 5 | 2 |
| 6 | 7 | 0 | 48 | 40 | 25 | 16 | 7 | 1 |
| 7 | 8 | 0 | 52 | 40 | 27 | 17 | 9 | 0 |

`is_game_over()` is `false` after ticks 1 to 6 and `true` after tick 7.

**After tick 7.** `completed_tasks` is `survey`. `rng.state` equals the `state` of
the second generator after the draws above, whose last one is a resource draw. The
log is:

```
Day 2: Agent Two made 4 progress on Sweep
Day 2: Agent One made 14 progress on Survey
Day 3: Agent Two made 10 progress on Sweep
Day 3: Agent One made 9 progress on Survey
Day 4: Agent Two made 8 progress on Sweep
Day 4: Agent One made 9 progress on Survey
Day 4: Merchant convoy arrives with trade opportunities.
Day 5: Agent Two made 9 progress on Sweep
Day 5: Agent One made 15 progress on Survey
Day 5: Task 'Survey' completed!
Day 6: Agent Two made 4 progress on Sweep
Day 7: Agent Two made 13 progress on Sweep
Day 8: Agent Two made 4 progress on Sweep
Day 8: WARNING: Failed to pay Imperial tribute! Consequences incoming...
```

**Ten more ticks.** Tick once (tick 8). Then assign `one` to `tally`, as the old
scenario did after tick 8: it returns `true`. Then tick nine more times (ticks 9 to
17). After each of the ten ticks, every column is the same as in the row for tick 7,
so `tally` stays at 0. After all ten, `completed_tasks`, the log and `rng.state` are
also as they were after tick 7.

**Against the prototype.** Given the same rolls, the prototype matches:

- in every column and log line of ticks 1 to 6;
- on tick 7, in the day, the progress, the resources and the log lines.

It stops matching on tick 7, because of `hub/decisions.md`, "A failed tribute ends
the game":

| | Prototype | Godot |
|---|---|---|
| Days until due after tick 7 | 7 | 0 |
| The event check on tick 7 | made; it gives 0.9519, so no event | not made |
| Tick 8 and later | play goes on | nothing changes |

### Scenario C (T13): own state, 15 ticks, tribute paid with nothing to spare

This replaces the part of the old Scenario B after its failure. The setup, the seed
and the rolls are the same, except that the hive starts with 3 more Materials. On
tick 7 it then holds exactly 30, so the tribute is paid and play goes on.

**Setup.** As in Scenario B, but with 17 Materials. Set seed 159 last. After tick 8,
assign `one` to `tally`.

**Draws in each tick:**

| Tick | Tasks | Resources | Event |
|---|---|---|---|
| 1 | 2, 2; 7, 5 | 1, 2, 1 | 0.8311 |
| 2 | 1, 9; 1, 6 | 3, 1, 1 | 0.1024 |
| 3 | 1, 7; 1, 6 | 2, 2, 1 | 0.0112, 3 |
| 4 | 1, 8; 10, 3 | 1, 2, 1 | 0.8684 |
| 5 | 3, 1 | 3, 2, 1 | 0.7728 |
| 6 | 3, 10 | 1, 1, 2 | 0.6153 |
| 7 | 3, 1 | 2, 1, 2 | 0.9519 |
| 8 | 1, 6 | 3, 2, 2 | 0.3409 |
| 9 | 2, 3 | 2, 2, 0 | 0.9315 |
| 10 | - | 1, 2, 0 | 0.9063 |
| 11 | - | 2, 1, 1 | 0.2444 |
| 12 | - | 3, 2, 2 | 0.7537 |
| 13 | - | 3, 2, 2 | 0.0892, 1, 6 |
| 14 | - | 2, 1, 0 | 0.0481, 2, 5 |
| 15 | - | 1, 2, 0 | 0.0320, 0, 8 |

**State after each tick:**

| Tick | Day | `tally` | `sweep` | `survey` | Materials | Biologics | Minerals | Days until due |
|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 0 | 4 | 14 | 18 | 8 | 1 | 6 |
| 2 | 3 | 0 | 14 | 23 | 21 | 9 | 2 | 5 |
| 3 | 4 | 0 | 22 | 32 | 23 | 11 | 3 | 4 |
| 4 | 5 | 0 | 31 | 40 | 24 | 13 | 4 | 3 |
| 5 | 6 | 0 | 35 | 40 | 27 | 15 | 5 | 2 |
| 6 | 7 | 0 | 48 | 40 | 28 | 16 | 7 | 1 |
| 7 | 8 | 0 | 52 | 40 | 0 | 17 | 9 | 30 |
| 8 | 9 | 0 | 59 | 40 | 3 | 19 | 11 | 29 |
| 9 | 10 | 1 | 60 | 40 | 5 | 21 | 11 | 28 |
| 10 | 11 | 2 | 60 | 40 | 6 | 23 | 11 | 27 |
| 11 | 12 | 3 | 60 | 40 | 8 | 24 | 12 | 26 |
| 12 | 13 | 4 | 60 | 40 | 11 | 26 | 14 | 25 |
| 13 | 14 | 5 | 60 | 40 | 14 | 22 | 16 | 24 |
| 14 | 15 | 6 | 60 | 40 | 11 | 23 | 16 | 23 |
| 15 | 16 | 7 | 60 | 40 | 12 | 25 | 24 | 22 |

**At the end.** `completed_tasks` is `survey`, `sweep`. The log is:

```
Day 2: Agent Two made 4 progress on Sweep
Day 2: Agent One made 14 progress on Survey
Day 3: Agent Two made 10 progress on Sweep
Day 3: Agent One made 9 progress on Survey
Day 4: Agent Two made 8 progress on Sweep
Day 4: Agent One made 9 progress on Survey
Day 4: Merchant convoy arrives with trade opportunities.
Day 5: Agent Two made 9 progress on Sweep
Day 5: Agent One made 15 progress on Survey
Day 5: Task 'Survey' completed!
Day 6: Agent Two made 4 progress on Sweep
Day 7: Agent Two made 13 progress on Sweep
Day 8: Agent Two made 4 progress on Sweep
Day 8: Imperial tribute of 30 Materials paid.
Day 9: Agent Two made 7 progress on Sweep
Day 10: Agent One made 1 progress on Tally
Day 10: Agent Two made 5 progress on Sweep
Day 10: Task 'Sweep' completed!
Day 11: Agent One made 1 progress on Tally
Day 12: Agent One made 1 progress on Tally
Day 13: Agent One made 1 progress on Tally
Day 14: Agent One made 1 progress on Tally
Day 14: Food riots in the lower sectors - biologics consumed.
Day 15: Agent One made 1 progress on Tally
Day 15: Equipment malfunction - materials needed for repairs.
Day 16: Agent One made 1 progress on Tally
Day 16: Asteroid mining yields extra minerals!
```

**Against the prototype.** Given the same rolls, it matches in every column, every
log line and every draw.

**What it covers.** Everything the old Scenario B did after its miss, except a
tribute paid on the same day as an event, which Scenario A has on its tick 7:

- four kinds of event: a merchant convoy on tick 3, food riots on tick 13, an
  equipment malfunction on tick 14 and asteroid mining on tick 15. As before, no
  scenario has the heretic cell; `random-events.md` tests it;
- the need bonus of 2, in `one`'s rolls on ticks 1 to 4;
- a completion followed by a new assignment: `one` finishes `survey` on tick 4 and
  starts `tally` after tick 8;
- the progress cap: `survey` stops at 40 on tick 4 and `sweep` at 60 on tick 9.

### Recording the tables again

This is needed only if Godot's generator changes or a scenario is added. It is
done by hand, outside the repository, and is not part of the checks.

1. Write a Python script that imports the prototype and replaces the name
   `random` in that module with an object that has three methods. Each takes its
   answer from a list, in order:

   | Method | Godot call it stands for | Returns |
   |---|---|---|
   | `randint(a, b)` | `randi_range(a, b)` | the answer |
   | `choice(items)` | `randi_range(0, len(items) - 1)` | `items[answer]` |
   | `random()` | `randf()` | the answer |

2. Have the object note each Godot call it stands for. When the list of answers
   runs out, stop and print all the calls noted so far.
3. Write a Godot script that takes that list of calls, makes them in order on a
   new generator with the scenario's seed, and prints the answers. Print
   `randf()` values in full, not rounded.
4. Run the scenario in Python from the start with those answers. Repeat steps 2 to
   4 until the scenario finishes. It has to be done in rounds because which draw
   comes next depends on the earlier answers.
5. After each tick, print the values in the state table. Print the log at the end.

Details of the Python side:

- For scenario A, the four starting tasks come from
  `GDSAGui._initialize_game_tasks`. It needs only an object with a `game` field,
  so no window is opened.
- For scenarios B and C, use any answers while constructing the `GameState`, then
  replace its contents and start the real list of answers.
- The prototype uses names where this spec uses ids.
- The prototype does not stop on a failed tribute. For scenario B, its record is
  used only up to tick 7, and the three differences are listed in the scenario.

The tables here were recorded by feeding the prototype draws from a Python copy of
Godot's generator. Every draw was then checked against Godot 4.8 stable. For
Stage Q, scenarios B and C were recorded with the steps above, with the draws taken
from Godot 4.8 stable. Both were also run in Godot against a throwaway copy of the
simulation with the rules in G8, which is where the values after the failure come
from.

## Open questions

Each has a default, so none of them blocks the builder.

1. **Should `GameState` add the starting tasks itself?** In the prototype the
   interface does it. Default: yes, as in G2 and in `tasks.md`, so that no
   interface code is needed to start a game.
2. **Names.** Default: use the field, method and file names in G1, G4 and G8. If
   `imperial-tribute.md` names the `tribute` field differently, that spec wins.
3. **Should an event be able to hurt a tribute due the same day?** In the
   prototype it cannot, because tribute comes first. Default: keep that.
4. **Should daily income be logged?** Default: no, as in the prototype. See
   `resources.md`.
5. **Does the failing day end at once?** Default: yes. The tick stops after the
   missed line, with no event check.
6. **What does the countdown show after a miss?** Default: it stays at 0.
7. **Should the missed line say that the game is over?** Default: no. The
   prototype's text is kept word for word.
8. **When is the low Materials alert judged?** Default: when the tick is complete,
   so that day's income and event count.
