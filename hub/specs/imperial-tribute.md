# Imperial tribute

The Imperium demands Materials from the hive at set times. When a payment falls
due it is taken automatically if the hive has enough. If not, a warning is
logged and the game is over.

Source: `GameState.__init__`, `GameState.advance_tick` and
`GameState._handle_imperial_tribute` in `reference/grimdark_system_admin.py`.
Each rule names the function it was read from.

Two things differ from `reference/`. Both are decided in "Changes from the
prototype" in `hub/decisions.md`, which overrides the prototype:

- **A failed tribute ends the game** (R5, R9). In the prototype a miss reset the
  countdown to a 7-day grace period and play went on.
- **Low Materials alert** (R10). The prototype has no working alert.

Related specs:

- `daily-tick.md`: the place of tribute within the day, and what a tick does once
  the game is over.
- `resources.md`: the Materials stockpile and how subtracting works.
- `main-screen.md`: how the countdown, the log, the alert and the end of the game
  are shown.

## What the player sees

- A new game says tribute is due in 7 days and costs 30 Materials.
  (`GameState.__init__`, `GDSAGui._update_status`)
- The number of days goes down by 1 each day. (`GameState.advance_tick`)
- On the day tribute is paid, the events log gets one line saying so. The
  countdown already shows the 30 days to the next one.
  (`GameState._handle_imperial_tribute`)
- On the day tribute cannot be paid, the events log gets one warning line, which
  is the last line of that game. The countdown stays at 0 and the game is over.
  Only a new game goes on from there. This differs from `reference/`
  (`hub/decisions.md`, "A failed tribute ends the game").
- When 3 days are left and the hive holds fewer Materials than the amount due,
  the player is alerted, at most once per tribute. This differs from `reference/`
  (`hub/decisions.md`, "Low Materials alert").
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
| Not in the prototype | `failed: bool` |
| Not in the prototype | `is_low_materials_alert(stockpile: ResourceStockpile) -> bool` |

`handle` returns the log line, and `GameState` appends it to `events_log`. The
prototype keeps all of this in `GameState`; the split is a porting choice that
changes no behaviour.

`GameState.is_game_over() -> bool` returns `tribute.failed`. There is no second
flag. `daily-tick.md`, G8, owns what follows from it.

## Rules

### R1. Starting values
Every new game starts with `days_until_due` 7 and `amount` 30.
(`GameState.__init__`) `failed` starts as `false`; it is not in the prototype.

### R2. The countdown
`days_until_due` goes down by exactly 1 at the start of every tick, together
with the day number going up. (`GameState.advance_tick`) After a miss there are
no more ticks, so it stops (R9).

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

`failed` is not changed.

Holding exactly `amount` is enough, and leaves 0 Materials.

### R5. Missed: the game is over
If Materials at that moment are less than `amount`:

1. Nothing is taken, not even part of the amount.
2. The missed line (R6) is logged.
3. `failed` is set to `true`.

Nothing else changes. `days_until_due` is not reset: it keeps the value it had,
which is 0 in normal play. `amount`, Biologics, Minerals, tasks and subordinates
are not affected.

The tick ends at once after the missed line, and later ticks change nothing
(`daily-tick.md`, G4 and G8). Nothing sets `failed` back to `false`; a new game
has a new `ImperialTribute`.

This differs from `reference/`, where `GameState._handle_imperial_tribute` set
the countdown to 7 and play went on. See `hub/decisions.md`, "A failed tribute
ends the game". Steps 1 and 2 are as in the prototype.

### R6. Log lines
One line is logged each time tribute is handled, with exactly this text.
`<day>` is the new day number and `<amount>` is `amount`.
(`GameState._handle_imperial_tribute`)

| Outcome | Text |
|---|---|
| Paid | `Day <day>: Imperial tribute of <amount> Materials paid.` |
| Missed | `Day <day>: WARNING: Failed to pay Imperial tribute! Consequences incoming...` |

