# Random events

Once a day there is a small chance that something happens in the hive. There are
three possible events. One adds Minerals and two only write to the log.

**Authority.** The Godot game is the authority on its own behaviour. The rules came from
the event check at the end of `GameState.advance_tick`, and from
`GameState._generate_random_event`, in `reference/grimdark_system_admin.py`, which is now
only a record. Each rule names the function it was read from.

**Different from `reference/`.** The prototype has five events. Stage C retires two of
them, `food_riots` and `equipment_malfunction`, and threats replace them. (`hub/decisions.md`,
Stage C, "The food riots and equipment malfunction random events are retired") They have no
id, text or effect here. The other three keep their texts, amounts and log lines, and the
daily chance is still 10%.

Related specs:

- `daily-tick.md`: when in the day the check happens.
- `resources.md`: the stockpiles, and how adding works.
- `threats.md`: raids and riots, which replace the two retired events.
- `main-screen.md`: how the events log is shown.

## What the player sees

- On most days, nothing: a day without an event writes no event line.
  (`GameState.advance_tick`)
- On about one day in ten, one new line in the events log, for example
  `Day 2: Asteroid mining yields extra minerals!`.
  (`GameState._generate_random_event`)
- The line does not say how much was gained. The player sees only the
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

### R2. The three events
When an event happens, draw `rng.randi_range(0, 2)` and use it as an index into
this list. All three are equally likely, whatever the stock.
(`GameState._generate_random_event`; which three: `hub/decisions.md`, Stage C, the entry
named above)

| Index | Id | Text | Effect | Amount draw |
|---|---|---|---|---|
| 0 | `asteroid_mining` | `Asteroid mining yields extra minerals!` | Add the amount to Minerals | `rng.randi_range(3, 8)` |
| 1 | `merchant_convoy` | `Merchant convoy arrives with trade opportunities.` | None | None |
| 2 | `heretic_cell` | `Heretic cell discovered in the manufacturing district.` | None | None |

Both ends of the amount range are included, and every amount in it is equally likely.
No event takes anything from a stockpile, and none changes Materials or Biologics.

The ids are a porting choice; the prototype has only the texts.

### R3. The log line
Every event appends exactly one line to the events log: `Day <day>: <text>`,
with the text from R2 word for word. (`GameState._generate_random_event`)

### R4. The effect is tied to the id
The effect is looked up by event id, never by searching the text. The prototype
searches the text; for these three events the table in R2 gives the same results.
(`GameState._generate_random_event`)

### R5. An unknown id does nothing
If `apply` is given an id that is not in R2, it writes no line, changes no stockpile and
makes no draw. The two retired ids are unknown ids like any other. The game itself never
passes one. (`hub/decisions.md`, Stage C, the same entry; open question 3)

## Random draws, in order

(`GameState.advance_tick`, `GameState._generate_random_event`)

| Day | Draw 1: check | Draw 2: choice | Draw 3: amount |
|---|---|---|---|
| No event | `randf()`, 0.1 or more | none | none |
| `asteroid_mining` | `randf()`, below 0.1 | `randi_range(0, 2)` gives 0 | `randi_range(3, 8)` |
| `merchant_convoy` | `randf()`, below 0.1 | `randi_range(0, 2)` gives 1 | none |
| `heretic_cell` | `randf()`, below 0.1 | `randi_range(0, 2)` gives 2 | none |

`choose` makes only draw 2, and `apply` makes only draw 3.

In a whole day these come last, after the income draws and any draws of the threat step
(`daily-tick.md`, `threats.md`).

## Edge cases

- **A draw of exactly 0.1** is not an event: the comparison is "below".
  (`GameState.advance_tick`)
- **Empty stockpiles.** They make no difference: every event is as likely as before, and
  none takes anything. (`GameState._generate_random_event`)
- **A threat and an event on the same day.** Both can happen. The threat's line comes
  first. (`daily-tick.md`)
- **A new task and an event on the same day.** A line that says a new task is available also
  comes before the event's line, because the event check is the last step of the day.
  (`hub/decisions.md`, Stage D, "Complexity deepens as the game goes on"; `favours.md`, F2)
- **The same event on consecutive days** is allowed. Nothing remembers past
  events. (`GameState._generate_random_event`)

## How to test

Tests go in `tests/test_random_events.gd` and need no scene. "Seed N" means a
new `RandomNumberGenerator` with `seed = N`. Amounts are written as (Materials,
Biologics, Minerals). Each case starts with a new stockpile, (50, 30, 20), and an
empty log unless it says otherwise.

