# Subordinates and needs

Source: `reference/grimdark_system_admin.py`. Each rule names the function or
class it was read from.

This spec owns the governance areas, the subordinate's fields, how the starting
three are generated, and the need bonus. Related specs:

- `dice-pools.md`: how a pool rolls and how it is written as text.
- `tasks.md`: assignment, release, and how a roll becomes progress.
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

Two differences from the prototype, neither of which changes behaviour:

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
- `need_fulfilled` and `current_task` are left at their starting values.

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