The missed line ends in three full stops, not a single ellipsis character. Its
text is the prototype's, word for word, although the consequence is now the end
of the game.

### R7. The amount never changes
Nothing changes `amount` after the start. It is 30 every time, however many
payments were made, and it is still 30 after a miss.
(`GameState.__init__`, `GameState._handle_imperial_tribute`)

### R8. No random draws
Counting down, checking and handling tribute, and asking for the alert (R10),
never use the generator.
(`GameState.advance_tick`, `GameState._handle_imperial_tribute`)

### R9. The counter between ticks
While the game goes on, `days_until_due` is at least 1 whenever a tick has
returned, because a payment sets it to 30 within the same tick.
(`GameState.advance_tick`, `GameState._handle_imperial_tribute`)

After a miss it is 0 and stays 0. `is_due()` therefore stays `true`, but tribute
is not handled again, because later ticks do nothing. This differs from
`reference/`, where the counter restarted at 7 (`hub/decisions.md`, "A failed
tribute ends the game").

### R10. The low Materials alert
`is_low_materials_alert(stockpile)` returns `true` when `days_until_due` is
exactly 3 and the stockpile's Materials are below `amount`. In every other case
it returns `false`. Holding exactly `amount` gives `false`. It changes nothing
and makes no draws.

- The screen asks once after each tick, when the tick is complete. The Materials
  it looks at therefore include that day's income and any random event.
- The countdown is 3 after exactly one tick per tribute, so the alert comes at
  most once per tribute, and no flag is stored to remember it.
- Falling short later, with 2 days or 1 day left, gives no alert.
- What the pop-up says, and pausing the clock, are for `main-screen.md`.

This differs from `reference/` (`hub/decisions.md`, "Low Materials alert"). The
prototype's only tribute pop-up, "Warning: Insufficient materials for Imperial tribute!"
in `GDSAGui._advance_tick`, needed a counter of 0 or less after a tick, which the
prototype never had. It is not ported.

## Edge cases

- **A second miss.** There is none. The first miss ends the game.
  This differs from `reference/` (`hub/decisions.md`).
- **Missing a later tribute.** It ends the game just as missing the first one
  does, however many were paid before. This differs from `reference/`
  (`hub/decisions.md`).
- **Enough Materials after a miss.** It is too late. Nothing is taken and the
  game stays over. This differs from `reference/` (`hub/decisions.md`).
- **Large stock.** Only one `amount` is taken, however much the hive holds.
  (`GameState._handle_imperial_tribute`)
- **Materials below 0.** This counts as a miss. Normal play never gets there.
  (`GameState._handle_imperial_tribute`)
- **Counter below 0.** Normal play never gets there, but tribute is still
  handled. A payment sets the counter to exactly 30, with nothing carried over. A
  miss leaves it where it was.
  (`GameState.advance_tick`, `GameState._handle_imperial_tribute`)
- **`handle` called again after a miss.** The game never does this; only a test
  can. `handle` does not look at `failed`: it pays or misses as usual, and
  `failed` stays `true` even if it pays.
- **Alert, then enough Materials in time.** The tribute is paid as usual. The
  alert has no effect of its own.
- **The alert is not a forecast.** Income and events after it can still change
  whether the tribute is paid, either way.

## How to test

Tests go in `tests/test_imperial_tribute.gd`. T1 to T7 and T12 need only
`ImperialTribute` and `ResourceStockpile`. T8 to T11, T13 and T14 run whole ticks
and need `GameState`. No test needs a scene. `daily-tick.md` tests the failing
tick in full and the ticks after it.

The values for T3 to T5 and T8 to T14 were checked by running them in Godot 4.8
stable against a throwaway copy of the simulation with these rules.

Below, "the paid line for day 8" means
`Day 8: Imperial tribute of 30 Materials paid.` and "the missed line for day 8"
means
`Day 8: WARNING: Failed to pay Imperial tribute! Consequences incoming...`.
Compare whole strings.

**T1 (R1).** A new `ImperialTribute` has `days_until_due` 7, `amount` 30 and
`failed` `false`. Change all three on one object, then make another: the new one
has 7, 30 and `false`.

**T2 (R2, R3).** On a new `ImperialTribute`, call `count_down()` seven times.
`days_until_due` goes 6, 5, 4, 3, 2, 1, 0. `is_due()` is `false` after each of
the first six calls and `true` after the seventh.

**T3 (R4, R5, R6, R7).** For each row, use a new `ImperialTribute` and a new
stockpile. Set `days_until_due` to 0 and Materials to the starting value, then
call `handle(stockpile, 8)`.

| Materials | Outcome | Materials after | `days_until_due` after | `failed` after | Returns |
|---|---|---|---|---|---|
| 100 | paid | 70 | 30 | `false` | the paid line for day 8 |
| 31 | paid | 1 | 30 | `false` | the paid line for day 8 |
| 30 | paid | 0 | 30 | `false` | the paid line for day 8 |
| 29 | missed | 29 | 0 | `true` | the missed line for day 8 |
| 0 | missed | 0 | 0 | `true` | the missed line for day 8 |
| -10 | missed | -10 | 0 | `true` | the missed line for day 8 |

In every row, Biologics stay 30, Minerals stay 20 and `amount` stays 30.

**T4 (edge case: counter below 0).** Use a new `ImperialTribute` for each part.
With `days_until_due` -3, `is_due()` is `true`. With 30 Materials, `handle` leaves
`days_until_due` at 30, not 27, and `failed` `false`. With 29 Materials, it leaves
`days_until_due` at -3 and `failed` `true`.

**T5 (R5, R7, edge case: called again after a miss).** Set `days_until_due` to 0
and Materials to 29, and call `handle` for day 8 and again for day 9. Each returns
the missed line for its day, and leaves Materials 29, `days_until_due` 0,
`amount` 30 and `failed` `true`. Set Materials to 100 and call `handle` for day
10. It returns the paid line for day 10, Materials are 70, `days_until_due` is 30,
`amount` is 30, and `failed` is still `true`.

**T6 (R6: the amount in the text).** Set `amount` to 45 and Materials to 50, and
call `handle(stockpile, 12)`. It returns
`Day 12: Imperial tribute of 45 Materials paid.` and Materials are 5. The game
never changes `amount`; this only checks that the text and the payment both use
the field.

**T7 (R8).** `count_down`, `is_due`, `handle` and `is_low_materials_alert` take
no generator, and
`ImperialTribute` neither holds one nor calls a global random function. Check
this by reading the code.

For T8 to T11 and T13, start from a new `GameState` and set Materials to the given
value before every tick, so that daily generation and random events cannot change
the outcome. Go on setting them after the game is over. "Tribute lines" are the lines in `events_log` that contain `tribute`.
The results hold for any seed.

**T8 (R2, R3, R4, R9).** Materials 1000 before each of 70 ticks. After the first
nine ticks `days_until_due` is 6, 5, 4, 3, 2, 1, 30, 29, 28. There are no tribute
lines after the sixth tick (day 7). After all 70 ticks (day 71) the tribute
lines are exactly the paid lines for days 8, 38 and 68. After every tick the
counter was at least 1 and `is_game_over()` was `false`.

**T9 (R2, R3, R5, R7, R9).** Materials 0 before each of 21 ticks. After the first
nine ticks `days_until_due` is 6, 5, 4, 3, 2, 1, 0, 0, 0, and it is 0 after every
later one. `is_game_over()` is `false` after each of the first six ticks and
`true` after every later one. After all 21 ticks the day is 8, the only tribute
line is the missed line for day 8, it is the last line in the log, and `amount`
is 30.

**T10 (edge case: missing a later tribute).** Materials 1000 before each of 36
ticks, then 0 before each of 11 more. `is_game_over()` is `false` after each of
the first 36 ticks and `true` after every later one. After all 47 ticks the day is
38 and `days_until_due` is 0. The tribute lines are exactly the paid line for day
8 and the missed line for day 38, and the missed line is the last line in the log.

**T11 (edge case: enough after a miss).** Materials 0 before each of the first
seven ticks, then 1000 before each of the next ten. After those 17 ticks the day
is 8, Materials are exactly 1000, `days_until_due` is 0 and `is_game_over()` is
`true`. The only tribute line is the missed line for day 8, and it is the last
line in the log.

**T12 (R10). When the alert is on.** For each pair, use a new `ImperialTribute`
and a new stockpile, set both values and call `is_low_materials_alert(stockpile)`.

| `days_until_due` | Materials 29 | Materials 30 | Materials 31 |
|---|---|---|---|
| 4 | `false` | `false` | `false` |
| 3 | `true` | `false` | `false` |
| 2 | `false` | `false` | `false` |
| 1 | `false` | `false` | `false` |
| 0 | `false` | `false` | `false` |

After each call `days_until_due`, `amount`, `failed` and the three stockpiles are
as they were set. Then, with `days_until_due` 3 and Materials 40, set `amount` to
41: the alert is `true`. With `amount` 40 it is `false`.

**T13 (R10). Once per tribute.** Run 37 ticks. Set Materials to 1000 before ticks
7 and 37 and to 0 before every other tick. Call
`tribute.is_low_materials_alert(resources)` once after each tick. It is `true`
after ticks 4 and 34 (days 5 and 35) and `false` after the other 35. The tribute
lines are exactly the paid lines for days 8 and 38. Tick 34 is the only one of
ticks 8 to 37, the second tribute period, with an alert.

**T14 (R10). Judged when the tick is complete.** Use the setup of T3 in
`daily-tick.md`, with days until due 4 and the Materials below. Set seed 198 and
tick once. The day's income is 3 Materials, then an equipment malfunction takes 4.

| Materials before the tick | Materials after | Days until due after | Alert |
|---|---|---|---|
| 30 | 29 | 3 | `true` |
| 31 | 30 | 3 | `false` |

Judging before the event would give `false` for the first row. In both rows
`rng.state` is the same before and after asking.

## Existing tests that must change

These record the old behaviour in `tests/test_imperial_tribute.gd`. They change in
the same order as the code.

| Method | What changes |
|---|---|
| `test_t3_paid_and_missed` | `days_until_due` 0 instead of 7 after a miss, and `failed` |
| `test_t4_counter_below_zero` | -3 instead of 7 after a miss, and a new object for each part |
| `test_t5_no_debt` | Replaced by T5 above. It still passes with the new code, but only because it never counts down from the starting 7 |
| `test_t9_always_missed` | One miss, and the day stops at 8 |
| `test_t10_paid_after_a_miss` | Replaced by T10 above |
| `test_t11_enough_the_day_after` | Replaced by T11 above |

`test_t1_starting_values` and `test_t8_always_paid` still hold and gain the checks
of `failed` and `is_game_over()`. T12 to T14 are new.

## Open questions

Each has a default, so none of them blocks the builder.

1. **Cadence.** `hub/decisions.md` still lists "Exact consequences and cadence of
   Imperial tribute" as not yet decided. For early tests the consequence of a miss
   is the end of the game. Default for the cadence: 7 days, then every 30.
2. **Names.** Default: use the field, method and file names under "Class shape" as
   written.
3. **Does the failing day end at once?** Default: yes. The tick stops after the
   missed line, so that day has no random event.
4. **What does the countdown show after a miss?** Default: it stays at 0.
5. **Should the missed line say that the game is over?** Default: no. The
   prototype's text is kept word for word, "Consequences incoming..." included.
6. **When is the alert judged?** Default: when the tick that brings the countdown
   to 3 is complete, so that day's income and event count.
7. **What if `handle` is called again after a miss?** Only a test can do this.
   Default: it works as usual and `failed` stays `true`.
