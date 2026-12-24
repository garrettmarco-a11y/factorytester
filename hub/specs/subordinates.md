# Subordinates and needs

Source: `reference/grimdark_system_admin.py`. Each rule names the function or
class it was read from. The exception is injury (S8), which the prototype does not
have. Its authority is `hub/decisions.md`, Stage C, "Injury is temporary", and the
acceptance line "An injured subordinate" under Stage C in `hub/roadmap.md`.

This spec owns the governance areas, the subordinate's fields, how the starting
three are generated, the need bonus, and how an injury is counted. Related specs:

- `dice-pools.md`: how a pool rolls and how it is written as text.
- `tasks.md`: assignment, release, and how a roll becomes progress. Also the refusal
  to assign an injured subordinate, and what happens to the task they leave.
- `threats.md`: when a riot injures someone, who is chosen, the log line, and the
  constant `Balance.INJURY_DAYS`.
- `daily-tick.md`: the order of steps within a day.
- `main-screen.md`: screen layout and exact wording.

## What the player sees

- A new game starts with three subordinates, always in this order: Administrator
  Vex, Strategos Korrath, Courtier Illyana.
- Each has one dice pool for Logistics, one for Security and one for
  Intelligence. Each pool has one or two dice, and they differ between games.
- Each has either one need (for example "Rare spices") or none. A need is shown
  with a mark saying whether it is fulfilled. If there is no need, nothing about
  needs is shown. (`GDSAGui._update_subordinates`)
- The current task is shown for a subordinate who has one.
  (`GDSAGui._update_subordinates`)
- The player cannot change a pool or a need, and cannot fulfil a need.
- A riot can injure a subordinate. They are taken off their task and cannot be
  assigned for 3 days. (`hub/decisions.md`, Stage C, "Injury is temporary")
- The Subordinates tab shows who is injured and for how many more days.
  (`hub/roadmap.md`, Stage C, "An injured subordinate"; wording in `main-screen.md`)
- When the days are over the subordinate can be assigned again, exactly as able as
  before. No log line says so. They do not go back to their old task by themselves.

## Rules

### S1. Governance areas

There are exactly three, in this order. (`GovernanceArea`)

| Value | Constant | Display name |
|---|---|---|
| 0 | `LOGISTICS` | Logistics |
| 1 | `SECURITY` | Security |
| 2 | `INTELLIGENCE` | Intelligence |

In Godot this is `enum GovernanceArea { LOGISTICS, SECURITY, INTELLIGENCE }`,
declared in `Subordinate` (`scripts/sim/subordinate.gd`). Other classes use
`Subordinate.GovernanceArea`. The integer values are a porting choice; the
prototype's enum holds only the display names.

### S2. Fields

(`Subordinate`)

| Field | Type in Godot | Starting value |
|---|---|---|
| `id` | `String` | set at creation; see S3 |
| `name` | `String` | set at creation; the display name |
| `logistics` | `DicePool` | set at creation |
| `security` | `DicePool` | set at creation |
| `intelligence` | `DicePool` | set at creation |
| `need` | `String` | `""`, meaning no need, unless one is given |
| `need_fulfilled` | `bool` | `false` |
| `current_task` | `String` | `""`, meaning no task |
| `injured_days` | `int` | 0, meaning uninjured; see S8 |

`is_injured` is a read-only `bool`, worked out on each read: `true` when
`injured_days` is above 0. Neither it nor `injured_days` is given at creation.

`injured_days` and `is_injured` are new in Stage C. (`hub/decisions.md`, Stage C,
"Injury is temporary") Two other differences from the prototype, neither of which changes behaviour:

- `id` is new. The prototype identifies a subordinate by name. For the same
  reason `current_task` holds a task's id, where the prototype holds its name.
- The prototype uses `None` for "no need" and "no task". A GDScript `String`
  cannot be null, so `""` stands for it.

`tasks.md` says when `current_task` changes.

### S3. The starting three

`GameState` creates three subordinates when it is constructed, in this order.
(`GameState.__init__`, `GameState._generate_starting_subordinates`)

| Position | `id` | `name` |
|---|---|---|
| 0 | `vex` | Administrator Vex |
| 1 | `korrath` | Strategos Korrath |
| 2 | `illyana` | Courtier Illyana |

