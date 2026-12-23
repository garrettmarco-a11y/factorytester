# Imperial tribute

The Imperium demands Materials from the hive at set times. When a payment falls
due it is taken automatically if the hive has enough. If not, a warning is
logged and it is asked for again a week later.

Source: `GameState.__init__`, `GameState.advance_tick` and
`GameState._handle_imperial_tribute` in `reference/grimdark_system_admin.py`.
Each rule names the function it was read from.

Related specs:

- `daily-tick.md`: the place of tribute within the day.
- `resources.md`: the Materials stockpile and how subtracting works.
- `main-screen.md`: how the countdown and the log are shown.

## What the player sees

- A new game says tribute is due in 7 days and costs 30 Materials.
  (`GameState.__init__`, `GDSAGui._update_status`)
- The number of days goes down by 1 each day. (`GameState.advance_tick`)
- On the day tribute is handled, the events log gets one line saying that it was
  paid or that payment failed. The countdown already shows the days to the next
  one: 30 after a payment, 7 after a miss. It never shows 0.
  (`GameState._handle_imperial_tribute`)
- The player does nothing to pay, and has no control to pay early, refuse or
  delay. All they can affect is how many Materials the hive holds.

## Class shape

`ImperialTribute` extends `RefCounted` and lives in
`scripts/sim/imperial_tribute.gd`.

| Prototype | Godot |
|---|---|
| `GameState.imperial_tribute_due` | `days_until_due: int` |
| `GameState.imperial_tribute_amount` | `amount: int` |
| `self.imperial_tribute_due -= 1` in `GameState.advance_tick` | `count_down() -> void` |
| `if self.imperial_tribute_due <= 0` in `GameState.advance_tick` | `is_due() -> bool` |
| `GameState._handle_imperial_tribute` | `handle(stockpile: ResourceStockpile, day: int) -> String` |

`handle` returns the log line, and `GameState` appends it to `events_log`. The
prototype keeps all of this in `GameState`; the split is a porting choice that
changes no behaviour.

## Rules

### R1. Starting values
Every new game starts with `days_until_due` 7 and `amount` 30.
(`GameState.__init__`)

### R2. The countdown
`days_until_due` goes down by exactly 1 at the start of every tick, together
with the day number going up. (`GameState.advance_tick`)

### R3. When tribute is handled
Later in the same tick, tribute is handled if `days_until_due` is 0 or less.
Otherwise nothing happens and nothing is logged. (`GameState.advance_tick`)

A new game starts on day 1, so the first tribute is handled on the seventh
tick, which is day 8.

### R4. Paid
If Materials at that moment are at least `amount`:
(`GameState._handle_imperial_tribute`)

1. Materials go down by the full `amount`.
2. The paid line (R6) is logged.
3. `days_until_due` is set to 30.

Holding exactly `amount` is enough, and leaves 0 Materials.

### R5. Missed
If Materials at that moment are less than `amount`:
(`GameState._handle_imperial_tribute`)

1. Nothing is taken, not even part of the amount.
2. The missed line (R6) is logged.
3. `days_until_due` is set to 7.

Nothing else happens. `amount` does not grow, no debt or count of misses is
kept, and Biologics, Minerals, tasks and subordinates are not affected.

### R6. Log lines
One line is logged each time tribute is handled, with exactly this text.
`<day>` is the new day number and `<amount>` is `amount`.
(`GameState._handle_imperial_tribute`)

| Outcome | Text |
|---|---|
| Paid | `Day <day>: Imperial tribute of <amount> Materials paid.` |
| Missed | `Day <day>: WARNING: Failed to pay Imperial tribute! Consequences incoming...` |

The missed line ends in three full stops, not a single ellipsis character.

### R7. The amount never changes
Nothing changes `amount` after the start. It is 30 every time, however many
payments were made or missed.
(`GameState.__init__`, `GameState._handle_imperial_tribute`)

### R8. No random draws
Counting down, checking and handling tribute never use the generator.
(`GameState.advance_tick`, `GameState._handle_imperial_tribute`)

### R9. The counter is above 0 after every tick
A counter that reaches 0 is set to 30 or 7 within the same tick. Between ticks
it is therefore always at least 1.
(`GameState.advance_tick`, `GameState._handle_imperial_tribute`)

## Edge cases

- **Repeated misses.** Each one is handled like the first, 7 days apart: days 8,
  15, 22 and so on. (`GameState._handle_imperial_tribute`)
- **Paying after a miss.** It costs one ordinary `amount`, whatever was missed
  before, and the next tribute is 30 days later.
  (`GameState._handle_imperial_tribute`)
- **Enough Materials the day after a miss.** Nothing is taken until the counter
  runs out again. (`GameState.advance_tick`)
- **Large stock.** Only one `amount` is taken, however much the hive holds.
  (`GameState._handle_imperial_tribute`)
- **Materials below 0.** This counts as a miss. Normal play never gets there.
  (`GameState._handle_imperial_tribute`)
