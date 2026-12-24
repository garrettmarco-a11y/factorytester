# Random events

Once a day there is a small chance that something happens in the hive. There are
five possible events. Three change a stockpile and two only write to the log.

These are placeholder events, copied from the prototype as they are.

Source: the event check at the end of `GameState.advance_tick`, and
`GameState._generate_random_event`, in `reference/grimdark_system_admin.py`.
Each rule names the function it was read from.

Related specs:

- `daily-tick.md`: when in the day the check happens.
- `resources.md`: the stockpiles, and how adding and subtracting work.
- `main-screen.md`: how the events log is shown.

## What the player sees

- On most days, nothing: a day without an event writes no event line.
  (`GameState.advance_tick`)
- On about one day in ten, one new line in the events log, for example
  `Day 2: Asteroid mining yields extra minerals!`.
  (`GameState._generate_random_event`)
- The line does not say how much was gained or lost. The player sees only the
  new stockpile totals, which also include that day's other changes.
  (`GameState._generate_random_event`, `GDSAGui._update_resources`)
- There is no pop-up and nothing to choose. (`GDSAGui._advance_tick`)

## Class shape

`RandomEvents` extends `RefCounted` and lives in `scripts/sim/random_events.gd`.

| Prototype | Godot |
|---|---|
| The check in `advance_tick` | `check(rng: RandomNumberGenerator, day: int, stock: ResourceStockpile, events_log: Array[String]) -> String` returns the id of the event that happened, or `""` for none |
| `random.choice(events)` | `choose(rng: RandomNumberGenerator) -> String` returns an event id |
| The rest of `_generate_random_event` | `apply(event_id: String, rng: RandomNumberGenerator, day: int, stock: ResourceStockpile, events_log: Array[String]) -> void` writes the log line and carries out the effect |

`check` calls `choose` and then `apply`. The prototype does the choice and the
effect in one function. Splitting them changes no behaviour, and lets a test
call `apply` with the event it wants instead of waiting for a lucky roll.

`day` is the current day number. `stock` and `events_log` are the game's own
objects, changed in place.

## Rules

### R1. One check per tick
Each tick makes exactly one check: draw `rng.randf()`. If the result is below
0.1, one event happens. Otherwise nothing happens: no event line, no stockpile
change and no more draws. (`GameState.advance_tick`)

So the chance is 10% per day, there is never more than one event in a day, and
earlier events do not affect later checks.

### R2. The five events
When an event happens, draw `rng.randi_range(0, 4)` and use it as an index into
this list. All five are equally likely, whatever the stock.
(`GameState._generate_random_event`)

| Index | Id | Text | Effect | Amount draw |
|---|---|---|---|---|
| 0 | `asteroid_mining` | `Asteroid mining yields extra minerals!` | Add the amount to Minerals | `rng.randi_range(3, 8)` |
| 1 | `food_riots` | `Food riots in the lower sectors - biologics consumed.` | Subtract the amount from Biologics | `rng.randi_range(5, 10)` |
| 2 | `equipment_malfunction` | `Equipment malfunction - materials needed for repairs.` | Subtract the amount from Materials | `rng.randi_range(3, 7)` |
| 3 | `merchant_convoy` | `Merchant convoy arrives with trade opportunities.` | None | None |
| 4 | `heretic_cell` | `Heretic cell discovered in the manufacturing district.` | None | None |

Both ends of each amount range are included, and every amount in a range is
equally likely. The other two stockpiles never change.

The ids are a porting choice; the prototype has only the texts.

### R3. The log line
Every event appends exactly one line to the events log: `Day <day>: <text>`,
with the text from R2 word for word. The dash in two of the texts is a plain
hyphen with a space on each side. (`GameState._generate_random_event`)

### R4. The effect is tied to the id
The effect is looked up by event id, never by searching the text. The prototype
searches the text for `minerals`, `biologics consumed` and `materials needed`;
the table in R2 gives the same results. (`GameState._generate_random_event`)