The names are fixed, not drawn. The prototype's name list has two more entries,
"Overseer Grimm" and "Captain Nerys", in that order. It takes only the first
three, so these two are never used.

### S4. Index order of the lists

A choice from a list is one `rng.randi_range(0, size - 1)` used as an index.
(`DiceType`, `GameState._generate_starting_subordinates`)

Dice, `rng.randi_range(0, 2)`:

| Index | Die |
|---|---|
| 0 | D3 |
| 1 | D6 |
| 2 | D10 |

Needs, `rng.randi_range(0, 5)`:

| Index | Need |
|---|---|
| 0 | Luxurious quarters |
| 1 | Rare spices |
| 2 | Combat stimulants |
| 3 | Information network access |
| 4 | Personal guard detail |
| 5 | no need (`""`) |

All entries in a list are equally likely, so a subordinate has no need one time
in six.

### S5. Draw order

(`GameState._generate_starting_subordinates`)

All of Vex's draws come first, then all of Korrath's, then all of Illyana's.
For each subordinate:

| Step | Draw | When | Result |
|---|---|---|---|
| 1 | `randi_range(0, 2)` | always | first Logistics die |
| 2 | `randi_range(0, 2)` | always | first Security die |
| 3 | `randi_range(0, 2)` | always | first Intelligence die |
| 4 | `randf()` | always | Logistics gets a second die if `< 0.3` |
| 5 | `randi_range(0, 2)` | only if step 4 passed | second Logistics die |
| 6 | `randf()` | always | Security gets a second die if `< 0.3` |
| 7 | `randi_range(0, 2)` | only if step 6 passed | second Security die |
| 8 | `randf()` | always | Intelligence gets a second die if `< 0.3` |
| 9 | `randi_range(0, 2)` | only if step 8 passed | second Intelligence die |
| 10 | `randi_range(0, 5)` | always | need |

- A second die is added after the first in the pool's list. It may be the same
  type as the first.
- A skipped step makes no draw at all.
- One subordinate takes 7 to 10 draws, so the three take 21 to 30.
- These are the first draws `GameState` makes. Nothing else in its construction
  uses the generator. (`GameState.__init__`)
- `need_fulfilled`, `current_task` and `injured_days` are left at their starting
  values. Injury adds no draw here, so each seed gives the same three as before.

### S6. Choosing the pool for an area

`get_stat(area)` returns the subordinate's own pool for that area, not a copy:
Logistics gives `logistics`, Security gives `security`, and anything else gives
`intelligence`. (`Subordinate.get_stat`)

### S7. Rolling for an area

`roll_for_area(area)` returns the pool's roll, plus 2 if `need_fulfilled` is
true. (`Subordinate.roll_for_area`)

- The 2 is added once per roll, whatever the number of dice.
- Only `need_fulfilled` is checked, not whether `need` is set.
- The bonus uses no draw. The only draws are the pool's own.
- Rolling changes nothing on the subordinate. The bonus is not used up.

### S8. Injury and recovery

(`hub/decisions.md`, Stage C, "Injury is temporary"; not in `reference/`)

`Subordinate` has two new methods:

| Method | What it does |
|---|---|
| `injure() -> void` | Sets `injured_days` to `Balance.INJURY_DAYS`, which is 3 |
| `recover_one_day() -> void` | Takes 1 off `injured_days` if it is above 0. Does nothing at 0 |

- Neither makes a draw, writes to a log, or changes any other field.
- **Being taken off the task is not part of `injure()`.** `GameState` does it in the
  same threat step, because the task holds the subordinate's id too (`threats.md`,
  H7). So between ticks an injured subordinate is never on a task.
- **An injured subordinate is not injured again.** `threats.md` chooses only among
  those whose `injured_days` is 0.
- **There is no lasting harm.** The pools, `need`, `need_fulfilled` and the need bonus
  are the same during and after an injury.
- **Recovery writes no log line.** (Default, open question 6)

**When the count goes down.** `GameState.advance_tick` calls `recover_one_day()` once
on every subordinate at the start of the day, when the day number goes up and before
any task work. The injury itself comes later in the day, in the threat step, so the
day of the injury does not count as one of the 3. (Default, open question 7)

Someone injured on Day 10:

