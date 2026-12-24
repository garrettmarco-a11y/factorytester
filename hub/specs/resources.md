# Resources, population and food

The hive has three stockpiles: Materials, Biologics and Minerals. Each is a
whole number that starts at a fixed amount and grows a little every day. The
city's population eats Biologics every day. Three hungry days in a row end the
game.

Sources:

- **R1 to R6** were read from `ResourceType`, `Resources` and the resource
  generation lines of `GameState.advance_tick` in
  `reference/grimdark_system_admin.py`. Each names the function or class.
- **R7 to R12** are new in Stage B and are not in `reference/`. Each cites the
  entry under "Stage B" in `hub/decisions.md` that decides it. The Godot game is
  now the authority on its own behaviour, and `reference/` is only a record.

This spec also holds the table of all the Stage B balance numbers (R7). The Stage C
ones are in `threats.md` and the Stage D ones in `favours.md`.

Related specs:

- `daily-tick.md`: when in the day generation and the meal happen, and how a
  famine ends the game.
- `tasks.md`: tasks that pay Materials or Biologics.
- `imperial-tribute.md`: paying Materials as tribute.
- `random-events.md`: the random events, one of which adds Minerals.
- `threats.md`: raids and riots, which can take Biologics or Materials, and the Stage C
  balance numbers.
- `favours.md`: the Stage D balance numbers.
- `main-screen.md`: screen layout and exact wording.

## What the player sees

- The three amounts, in the order Materials, Biologics, Minerals, for example
  `Materials: 50`. (`GDSAGui._create_resources_tab`, `GDSAGui._update_resources`)
- A new game shows 50, 30 and 20. (`Resources`)
- After each day the amounts shown are the new ones. Daily generation is not
  announced: the numbers change, but the events log gets no line about it.
  (`GDSAGui._advance_tick`, `GameState.advance_tick`)
- The player has no control that adds or spends resources directly.
- Each day the city eats 4 Biologics, after that day's income. A full meal is
  not announced. (`hub/decisions.md`, "The population eats")
- On a day when there is too little, everything left is eaten and the log says,
  for example, `Day 14: The city went hungry. It needed 4 Biologics and had 3.`
  (`hub/decisions.md`, "Famine")
- On the third hungry day in a row the log also says, for example,
  `Day 16: FAMINE: The city has starved.`, and the game is over.
  (`hub/decisions.md`, "Famine")
- `main-screen.md` says where the population is shown and what the game-over
  message says.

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
| None: new in Stage B | `take_up_to(type: int, amount: int) -> int` |

`type` is a `ResourceType` value. The prototype has no separate function for
daily generation; giving it one is a porting choice that changes no behaviour.

Two classes are new in Stage B:

- `Balance` lives in `scripts/sim/balance.gd` and holds only balance constants: those in
  R7, those in `threats.md` and those in `favours.md`.
- `Population` extends `RefCounted` and lives in `scripts/sim/population.gd`.
  `GameState.population` holds the game's one `Population`.

| Member of `Population` | Meaning |
|---|---|
| `size: int` | How many people live in the city |
| `hungry_days: int` | How many hungry days in a row, up to and including the last meal |
| `starved: bool` | Whether the city has starved, which ends the game |
| `food_needed() -> int` | The Biologics one full meal takes (R9) |
| `eat(stockpile: ResourceStockpile, day: int) -> Array[String]` | One day's meal (R10 to R12). Returns the lines for the events log, in order |

`eat` does not write to the log itself; `GameState` appends the lines it returns.
`day` is used only in those lines.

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
- Stage B changes neither the starting amounts in R1 nor these ranges. They stay
  in `ResourceStockpile` and are not part of `Balance`.

### R5. Generation is silent
Daily generation writes no line to the events log. (`GameState.advance_tick`)

### R6. Only generation uses random draws
Only `generate_daily` uses the generator. (`Resources.add`, `Resources.subtract`)
The Stage B additions, `take_up_to`, `food_needed` and `eat`, make no draws, so
the meal does not shift the draws of any day it does not end.

### R7. The balance numbers
`Balance` is the one home of the balance numbers. These eleven constants are the Stage B
ones. `threats.md` has the table of those that Stage C adds, and `favours.md` the table of the
nine that Stage D adds. (`hub/decisions.md`, Stage B, "Balance numbers live in one script", and
Stages C and D, "The numbers")

