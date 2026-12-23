# Resources and daily generation

The hive has three stockpiles: Materials, Biologics and Minerals. Each is a
whole number that starts at a fixed amount and grows a little every day.

Source: `ResourceType`, `Resources` and the resource generation lines of
`GameState.advance_tick` in `reference/grimdark_system_admin.py`. Each rule names
the function or class it was read from.

Related specs:

- `daily-tick.md`: when in the day generation happens.
- `imperial-tribute.md`: paying Materials as tribute.
- `random-events.md`: events that add or remove resources.
- `main-screen.md`: screen layout and exact wording.

## What the player sees

- The three amounts, in the order Materials, Biologics, Minerals, for example
  `Materials: 50`. (`GDSAGui._create_resources_tab`, `GDSAGui._update_resources`)
- A new game shows 50, 30 and 20. (`Resources`)
- After each day the amounts shown are the new ones. Daily generation is not
  announced: the numbers change, but the events log gets no line about it.
  (`GDSAGui._advance_tick`, `GameState.advance_tick`)
- The player has no control that adds or spends resources directly.

## Class shape

`ResourceStockpile` extends `RefCounted` and lives in
`scripts/sim/resource_stockpile.gd`.

| Prototype | Godot |
|---|---|
| `ResourceType` | `enum ResourceType { MATERIALS, BIOLOGICS, MINERALS }` inside `ResourceStockpile` |
| `Resources.materials`, `.biologics`, `.minerals` | `materials: int`, `biologics: int`, `minerals: int` |
| `Resources.add` | `add(type: int, amount: int) -> void` |
| `Resources.subtract` | `subtract(type: int, amount: int) -> bool` |
| Three lines in `GameState.advance_tick` | `generate_daily(rng: RandomNumberGenerator) -> void` |

`type` is a `ResourceType` value. The prototype has no separate function for
daily generation; giving it one is a porting choice that changes no behaviour.

## Rules

### R1. Resource types and starting amounts
There are exactly three types. Every new stockpile starts with these amounts.
(`ResourceType`, `Resources`)

| Value | Constant | Display name | Starting amount |
|---|---|---|---|
| 0 | `MATERIALS` | Materials | 50 |
| 1 | `BIOLOGICS` | Biologics | 30 |
| 2 | `MINERALS` | Minerals | 20 |

The integer values are a porting choice; the prototype's enum holds only the
display names.

### R2. Adding
`add(type, amount)` increases that stockpile by `amount`. The other two do not
change. It returns nothing. (`Resources.add`)

### R3. Subtracting
`subtract(type, amount)` compares the stockpile with `amount`.
(`Resources.subtract`)

- **Stock is at least `amount`:** the stockpile goes down by `amount` and the
  call returns `true`. An exact match succeeds and leaves 0.
- **Stock is less than `amount`:** the call is refused whole. Nothing changes,
  no part is taken, and it returns `false`.

Either way, the other two stockpiles do not change.

### R4. Daily generation
`generate_daily(rng)` makes three draws, in this order, and adds each result to
its stockpile. (`GameState.advance_tick`)

| Step | Draw | Added to | Range, both ends included |
|---|---|---|---|
| 1 | `rng.randi_range(1, 3)` | Materials | 1 to 3 |
| 2 | `rng.randi_range(1, 2)` | Biologics | 1 to 2 |
| 3 | `rng.randi_range(0, 2)` | Minerals | 0 to 2 |

- All three draws are always made, whatever the stock. A Minerals result of 0
  still uses its draw.
- Within a range, every value is equally likely.
- It happens once per day.

### R5. Generation is silent
Daily generation writes no line to the events log. (`GameState.advance_tick`)

### R6. Adding and subtracting use no random draws
Only `generate_daily` uses the generator.
(`Resources.add`, `Resources.subtract`)

## Edge cases

- **No upper limit.** Stockpiles are never capped. (`Resources.add`)
- **Amount of 0.** Adding 0 changes nothing. Subtracting 0 from a stock of 0 or
  more changes nothing and returns `true`. (`Resources.add`, `Resources.subtract`)
- **Negative amounts are not checked for.** (`Resources.add`,
  `Resources.subtract`) Normal play never passes one. If one is passed:
  - `add` lowers the stockpile, and can take it below 0.
  - `subtract` raises the stockpile and returns `true`, as long as the stock is
    at least that negative amount.
- **Stock already below 0.** Subtracting 0 or more is refused, because the stock
  is less than the amount. (`Resources.subtract`)
- **Unknown type.** `add` does nothing. `subtract` does nothing and returns
  `false`, even for an amount of 0. (`Resources.add`, `Resources.subtract`)

## How to test