Seeded values were produced with Godot 4.8 stable, by a throwaway copy of the simulation
with these rules and the threat step. T7 was run again with the Stage D rules in place. Python
gives different numbers for the same seed, so compare the two versions by draws, never by seed.

"Next" is what `rng.randi_range(1, 1000)` returns on the same generator straight
after the call. It fails if a draw was missed or added.

**T1 (R2, R3, R4). Each event, applied directly.** Call
`apply(id, rng, 5, stock, events_log)` once.

| Id | Seed | Amount | Result | Next |
|---|---|---|---|---|
| `asteroid_mining` | 3 | 3 | (50, 30, 23) | 119 |
| `asteroid_mining` | 1 | 6 | (50, 30, 26) | 369 |
| `asteroid_mining` | 5 | 8 | (50, 30, 28) | 998 |
| `merchant_convoy` | 1 | none | (50, 30, 20) | 498 |
| `heretic_cell` | 1 | none | (50, 30, 20) | 498 |

For `merchant_convoy` and `heretic_cell`, `rng.state` is also the same before and after
`apply`.

In every case the log holds exactly one line, the one for that id:

```
Day 5: Asteroid mining yields extra minerals!
Day 5: Merchant convoy arrives with trade opportunities.
Day 5: Heretic cell discovered in the manufacturing district.
```

**T2 (R5). Unknown and retired ids.** Start with the log holding one line,
`Day 4: earlier line`. Call `apply(id, rng, 5, stock, events_log)` once with seed 1, for
each of `food_riots`, `equipment_malfunction`, `""`, `no_such_event` and `minerals`. The
result is (50, 30, 20), the log is still only the earlier line, `rng.state` is the same
before and after, and Next is 498.

**T3 (R2). The amount range.** Call `apply` for `asteroid_mining` with every seed from 1
to 100, with a new stockpile each time. The amounts seen are exactly 3 to 8:

| Amount | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|
| Times | 20 | 16 | 11 | 14 | 21 | 18 |

**T4 (R1, R2, draw order). The choice and the whole check.** Call `choose(rng)` once:

| Seed | Returns | Next |
|---|---|---|
| 1 | `asteroid_mining` | 369 |
| 3 | `asteroid_mining` | 119 |
| 2 | `merchant_convoy` | 684 |
| 6 | `merchant_convoy` | 779 |
| 5 | `heretic_cell` | 998 |
| 7 | `heretic_cell` | 522 |

Then, with new generators, call `check(rng, 5, stock, events_log)` once:

| Seed | Returns | Amount | Result | Next |
|---|---|---|---|---|
| 1 | `""` | none | (50, 30, 20) | 790 |
| 60 | `asteroid_mining` | 5 | (50, 30, 25) | 417 |
| 122 | `asteroid_mining` | 8 | (50, 30, 28) | 151 |
| 28 | `merchant_convoy` | none | (50, 30, 20) | 443 |
| 39 | `merchant_convoy` | none | (50, 30, 20) | 794 |
| 13 | `heretic_cell` | none | (50, 30, 20) | 48 |
| 76 | `heretic_cell` | none | (50, 30, 20) | 738 |

With seed 1 the log is empty. In the other cases it holds exactly the one line
from T1 for that id.

**T5 (R1). The threshold.** Call `check` once.

| Seed | First draw | Returns | Log | Next |
|---|---|---|---|---|
| 3436 | about 0.09996 | `merchant_convoy` | its line from T1 | 20 |
| 12542 | about 0.10003 | `""` | empty | 150 |

**T6 (R1, R2). Odds.** Call `check` once with each seed from 1 to 1000, with a
new stockpile each time. Exactly 97 calls return an event:

| `asteroid_mining` | `merchant_convoy` | `heretic_cell` | `""` |
|---|---|---|---|
| 34 | 33 | 30 | 903 |

After every call Materials are 50 and Biologics are 30: no event touches them.

**T7 (R1, R3). Inside a day.** Construct a `GameState` with a generator and add
no tasks. Set that generator's `seed`, then advance one day. The results include
that day's income and the city's meal of 4 Biologics (`resources.md`), and
rely on the order in `daily-tick.md`. No tribute is due. Income is written as (Materials,
Biologics, Minerals).