| Constant | Value | Meaning | Rule in |
|---|---|---|---|
| `QUOTA_PROGRESS` | 15 | Progress needed to finish `Foundry Quota` | `tasks.md` |
| `QUOTA_PAYOUT` | 12 | Materials paid each time `Foundry Quota` is finished | `tasks.md` |
| `HARVEST_PROGRESS` | 15 | Progress needed to finish `Hydroponics Harvest` | `tasks.md` |
| `HARVEST_PAYOUT` | 12 | Biologics paid each time `Hydroponics Harvest` is finished | `tasks.md` |
| `POPULATION` | 4000 | People in the city in a new game | R8 |
| `BIOLOGICS_PER_THOUSAND` | 1 | Biologics eaten each day by each 1,000 people | R9 |
| `HUNGRY_DAYS_LIMIT` | 3 | Hungry days in a row that end the game | R12 |
| `FIRST_TRIBUTE_DAYS` | 7 | Days until the first tribute is due in a new game, so it is handled on Day 8 | `imperial-tribute.md` |
| `FIRST_TRIBUTE_AMOUNT` | 30 | Materials due at the first tribute | `imperial-tribute.md` |
| `TRIBUTE_INTERVAL` | 10 | Days from a paid tribute to the next one, unless that one is delayed | `imperial-tribute.md` |
| `TRIBUTE_GROWTH` | 10 | Materials added to the amount due after each paid tribute that is not held | `imperial-tribute.md` |

No other script in `scripts/` repeats one of these numbers, in code or in a
comment. It uses the constant instead. The same digits with another meaning are
fine, such as the 3 in a random event's range.

### R8. The population
A new `Population` has `size` equal to `Balance.POPULATION`, `hungry_days` 0 and
`starved` `false`. Nothing in this stage changes `size`.
(`hub/decisions.md`, "The population eats")

### R9. The food needed
`food_needed()` is `size / 1000`, times `Balance.BIOLOGICS_PER_THOUSAND`. With
4,000 people that is 4. It changes nothing.
(`hub/decisions.md`, "The population eats")

The 1000 is the unit named in the constant, not a balance number, so it may be
written in `population.gd`.

### R10. Taking what there is
`take_up_to(type, amount)` takes from one stockpile and returns how much it took.
It serves the rule that on a hungry day "the rest is eaten".
(`hub/decisions.md`, "Famine")

- **Stock is at least `amount`:** it takes `amount`.
- **Stock is less than `amount`:** it takes the whole stock and leaves 0.

The other two stockpiles do not change. `subtract` (R3) is not changed: it still
refuses a loss larger than the stock.

### R11. The daily meal
`eat(stockpile, day)` is called once per day, after that day's income and before
tribute. (`hub/decisions.md`, "The population eats" and "Famine") It takes up to
`food_needed()` Biologics with `take_up_to`.

- **It got all it needed:** `hungry_days` becomes 0, and it returns no lines.
  Holding exactly the amount needed is enough.
- **It got less:** this is a hungry day. All that was left is gone, `hungry_days`
  goes up by 1, and it returns this line:

```
Day <day>: The city went hungry. It needed <needed> Biologics and had <eaten>.
```

`<needed>` is `food_needed()`. `<eaten>` is what was taken, which can be 0.
Materials and Minerals never change.

### R12. Famine
If a hungry day brings `hungry_days` to `Balance.HUNGRY_DAYS_LIMIT`, `starved`
becomes `true`, and `eat` returns a second line after the one in R11:

```
Day <day>: FAMINE: The city has starved.
```

- Only hungry days in a row count, because a full meal sets the count to 0.
- Nothing sets `starved` back to `false`.
- `starved` ends the game at once: that day has no tribute and no random event.
  `daily-tick.md` owns this, and `GameState.game_over_cause()`.

(`hub/decisions.md`, "Famine")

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

- **Exactly enough food.** With 3 Biologics before the day and an income of 1,
  the city has the 4 it needs. The day is not a hungry day and leaves 0.
- **A payout on the same day feeds the city.** Tasks are worked before the meal.
  (`hub/decisions.md`, "The population eats"; `daily-tick.md`)
- **Threats come after the meal.** A gang raid, or a riot that destroys food, can leave
  too little for the next day, never for the same day. (`threats.md`, `daily-tick.md`)
- **`take_up_to` outside normal play.** With an amount of 0 or less, a stock of 0
  or less, or an unknown type, it changes nothing and returns 0. So a meal from a
  stock below 0 is a hungry day with `had 0`, and the stock stays as it is.