| Day | `injured_days` at the end of the day | That day's task work | Can be assigned once the day is over |
|---|---|---|---|
| 10 | 3 | done, before the injury | no |
| 11 | 2 | missed | no |
| 12 | 1 | missed | no |
| 13 | 0 | missed | yes |
| 14 | 0 | done, if assigned after Day 13 | yes |

On Day 13 the count reaches 0 before task work, but that work is still missed: the
subordinate is on no task, and the player can assign only between days.

## Edge cases

- **`randf()` returns exactly 0.3:** no second die. The check is strictly less
  than. (`GameState._generate_starting_subordinates`)
- **Fulfilled flag set with no need:** the roll still gets +2
  (`Subordinate.roll_for_area`), and nothing about needs is shown
  (`GDSAGui._update_subordinates`). Normal play never reaches this state.
- **Empty pool:** the roll is 0, or 2 with the flag set. Generation never makes
  an empty pool. (`DicePool.roll`, `Subordinate.roll_for_area`)
- **Same need twice:** two or three subordinates may have the same need. Each
  draw is independent. (`GameState._generate_starting_subordinates`)
- **Unknown area value:** treated as Intelligence. (`Subordinate.get_stat`)
- **Duration-based task:** `roll_for_area` is not called, so a fulfilled need
  has no effect there. See `tasks.md`. (`GameState.advance_tick`)
- **Two injured at once:** each has their own count. One recovering does not affect
  the other. (S8)
- **Injured with no task:** the same 3 days. There is no task to leave. (S8)
- **`injure()` on someone already injured:** the count is set to 3 again, not added
  to. Normal play never does this. (S8)
- **The game ends while someone is injured:** on a day that ends in famine or a failed
  tribute the count has already gone down, because that is done first. After that no
  day passes, so it stays as it is. (S8; `daily-tick.md`, G8)

## How to test

Tests are headless, in `tests/`. "Seed N" means a new `RandomNumberGenerator`
with `seed = N`. Seeded values were produced with Godot 4.8 stable. The
generation results were checked by feeding the same draws to the prototype's
`GameState`. Python's own generator gives different numbers for the same seed,
so compare the two versions by draws, never by seed.

Pools below are lists in stored order, not display text.

**T1 (S1).** `GovernanceArea` has three entries: `LOGISTICS` 0, `SECURITY` 1,
`INTELLIGENCE` 2. Their display names are "Logistics", "Security" and
"Intelligence".

**T2 (S2).** Create a subordinate with only an id, a name and three pools.
Expect `need == ""`, `need_fulfilled == false`, `current_task == ""`, and the
id, name and pools as given.

**T3 (S3).** Construct `GameState` with seeds 1, 2, 8 and 20. Each time expect
exactly three subordinates, with ids `vex`, `korrath`, `illyana` and names
"Administrator Vex", "Strategos Korrath", "Courtier Illyana", in that order.

**T4 (S4, S5).** Construct `GameState` with each seed and expect these values.
Together the four seeds cover every die and every need index. In every case
`need_fulfilled` is `false` and `current_task` is `""`.

| Seed | Subordinate | Logistics | Security | Intelligence | Need |
|---|---|---|---|---|---|
| 1 | `vex` | D3 | D3 | D6, D10 | Rare spices |
| 1 | `korrath` | D6 | D10, D10 | D3, D10 | `""` |
| 1 | `illyana` | D6 | D3 | D10 | Combat stimulants |
| 2 | `vex` | D6, D6 | D3 | D3, D3 | `""` |
| 2 | `korrath` | D3, D3 | D6, D10 | D6 | Personal guard detail |
| 2 | `illyana` | D6, D10 | D10 | D3, D3 | Luxurious quarters |
| 8 | `vex` | D10, D10 | D6, D3 | D10, D6 | Rare spices |
| 8 | `korrath` | D3 | D3 | D6 | Information network access |
| 8 | `illyana` | D3 | D6 | D6 | Combat stimulants |
| 20 | `vex` | D3 | D6 | D3 | Rare spices |
| 20 | `korrath` | D3 | D3 | D6 | Combat stimulants |
| 20 | `illyana` | D10 | D10 | D10 | Information network access |

To help trace a failure, Vex's draws for seed 1 are: 0, 0, 1, 0.6690 (no),
0.7897 (no), 0.1398 (yes), 2, 1.