*No threat forms.* The day still makes one draw for the threat check, between income and
the event check.

| Seed | Income | Event | Result | Log | Next |
|---|---|---|---|---|---|
| 1 | 1, 1, 1 | none | (51, 27, 21) | empty | 130 |
| 58 | 1, 1, 0 | `asteroid_mining`, 7 | (51, 27, 27) | `Day 2: Asteroid mining yields extra minerals!` | 775 |
| 42 | 3, 1, 2 | `merchant_convoy` | (53, 27, 22) | `Day 2: Merchant convoy arrives with trade opportunities.` | 10 |
| 5 | 3, 2, 2 | `heretic_cell` | (53, 28, 22) | `Day 2: Heretic cell discovered in the manufacturing district.` | 760 |

*A threat forms on the same day.* The log is three lines: the threat's line,
`Day 2: NEW TASK: Informant Network is now available.`, and the event's line. The second is new
in Stage D (`favours.md`, F2). It makes no draw, so the results and Next are as before.

| Seed | Income | Event | Result | Next |
|---|---|---|---|---|
| 189 | 2, 2, 0 | `asteroid_mining`, 5 | (52, 28, 25) | 311 |
| 551 | 2, 1, 2 | `asteroid_mining`, 5 | (52, 27, 27) | 107 |

The threat's line is `Day 2: THREAT: A small riot is forming. It strikes in 3 days.` for seed
189, and `Day 2: THREAT: A small underhive gang raid is forming. It strikes in 3 days.` for
seed 551. The riot takes three draws to form and the raid takes four.

### Existing tests that must change

**Stage D** breaks one method in `tests/test_random_events.gd`. The list came from running every
existing test against a throwaway copy with the Stage D rules. With only the new line put into
T7, every test in the file passes there.

| Method | Why | New values in |
|---|---|---|
| `test_t7_inside_a_day` | The logs for seeds 189 and 551 gain the arrival line | T7 |

**Stage C** broke the ones below, and they have been changed since. That list came from running
every existing test against the throwaway copy of that stage.

In `tests/test_random_events.gd`:

| Method or constant | Why | New values in |
|---|---|---|
| `LINES` | Holds the two retired lines | T1 |
| `test_t1_events_with_an_amount` | Six cases use a retired id | T1 |
| `test_t2_losses_at_and_above_the_stock` | Only about refused losses. It is removed | none |
| `test_t3_amount_ranges` | Two cases use a retired id | T3 |
| `test_t4_whole_check` | Seeds 76, 39 and 101 now give another event. Gains the `choose` table | T4 |
| `test_t6_odds` | The counts are for five events | T6 |
| `test_t7_inside_a_day` | The threat check adds a draw, and two cases expect a retired event | T7 |

`test_t1_events_without_an_amount`, `test_t5_threshold` and `test_unknown_id_does_nothing`
still pass. The second gains the exact id and Next, and the third becomes T2, with the two
retired ids.

Methods in other files that fail when only the event list changes, with no threat step.
Their new values belong to the spec named:

| File | Methods | Spec |
|---|---|---|
| `tests/test_balance.gd` | `test_t25_exact_last_days` | `daily-tick.md` |
| `tests/test_daily_tick.gd` | `test_t3_step_order`, `test_t7_draw_table`, `test_t8_same_seed_same_result`, `test_t11_scenario_a`, `test_t12_scenario_b`, `test_t13_scenario_c`, `test_t14_failing_tick`, `test_t18_a_payout_saves_the_day`, `test_t19_starving_day`, `test_t22_hungry_on_the_day_a_tribute_is_due` | `daily-tick.md` |
| `tests/test_imperial_tribute.gd` | `test_t14_judged_when_the_tick_is_complete` | `imperial-tribute.md` |
| `tests/test_main_screen.gd` | `test_t40_game_over_by_famine`, `test_t41_blocked_controls_and_new_game_after_famine`, `test_t42_a_full_meal_clears_the_hunger_line` | `main-screen.md` |

The threat step breaks more methods in those files, and some in `tests/test_tasks.gd`. The
specs that own them list those.

## Open questions

Each has a default, so none of them blocks the builder.

1. **Names.** Default: the ids, method names and file name in this spec, which the game
   already uses.
2. **Should the log line show the amount?** The prototype does not. Default:
   keep that.
3. **What if `apply` is given an unknown id?** This cannot happen in normal play. Default:
   R5, do nothing, with no log line and no draw.