- **A meal after the city has starved.** This cannot happen in the game, because
  it is over. If `eat` is called directly it follows the same rules and `starved`
  stays `true`: a full meal sets the count to 0, and a hungry day at or above the
  limit returns both lines again.

## How to test

T1 to T12 go in `tests/test_resource_stockpile.gd`, and T13 to T18 in
`tests/test_population.gd`, which is new. None needs a scene. "Seed N" means
a new `RandomNumberGenerator` with `seed = N`. Amounts are written as
(Materials, Biologics, Minerals), and each case starts from a new stockpile
unless it says otherwise.

Expected values are for the constants in R7. If the owner tunes one, the tests
that depend on it change with it.

Seeded values were produced with Godot 4.8 stable; those that include the meal
came from a throwaway copy of the simulation with these rules, the threat step and the
three random events of Stage C. Python gives different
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
generator's `seed` to 1, then advance one day. The stockpile is (51, 27, 21): the
income is 1, 1 and 1, and the meal takes 4 Biologics. The events log is empty. No
tribute is due that day, and with this seed no threat forms and no random event happens.

**T9 (R6).** With seed 1, note `rng.state`, then add 7 Materials, subtract 20
Materials, subtract 100 Minerals and take up to 100 Biologics. `rng.state` is
unchanged. If the methods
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

**T11 (R10).** Take up to:

| Start | Type | Amount | Case | Returns | Result |
|---|---|---|---|---|---|
| (50, 30, 20) | Materials | 20 | less than the stock | 20 | (30, 30, 20) |
| (50, 30, 20) | Materials | 50 | exactly the stock | 50 | (0, 30, 20) |
| (50, 30, 20) | Materials | 51 | one more than the stock | 50 | (0, 30, 20) |
| (50, 30, 20) | Materials | 0 | nothing asked | 0 | (50, 30, 20) |
| (50, 30, 20) | Biologics | 29 | less than the stock | 29 | (50, 1, 20) |
| (50, 30, 20) | Biologics | 30 | exactly the stock | 30 | (50, 0, 20) |
| (50, 30, 20) | Biologics | 31 | one more than the stock | 30 | (50, 0, 20) |
| (50, 30, 20) | Minerals | 19 | less than the stock | 19 | (50, 30, 1) |
| (50, 30, 20) | Minerals | 20 | exactly the stock | 20 | (50, 30, 0) |
| (50, 30, 20) | Minerals | 21 | one more than the stock | 20 | (50, 30, 0) |

**T12 (`take_up_to`, edge cases).**

| Start | Type | Amount | Returns | Result |
|---|---|---|---|---|
| (0, 30, 20) | Materials | 5 | 0 | (0, 30, 20) |
| (0, 30, 20) | Materials | 0 | 0 | (0, 30, 20) |
| (-10, 30, 20) | Materials | 5 | 0 | (-10, 30, 20) |
| (50, 30, 20) | Materials | -5 | 0 | (50, 30, 20) |
| (50, 30, 20) | 99 | 5 | 0 | (50, 30, 20) |

**T13 (R8, R9). A new population.** `size` is 4000, `hungry_days` is 0, `starved`
is `false` and `food_needed()` is 4. The same holds for `population` in a new
`GameState`.

**T14 (R11). One meal.** For each row, use a new `Population` and a stockpile of
(50, *start*, 20). Call `eat(stockpile, 5)` once. `starved` is `false` and `size`
is 4000 in every row.

| Start | Result | `hungry_days` | Lines returned |
|---|---|---|---|
| 5 | (50, 1, 20) | 0 | none |
| 4 | (50, 0, 20) | 0 | none |
| 3 | (50, 0, 20) | 1 | `Day 5: The city went hungry. It needed 4 Biologics and had 3.` |
| 0 | (50, 0, 20) | 1 | `Day 5: The city went hungry. It needed 4 Biologics and had 0.` |
| -2 | (50, -2, 20) | 1 | `Day 5: The city went hungry. It needed 4 Biologics and had 0.` |

For T15 to T17, use one `Population` for the whole sequence. Set the Biologics to
the number given before each meal. The first meal is on day 2, the next on day 3,
and so on. "Hungry, had N" is the line in R11 with that day, 4 needed and N eaten.

**T15 (R11). A full meal clears the count.**