- **Counter below 0.** Normal play never gets there, but tribute is still
  handled once, and the counter is set to exactly 30 or 7, with nothing carried
  over. (`GameState.advance_tick`, `GameState._handle_imperial_tribute`)

## How to test

T1 to T7 go in `tests/test_imperial_tribute.gd` and need only `ImperialTribute`
and `ResourceStockpile`. T8 to T11 run whole ticks and need `GameState`. No test
needs a scene.

Below, "the paid line for day 8" means
`Day 8: Imperial tribute of 30 Materials paid.` and "the missed line for day 8"
means
`Day 8: WARNING: Failed to pay Imperial tribute! Consequences incoming...`.
Compare whole strings.

**T1 (R1).** A new `ImperialTribute` has `days_until_due` 7 and `amount` 30.
Change both on one object, then make another: the new one has 7 and 30.

**T2 (R2, R3).** On a new `ImperialTribute`, call `count_down()` seven times.
`days_until_due` goes 6, 5, 4, 3, 2, 1, 0. `is_due()` is `false` after each of
the first six calls and `true` after the seventh.

**T3 (R4, R5, R6, R7).** For each row, use a new `ImperialTribute` and a new
stockpile. Set `days_until_due` to 0 and Materials to the starting value, then
call `handle(stockpile, 8)`.

| Materials | Outcome | Materials after | `days_until_due` after | Returns |
|---|---|---|---|---|
| 100 | paid | 70 | 30 | the paid line for day 8 |
| 31 | paid | 1 | 30 | the paid line for day 8 |
| 30 | paid | 0 | 30 | the paid line for day 8 |
| 29 | missed | 29 | 7 | the missed line for day 8 |
| 0 | missed | 0 | 7 | the missed line for day 8 |
| -10 | missed | -10 | 7 | the missed line for day 8 |

In every row, Biologics stay 30, Minerals stay 20 and `amount` stays 30.

**T4 (edge case: counter below 0).** With `days_until_due` -3, `is_due()` is
`true`. With 30 Materials, `handle` leaves `days_until_due` at 30, not 27. Set
it to -3 again with 29 Materials: `handle` leaves it at 7, not 4.

**T5 (R5, R7: no debt).** Set Materials to 29 and call `handle` three times, for
days 8, 15 and 22. All three are missed. Set Materials to 100 and call `handle`
for day 29. It is paid, Materials are 70, `days_until_due` is 30 and `amount`
is 30.

**T6 (R6: the amount in the text).** Set `amount` to 45 and Materials to 50, and
call `handle(stockpile, 12)`. It returns
`Day 12: Imperial tribute of 45 Materials paid.` and Materials are 5. The game
never changes `amount`; this only checks that the text and the payment both use
the field.

**T7 (R8).** `count_down`, `is_due` and `handle` take no generator, and
`ImperialTribute` neither holds one nor calls a global random function. Check
this by reading the code.

For T8 to T11, start from a new `GameState` and set Materials to the given value
before every tick, so that daily generation and random events cannot change the
outcome. "Tribute lines" are the lines in `events_log` that contain `tribute`.
The results hold for any seed.

**T8 (R2, R3, R4, R9).** Materials 1000 before each of 70 ticks. After the first
nine ticks `days_until_due` is 6, 5, 4, 3, 2, 1, 30, 29, 28. There are no tribute
lines after the sixth tick (day 7). After all 70 ticks (day 71) the tribute
lines are exactly the paid lines for days 8, 38 and 68. The counter was at least
1 after every tick.

**T9 (R2, R3, R5, R7, R9).** Materials 0 before each of 21 ticks. After the first
nine ticks `days_until_due` is 6, 5, 4, 3, 2, 1, 7, 6, 5. After all 21 ticks (day
22) the tribute lines are exactly the missed lines for days 8, 15 and 22, and
`amount` is 30. The counter was at least 1 after every tick.

**T10 (edge case: paying after a miss).** Run 51 ticks with Materials 0 before
each, except 1000 before the tick that starts on day 14 and ends on day 15. The
tribute lines are exactly: missed for day 8, paid for day 15, missed for day 45,
missed for day 52. `days_until_due` is then 7.

**T11 (edge case: enough the day after).** Materials 0 before each of the first
seven ticks, then 1000 before each of the next six. After those 13 ticks (day
14) the only tribute line is the missed line for day 8, and `days_until_due` is
1. One more tick with Materials 1000 adds the paid line for day 15.

## Open questions

Each has a default, so none of them blocks the builder.

1. **Consequences and cadence.** `hub/decisions.md` lists "Exact consequences and
   cadence of Imperial tribute" as not yet decided. Default: the behaviour above.
2. **Names.** The order fixes only the class name `ImperialTribute`. Default: use
   the field, method and file names under "Class shape" as written.
3. **The prototype's warning window.** `GDSAGui._advance_tick` has a pop-up,
   "Warning: Insufficient materials for Imperial tribute!", shown only if the
   counter is 0 or less after a tick. Because of R9 it never appears. Default:
   leave it out, so the log line is the only notice of a missed payment.