**T5 (S5, number of draws).** After constructing `GameState`, call
`rng.randi_range(1, 1000)` on the same generator. This fails if generation or
the rest of construction made an extra or a missing draw.

| Seed | Draws made by generation | Next `randi_range(1, 1000)` |
|---|---|---|
| 1 | 24 | 345 |
| 2 | 27 | 64 |
| 8 | 24 | 10 |
| 20 | 21 | 977 |

**T6 (S6).** Give a subordinate three separate pools. `get_stat` with
`LOGISTICS`, `SECURITY` and `INTELLIGENCE` returns the `logistics`, `security`
and `intelligence` pool object respectively. `get_stat(99)` returns the
`intelligence` pool.

**T7 (S7, without and with the bonus).** Use a Logistics pool of D6, D10. With
seed 1 the dice come up 4 and 9.

| `need` | `need_fulfilled` | Seed | `roll_for_area(LOGISTICS)` |
|---|---|---|---|
| Rare spices | `false` | 1 | 13 |
| Rare spices | `true` | 1 | 15 |
| `""` | `true` | 1 | 15 |

A result of 17 means the bonus was wrongly added per die.

**T8 (S7, no extra draw, nothing used up).** After each roll in T7,
`rng.randi_range(1, 1000)` on the same generator returns 790, with or without
the bonus, and `need` and `need_fulfilled` are unchanged. Reset the generator to
seed 1 and roll again with the flag still true: the result is 15 again.

**T9 (empty pool).** With an empty Security pool, `roll_for_area(SECURITY)`
returns 0 when `need_fulfilled` is `false` and 2 when it is `true`, for any seed.

**T10 (strict `< 0.3`).** A seed cannot be relied on to give exactly 0.3, so the
verifier checks by reading the code that the comparison is `<` and not `<=`.

### Injury

T11 to T15 need no `GameState`, except where T11 names it. T16 to T18 need the daily
countdown in `advance_tick`. T16 and T17 also need the refusal in `tasks.md`.
Expected values are for `Balance.INJURY_DAYS` at 3.

**T11 (S2, S5). Uninjured at the start.** The subordinate of T2 has `injured_days` 0
and `is_injured` `false`. So has each of the starting three in `GameState` with seeds
1, 2, 8 and 20. T4 and T5 keep their values.

**T12 (S8). `injure()`.** Take a subordinate with `current_task` set to `watch`. After
`injure()`, `injured_days` is 3, `is_injured` is `true`, and `current_task` is still
`watch`, because `GameState` is what clears it. Then set `injured_days` to 1 and call
`injure()` again: it is 3, not 4.

**T13 (S8). Recovery.** After `injure()`, call `recover_one_day()` four times:

| Call | `injured_days` | `is_injured` |
|---|---|---|
| 1 | 2 | `true` |
| 2 | 1 | `true` |
| 3 | 0 | `false` |
| 4 | 0 | `false` |

**T14 (S8). Two overlapping injuries.** Take two subordinates, A and B.

| Step | A | B |
|---|---|---|
| `injure()` on A | 3 | 0 |
| `recover_one_day()` on both, then `injure()` on B | 2 | 3 |
| `recover_one_day()` on both | 1 | 2 |
| `recover_one_day()` on both | 0 | 1 |
| `recover_one_day()` on both | 0 | 0 |

**T15 (S8). No lasting harm.** Use pools of D6, D10 for Logistics, D3 for Security and
D3 for Intelligence, need "Rare spices" and `need_fulfilled` `true`. Check the
following before `injure()`, after it, and after each of three calls of
`recover_one_day()`: the three pools are the same objects with the same dice, `need`
and `need_fulfilled` are unchanged, and with the generator reset to seed 1
`roll_for_area(LOGISTICS)` returns 15 and the next `rng.randi_range(1, 1000)` returns
790, as in T7 and T8.

**Setup for T16 to T18.** Construct a `GameState`. Replace `subordinates` with `agent`,
"Test Administrator", each pool one D6, and `second`, "Second Administrator", each pool
one D10, neither with a need. Empty `tasks`, then add two Security tasks with
`duration_ticks` 20 that pay nothing: `watch`, "Watch", and `drill`, "Drill". Set `day`
to 9 and `tribute.days_until_due` to 100. Leave the resources at 50, 30 and 20. Make the
assignments the test names, and set the seed last.