### R5. A loss larger than the stock is refused whole
For `food_riots` and `equipment_malfunction`, if the amount is more than the
stock, nothing is taken, not even part of it. The amount is still drawn, the
normal line from R3 is still written, and no extra line is written. A loss equal
to the stock is taken and leaves 0.
(`GameState._generate_random_event`, `Resources.subtract`; see `resources.md`)

## Random draws, in order

(`GameState.advance_tick`, `GameState._generate_random_event`)

| Day | Draw 1: check | Draw 2: choice | Draw 3: amount |
|---|---|---|---|
| No event | `randf()`, 0.1 or more | none | none |
| `asteroid_mining` | `randf()`, below 0.1 | `randi_range(0, 4)` gives 0 | `randi_range(3, 8)` |
| `food_riots` | `randf()`, below 0.1 | `randi_range(0, 4)` gives 1 | `randi_range(5, 10)` |
| `equipment_malfunction` | `randf()`, below 0.1 | `randi_range(0, 4)` gives 2 | `randi_range(3, 7)` |
| `merchant_convoy` | `randf()`, below 0.1 | `randi_range(0, 4)` gives 3 | none |
| `heretic_cell` | `randf()`, below 0.1 | `randi_range(0, 4)` gives 4 | none |

`choose` makes only draw 2, and `apply` makes only draw 3.

## Edge cases

- **A draw of exactly 0.1** is not an event: the comparison is "below".
  (`GameState.advance_tick`)
- **Stock too small for some amounts only.** With 7 Biologics, a riot that draws
  5, 6 or 7 is paid and one that draws 8, 9 or 10 is refused.
  (`Resources.subtract`)
- **Stock of 0.** A loss event can still be chosen. It draws its amount, writes
  its line and takes nothing. (`GameState._generate_random_event`)
- **The same event on consecutive days** is allowed. Nothing remembers past
  events. (`GameState._generate_random_event`)

## How to test

Tests go in `tests/test_random_events.gd` and need no scene. "Seed N" means a
new `RandomNumberGenerator` with `seed = N`. Amounts are written as (Materials,
Biologics, Minerals). Each case starts with a new stockpile, (50, 30, 20) unless
another start is given, and an empty log.

Seeded values were produced with Godot 4.8 stable. Python gives different
numbers for the same seed, so compare the two versions by draws, never by seed.

"Next" is what `rng.randi_range(1, 1000)` returns on the same generator straight
after the call. It fails if a draw was missed or added.

**T1 (R2, R3, R4). Each event, chosen directly.** Call
`apply(id, rng, 5, stock, events_log)` once.

| Id | Seed | Amount | Result | Next |
|---|---|---|---|---|
| `asteroid_mining` | 3 | 3 | (50, 30, 23) | 119 |
| `asteroid_mining` | 1 | 6 | (50, 30, 26) | 369 |
| `asteroid_mining` | 5 | 8 | (50, 30, 28) | 998 |
| `food_riots` | 3 | 5 | (50, 25, 20) | 119 |
| `food_riots` | 1 | 8 | (50, 22, 20) | 369 |
| `food_riots` | 5 | 10 | (50, 20, 20) | 998 |
| `equipment_malfunction` | 2 | 3 | (47, 30, 20) | 684 |
| `equipment_malfunction` | 1 | 5 | (45, 30, 20) | 369 |
| `equipment_malfunction` | 3 | 7 | (43, 30, 20) | 119 |

For `merchant_convoy` and `heretic_cell`, use seed 1: the result is
(50, 30, 20), and `rng.state` is the same before and after.

In every case the log holds exactly one line, the one for that id:

```
Day 5: Asteroid mining yields extra minerals!
Day 5: Food riots in the lower sectors - biologics consumed.
Day 5: Equipment malfunction - materials needed for repairs.
Day 5: Merchant convoy arrives with trade opportunities.
Day 5: Heretic cell discovered in the manufacturing district.
```

**T2 (R5). Losses at and above the stock.** Call `apply` on day 5 with seed 1.
In every case Next is 369 and the log holds exactly the one line from T1.