| Biologics before each meal | `hungry_days` after each | `starved` at the end | Lines returned, by meal |
|---|---|---|---|
| 3, 4 | 1, 0 | `false` | hungry, had 3; none |
| 3, 0, 4 | 1, 2, 0 | `false` | hungry, had 3; hungry, had 0; none |

**T16 (R12). Three in a row.** The last two rows are the edge case "A meal after
the city has starved".

| Day | Biologics before | After | `hungry_days` | `starved` | Lines returned |
|---|---|---|---|---|---|
| 2 | 3 | 0 | 1 | `false` | `Day 2: The city went hungry. It needed 4 Biologics and had 3.` |
| 3 | 0 | 0 | 2 | `false` | `Day 3: The city went hungry. It needed 4 Biologics and had 0.` |
| 4 | 0 | 0 | 3 | `true` | `Day 4: The city went hungry. It needed 4 Biologics and had 0.`, then `Day 4: FAMINE: The city has starved.` |
| 5 | 0 | 0 | 4 | `true` | `Day 5: The city went hungry. It needed 4 Biologics and had 0.`, then `Day 5: FAMINE: The city has starved.` |
| 6 | 4 | 0 | 0 | `true` | none |

**T17 (R12). Not in a row.** Set the Biologics to 0, 0, 4, 0, 0, 5, 0, 0 in turn.
`hungry_days` is 1, 2, 0, 1, 2, 0, 1, 2. That is six hungry days, but `starved` is
`false` after every meal and no line contains `FAMINE`. The meal from 5 leaves 1.

**T18 (R11, R12, seeded). Whole days.** Construct a `GameState` with a generator,
empty its `tasks` and set Biologics to 0. Set that generator's `seed` to 6, then
advance three days. No tribute falls due, no threat forms and no random event happens.
(The seed used to be 1. Since Stage C that seed forms a threat on Day 3, which would add
lines to the log.)

| Day | Income | Result | `hungry_days` | `game_over_cause()` |
|---|---|---|---|---|
| 2 | 2, 1, 2 | (52, 0, 22) | 1 | `NONE` |
| 3 | 3, 2, 2 | (55, 0, 24) | 2 | `NONE` |
| 4 | 3, 2, 1 | (58, 0, 25) | 3 | `FAMINE` |

The log is exactly:

```
Day 2: The city went hungry. It needed 4 Biologics and had 1.
Day 3: The city went hungry. It needed 4 Biologics and had 2.
Day 4: The city went hungry. It needed 4 Biologics and had 2.
Day 4: FAMINE: The city has starved.
```

The food eaten is that day's income, so a meal before income fails this test.

**T19 (R6, R7), by reading the code.** The verifier checks that:

- `balance.gd` holds the eleven constants in R7 with those values. The others in it are
  the ones listed in `threats.md` and `favours.md`.
- No other script in `scripts/` states one of those numbers with that meaning, as
  a literal, a default value, a second constant or in a comment. Search for each
  value and for each use of `Balance.`.
- `take_up_to`, `food_needed` and `eat` take no generator and use no random
  function.

Tests may write the numbers out, as the expected values above do.

### Existing tests that must change

**Stage D breaks none.** Every method in `tests/test_resource_stockpile.gd` and
`tests/test_population.gd` was run against a throwaway copy of the simulation with the Stage D
rules, and passes. The two that run whole days, `test_t8_one_day` and `test_t18_whole_days`,
keep their logs too: no threat forms and no tribute is paid in them, so no task arrives.

**Stage C** broke one method that belongs to this spec, and it has been changed since. The list
came from running every existing test against the throwaway copy of that stage.

| File | Method | Why | New values in |
|---|---|---|---|
| `tests/test_population.gd` | `test_t18_whole_days` | The threat check adds draws on Days 2 and 3 | T18 above |

`test_t8_one_day` in `tests/test_resource_stockpile.gd` also runs a whole day. It still
passes, with the same values. No other method in these two files runs a whole day.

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
5. **The wording of the two log lines.** The owner asked for a line on a hungry
   day but gave no words, and did not ask for a second line for the famine.
   Default: the lines in R11 and R12 as written.
6. **How is the rest eaten?** The owner decided that it is, not how. Default: a
   new method, `take_up_to`, which takes what there is. `subtract` still refuses
   a loss larger than the stock.
7. **What does a part of 1,000 people eat?** The size is always 4,000 in this
   stage, so this cannot come up. Default: nothing; `size / 1000` is whole-number
   division.
8. **What does `take_up_to` do with a negative amount?** Normal play never passes
   one. Default: take nothing and return 0.