"Injure X by hand" means what the threat step does, done straight after the tick: take
X's id out of the task's `assigned_subordinates`, set X's `current_task` to `""`, and
call `injure()`. Nothing after the threat step reads or changes `injured_days`, so the
result is the same. `threats.md` T13 covers an injury by a real riot.

With seed 21 no threat forms and no random event happens on Days 10 to 15, so the logs
below are complete. The tasks are duration-based and make no draws.

**T16 (S8). Day 10 to Day 14.** Assign `agent` to `watch`, set seed 21, and tick five
times. After Day 10, injure `agent` by hand. After each of Days 10 to 13, try to assign
`agent` to `watch`.

| After Day | `injured_days` | `is_injured` | `watch` progress | Assigning returns |
|---|---|---|---|---|
| 10 | 3 | `true` | 1 | `false` |
| 11 | 2 | `true` | 1 | `false` |
| 12 | 1 | `true` | 1 | `false` |
| 13 | 0 | `false` | 1 | `true` |
| 14 | 0 | `false` | 2 | not tried |

`current_task` is `""` after each refusal. The log is exactly:

```
Day 10: Test Administrator made 1 progress on Watch
Day 14: Test Administrator made 1 progress on Watch
```

**T17 (S8). Two overlapping injuries, in whole days.** Assign `agent` to `watch` and
`second` to `drill`, set seed 21, and tick six times. Injure `agent` by hand after Day
10 and `second` after Day 11. Assign `agent` to `watch` again after Day 13, and `second`
to `drill` again after Day 14. Both return `true`.

| After Day | `agent` `injured_days` | `watch` progress | `second` `injured_days` | `drill` progress |
|---|---|---|---|---|
| 10 | 3 | 1 | 0 | 1 |
| 11 | 2 | 1 | 3 | 2 |
| 12 | 1 | 1 | 2 | 2 |
| 13 | 0 | 1 | 1 | 2 |
| 14 | 0 | 2 | 0 | 2 |
| 15 | 0 | 3 | 0 | 3 |

The log is exactly:

```
Day 10: Test Administrator made 1 progress on Watch
Day 10: Second Administrator made 1 progress on Drill
Day 11: Second Administrator made 1 progress on Drill
Day 14: Test Administrator made 1 progress on Watch
Day 15: Test Administrator made 1 progress on Watch
Day 15: Second Administrator made 1 progress on Drill
```

**T18 (edge case). The game ends during an injury.** Assign nobody. Set Biologics to 0
and `population.hungry_days` to 2, and call `injure()` on `agent`. Tick once, with any
seed: the game is over by famine on Day 10 and `injured_days` is 2. Tick again: the day
is still 10 and `injured_days` is still 2.

### Existing tests

These changes break no existing test method. The constructor of `Subordinate` keeps its
parameters, generation keeps its draws, and nobody is injured in any existing test.
Tests that break because riots start to injure people belong to the specs that own the
threat step and the refusal.

Stage D breaks none in `tests/test_subordinate.gd` either. Every method there was run against a
throwaway copy of the simulation with the Stage D rules, and passes. T16 to T18 keep their logs:
no threat forms and no tribute is paid in them, so no new task arrives (`favours.md`, F2).

## Open questions

1. **How is a need fulfilled?** Nothing in the prototype ever sets
   `need_fulfilled` to true, so the +2 never happens in play. Default: port the
   field and the bonus, and add no way to set it. Only tests set it.
2. **Should the bonus require a need?** The prototype checks only the flag.
   Default: keep that.
3. **Are the internal ids acceptable?** The prototype has none. Default: `vex`,
   `korrath` and `illyana`, from the names. The player never sees them.
4. **What are "Overseer Grimm" and "Captain Nerys" for?** They may be meant as
   later recruits. Default: leave them out of the Godot code; they are recorded
   in S3.
5. **Should an unknown area be an error?** The prototype silently uses
   Intelligence. Default: keep that.
6. **Should the log say when someone has recovered?** The owner has not said. Default:
   no log line. The Subordinates tab stops showing the injury.
7. **On which day does the count go down?** The owner said "3 days", not which ones.
   Default: at the start of each day, before task work, beginning the day after the
   injury. The subordinate misses exactly three days of work.