Tests go in `tests/test_resource_stockpile.gd` and need no scene. "Seed N" means
a new `RandomNumberGenerator` with `seed = N`. Amounts are written as
(Materials, Biologics, Minerals), and each case starts from a new stockpile
unless it says otherwise.

Seeded values were produced with Godot 4.8 stable. Python gives different
numbers for the same seed, so compare the two versions by draws, never by seed.

**T1 (R1).** `ResourceType` has exactly `MATERIALS` 0, `BIOLOGICS` 1 and
`MINERALS` 2, with display names "Materials", "Biologics" and "Minerals". A new
stockpile is (50, 30, 20). Add 7 Materials to one stockpile, then make another:
the new one is still (50, 30, 20).

**T2 (R2).** Add 7 of one type:

| Type | Result |
|---|---|
| Materials | (57, 30, 20) |
| Biologics | (50, 37, 20) |
| Minerals | (50, 30, 27) |

**T3 (R3).** Subtract:

| Type | Amount | Case | Returns | Result |
|---|---|---|---|---|
| Materials | 20 | less than the stock | `true` | (30, 30, 20) |
| Materials | 50 | exactly the stock | `true` | (0, 30, 20) |
| Materials | 51 | one more than the stock | `false` | (50, 30, 20) |
| Biologics | 30 | exactly the stock | `true` | (50, 0, 20) |
| Biologics | 31 | one more than the stock | `false` | (50, 30, 20) |
| Minerals | 20 | exactly the stock | `true` | (50, 30, 0) |
| Minerals | 21 | one more than the stock | `false` | (50, 30, 20) |

**T4 (R3).** On one stockpile, subtract 50 Materials, then 1 Materials. The
calls return `true` then `false`, and the result is (0, 30, 20).

**T5 (R4, seeded values).** Call `generate_daily` once on a new stockpile, then
call `rng.randi_range(1, 1000)` on the same generator. The last column fails if
a draw was missed or added.

| Seed | Draws | Result | Next `randi_range(1, 1000)` |
|---|---|---|---|
| 1 | 1, 1, 1 | (51, 31, 21) | 749 |
| 2 | 2, 2, 0 | (52, 32, 20) | 837 |
| 3 | 1, 1, 0 | (51, 31, 20) | 410 |
| 5 | 3, 2, 2 | (53, 32, 22) | 79 |

**T6 (R4, order and ranges).** For every seed from 1 to 100, use two generators
with that seed. Pass the first to `generate_daily` on a new stockpile. On the
second, call `randi_range(1, 3)`, `randi_range(1, 2)` and `randi_range(0, 2)` in
that order. The three increases match the three draws, and the two generators'
`state` values are equal. Over the 100 seeds, the increases seen are exactly
{1, 2, 3} for Materials, {1, 2} for Biologics and {0, 1, 2} for Minerals.

**T7 (R4, repeated days).** With seed 1, call `generate_daily` ten times on one
stockpile with the same generator. The result is (72, 47, 27).

**T8 (R5).** Construct a `GameState` with a generator and add no tasks. Set that
generator's `seed` to 1, then advance one day. The stockpile is (51, 31, 21) and
the events log is empty. No tribute is due that day, and with this seed no
random event happens.

**T9 (R6).** With seed 1, note `rng.state`, then add 7 Materials, subtract 20
Materials and subtract 100 Minerals. `rng.state` is unchanged. If the methods
take no generator, as under "Class shape", this holds by reading the code.

**T10 (edge cases).**

| Start | Call | Returns | Result |
|---|---|---|---|
| (50, 30, 20) | add 1000000 Materials | nothing | (1000050, 30, 20) |
| (50, 30, 20) | add 0 Materials | nothing | (50, 30, 20) |
| (50, 30, 20) | subtract 0 Materials | `true` | (50, 30, 20) |
| (0, 30, 20) | subtract 0 Materials | `true` | (0, 30, 20) |
| (50, 30, 20) | add -60 Materials | nothing | (-10, 30, 20) |
| (-10, 30, 20) | subtract 0 Materials | `false` | (-10, 30, 20) |
| (50, 30, 20) | subtract -5 Materials | `true` | (55, 30, 20) |
| (50, 30, 20) | add 5 of type 99 | nothing | (50, 30, 20) |
| (50, 30, 20) | subtract 0 of type 99 | `false` | (50, 30, 20) |

## Open questions

Each has a default, so none of them blocks the builder.

1. **Names.** The order fixes only the class name `ResourceStockpile`. Default:
   use the enum, method and file names under "Class shape" as written.
2. **Should negative amounts be rejected?** The prototype does not check.
   Default: keep that, and add no check.
3. **Should an unknown type be an error?** The prototype ignores it silently.
   Default: keep that.
4. **Should the player be told what was generated?** The prototype shows only
   the new totals. Default: keep that.