| Id | Amount | Start | Case | Result |
|---|---|---|---|---|
| `food_riots` | 8 | (50, 8, 20) | exactly the stock | (50, 0, 20) |
| `food_riots` | 8 | (50, 7, 20) | one more than the stock | (50, 7, 20) |
| `food_riots` | 8 | (50, 0, 20) | nothing in stock | (50, 0, 20) |
| `equipment_malfunction` | 5 | (5, 30, 20) | exactly the stock | (0, 30, 20) |
| `equipment_malfunction` | 5 | (4, 30, 20) | one more than the stock | (4, 30, 20) |
| `equipment_malfunction` | 5 | (0, 30, 20) | nothing in stock | (0, 30, 20) |

**T3 (R2). Amount ranges.** For each of the three events with an amount, call
`apply` with every seed from 1 to 100, with a new stockpile each time. The
amounts seen are exactly 3 to 8 for `asteroid_mining`, 5 to 10 for `food_riots`
and 3 to 7 for `equipment_malfunction`.

**T4 (R1, R2, draw order). The whole check.** Call
`check(rng, 5, stock, events_log)` once.

| Seed | Returns | Amount | Result | Next |
|---|---|---|---|---|
| 1 | `""` | none | (50, 30, 20) | 790 |
| 76 | `asteroid_mining` | 8 | (50, 30, 28) | 840 |
| 39 | `food_riots` | 8 | (50, 22, 20) | 882 |
| 101 | `equipment_malfunction` | 6 | (44, 30, 20) | 880 |
| 28 | `merchant_convoy` | none | (50, 30, 20) | 443 |
| 13 | `heretic_cell` | none | (50, 30, 20) | 48 |

With seed 1 the log is empty. In the other cases it holds exactly the one line
from T1 for that id.

**T5 (R1). The threshold.** Call `check` once. Seed 3436 draws about 0.09996,
so an event happens. Seed 12542 draws about 0.10003, so none does and `check`
returns `""`.

**T6 (R1, R2). Odds.** Call `check` once with each seed from 1 to 1000, with a
new stockpile each time. Exactly 97 calls return an event:

| `asteroid_mining` | `food_riots` | `equipment_malfunction` | `merchant_convoy` | `heretic_cell` |
|---|---|---|---|---|
| 17 | 17 | 18 | 26 | 19 |

**T7 (R1, R3). Inside a day.** Construct a `GameState` with a generator and add
no tasks. Set that generator's `seed`, then advance one day. The results include
that day's generation and the city's meal of 4 Biologics (`resources.md`), and
rely on the order in `daily-tick.md`. No tribute is due. The meal is new in Stage B
(`hub/decisions.md`, "The population eats"), so the Biologics recorded in
`test_t7_inside_a_day` in `tests/test_random_events.gd` change to these.

| Seed | Generation | Event | Result | Log |
|---|---|---|---|---|
| 1 | 1, 1, 1 | none | (51, 27, 21) | empty |
| 24 | 1, 2, 1 | `asteroid_mining`, 7 | (51, 28, 28) | `Day 2: Asteroid mining yields extra minerals!` |
| 4 | 1, 2, 0 | `food_riots`, 6 | (51, 22, 20) | `Day 2: Food riots in the lower sectors - biologics consumed.` |
| 26 | 2, 1, 1 | `equipment_malfunction`, 4 | (48, 27, 21) | `Day 2: Equipment malfunction - materials needed for repairs.` |
| 2 | 2, 2, 0 | `merchant_convoy` | (52, 28, 20) | `Day 2: Merchant convoy arrives with trade opportunities.` |
| 8 | 3, 2, 2 | `heretic_cell` | (53, 28, 22) | `Day 2: Heretic cell discovered in the manufacturing district.` |

## Open questions

Each has a default, so none of them blocks the builder.

1. **Names.** The order fixes only the class name `RandomEvents`. Default: use
   the ids, method names and file name in this spec as written.
2. **Should a refused loss be reported?** The prototype writes the normal line,
   so the log can say `biologics consumed` when nothing was taken. Default: keep
   that.
3. **Should the log line show the amount?** The prototype does not. Default:
   keep that.
4. **What if `apply` is given an unknown id?** This cannot happen in the
   prototype. Default: do nothing, with no log line and no draw.
