# Imperial tribute

The Imperium demands Materials from the hive at set times. When a payment falls
due it is taken automatically if the hive has enough, and the next one is larger.
If the hive has too little, a warning is logged and the game is over.

**Authority.** The Godot game is the authority on its own behaviour. The rules
marked "Stage B" come from "Tribute climbs" and the other entries under "Stage B"
in `hub/decisions.md`. Two older rules come from "Changes from the prototype" in
the same file: a failed tribute ends the game (R5, R9), and the low Materials alert
(R10). The other rules came from `reference/grimdark_system_admin.py`, which is now
only a record. The function names in brackets say where each of those was read.

Stage B replaces two older rules: a payment used to set the countdown to 30 days,
and the amount used to stay at 30 Materials for the whole game.

Related specs:

- `daily-tick.md`: the place of tribute within the day, and what a tick does once
  the game is over.
- `resources.md`: the Materials stockpile, how subtracting works, the meal and
  famine, and the table of `Balance` constants.
- `main-screen.md`: how the countdown, the log, the alert and the end of the game
  are shown.

## What the player sees

- A new game says tribute is due in 7 days and costs 30 Materials. (Stage B)
- The number of days goes down by 1 each day. (`GameState.advance_tick`)
- On the day tribute is paid, the events log gets one line naming the amount just
  paid. The countdown already shows 10 days to the next one, and its amount, which
  is 10 Materials larger. (Stage B)
- If every tribute is paid, the first four fall on Days 8, 18, 28 and 38 and cost
  30, 40, 50 and 60 Materials. (Stage B)
- On the day tribute cannot be paid, the events log gets one warning line, which
  is the last line of that game. The countdown stays at 0 and the game is over.
  Only a new game goes on from there. (`hub/decisions.md`, "A failed tribute ends
  the game")
- When 3 days are left and the hive holds fewer Materials than the amount due,
  the player is alerted, at most once per tribute. (`hub/decisions.md`, "Low
  Materials alert")
- On a day when the city starves, no tribute is taken or missed. The game has
  already ended. (Stage B, "Famine")
- The player does nothing to pay, and has no control to pay early, refuse or
  delay. All they can affect is how many Materials the hive holds.

## Class shape

`ImperialTribute` extends `RefCounted` and lives in
`scripts/sim/imperial_tribute.gd`. Its fields and methods keep their names and
types.

| Member | Meaning |
|---|---|
| `days_until_due: int` | Days to the next tribute |
| `amount: int` | Materials the next tribute takes |
| `failed: bool` | Set by a miss |
| `count_down() -> void` | One day passes (R2) |
| `is_due() -> bool` | Whether tribute is handled today (R3) |
| `handle(stockpile: ResourceStockpile, day: int) -> String` | Pays or misses (R4, R5) |
| `is_low_materials_alert(stockpile: ResourceStockpile) -> bool` | The alert (R10) |

`handle` returns the log line, and `GameState` appends it to `events_log`.

The numbers come from `scripts/sim/balance.gd`. (Stage B, "Balance numbers live in
one script")

| Constant | Value | Used for |
|---|---|---|
| `Balance.FIRST_TRIBUTE_DAYS` | 7 | `days_until_due` in a new game |
| `Balance.FIRST_TRIBUTE_AMOUNT` | 30 | `amount` in a new game |
| `Balance.TRIBUTE_INTERVAL` | 10 | `days_until_due` after a payment |
| `Balance.TRIBUTE_GROWTH` | 10 | Added to `amount` after a payment |

No other file in `scripts/` repeats them. `DAYS_AFTER_PAID` in
`imperial_tribute.gd` is removed. `ALERT_DAYS` (3) stays there, because it is not one
of the shared `Balance` constants. The comment on `amount` that says nothing in the
game changes it is no longer true and is replaced.

`GameState.game_over_cause()` is `GameOverCause.TRIBUTE` when `tribute.failed` is
`true`. A famine is the other way a game can end, and it never sets `failed`.
`daily-tick.md` owns `game_over_cause()` and `is_game_over()`.

## Rules

### R1. Starting values
Every new game starts with `days_until_due` 7 and `amount` 30, both read from
`Balance`, and with `failed` `false`. (`hub/decisions.md`, Stage B, "Tribute climbs"
and "Balance numbers live in one script")

### R2. The countdown
`days_until_due` goes down by exactly 1 at the start of every tick, together
with the day number going up. (`GameState.advance_tick`) Once the game is over, by a
miss or by famine, ticks do nothing, so it stops (R9).

### R3. When tribute is handled
Later in the same tick, after the day's income and the meal, tribute is handled if
`days_until_due` is 0 or less. Otherwise nothing happens and nothing is logged.
(`GameState.advance_tick`; the meal is Stage B, "The population eats")

- A new game starts on day 1, so the first tribute is handled on the seventh tick,
  which is day 8.
- If the city starves at the meal, the day has already ended and tribute is not
  handled, even if it was due. Nothing is taken, no tribute line is logged, and
  `amount` and `failed` do not change. (`hub/decisions.md`, Stage B, "Famine")
- A hungry day that does not end the game changes nothing here. Tribute is handled
  as usual.

### R4. Paid
If Materials at that moment are at least `amount`:
(`hub/decisions.md`, Stage B, "Tribute climbs")

1. Materials go down by the full `amount`.
2. The paid line (R6) is logged, with the amount just paid.
3. `days_until_due` is set to `Balance.TRIBUTE_INTERVAL`, 10.
4. `amount` goes up by `Balance.TRIBUTE_GROWTH`, 10.

`failed` is not changed. The line must name the amount from before step 4.

Holding exactly `amount` is enough, and leaves 0 Materials.

### R5. Missed: the game is over
If Materials at that moment are less than `amount`:

1. Nothing is taken, not even part of the amount.
2. The missed line (R6) is logged.
3. `failed` is set to `true`.

Nothing else changes. `days_until_due` is not reset: it keeps the value it had,
which is 0 in normal play. `amount` does not grow. Biologics, Minerals, tasks and
subordinates are not affected.

The tick ends at once after the missed line, and later ticks change nothing
(`daily-tick.md`). Nothing sets `failed` back to `false`; a new game has a new
`ImperialTribute`.

Stage B leaves this rule as it was. (`hub/decisions.md`, "A failed tribute ends the
game", and Stage B, "Tribute climbs")

### R6. Log lines
One line is logged each time tribute is handled, with exactly this text.
`<day>` is the new day number and `<amount>` is the amount just paid, not the next one.
(`GameState._handle_imperial_tribute`)

| Outcome | Text |
|---|---|
| Paid | `Day <day>: Imperial tribute of <amount> Materials paid.` |
| Missed | `Day <day>: WARNING: Failed to pay Imperial tribute! Consequences incoming...` |

The missed line ends in three full stops, not a single ellipsis character. Its
text is the prototype's, word for word, although the consequence is now the end
of the game.

### R7. The amount grows with each payment
`amount` goes up by 10 at each payment and at no other time. After n payments it is
30 + 10 x n. There is no upper limit. (`hub/decisions.md`, Stage B, "Tribute climbs")

| Tribute | Day | Materials | `amount` afterwards |
|---|---|---|---|
| 1st | 8 | 30 | 40 |
| 2nd | 18 | 40 | 50 |
| 3rd | 28 | 50 | 60 |
| 4th | 38 | 60 | 70 |

This replaces the old rule that the amount never changed.

### R8. No random draws
Counting down, checking and handling tribute, and asking for the alert (R10),
never use the generator.
(`GameState.advance_tick`, `GameState._handle_imperial_tribute`)

### R9. The counter between ticks
While the game goes on, `days_until_due` is at least 1 whenever a tick has
returned, because a payment sets it to 10 within the same tick.
(`hub/decisions.md`, Stage B, "Tribute climbs")

After a miss it is 0 and stays 0. `is_due()` therefore stays `true`, but tribute is
not handled again, because later ticks do nothing. (`hub/decisions.md`, "A failed
tribute ends the game")

After a famine it stays where the last tick left it. That is 0 if tribute was due on
the day the city starved. (`hub/decisions.md`, Stage B, "Famine")

### R10. The low Materials alert
`is_low_materials_alert(stockpile)` returns `true` when `days_until_due` is
exactly 3 and the stockpile's Materials are below `amount`. In every other case
it returns `false`. Holding exactly `amount` gives `false`. It changes nothing
and makes no draws.

- `amount` is the current one, so the second tribute is judged against 40, the third
  against 50, and so on. (`hub/decisions.md`, Stage B, "Tribute climbs")
- The screen asks once after each tick, when the tick is complete. The Materials
  it looks at therefore include that day's income and any random event.
- The countdown is 3 after exactly one tick per tribute, so the alert comes at
  most once per tribute, and no flag is stored to remember it. If every tribute is
  paid, the days it can come are 5, 15, 25, 35 and so on.
- Falling short later, with 2 days or 1 day left, gives no alert.
- It does not look at whether the game is over.
- What the pop-up says, and pausing the clock, are for `main-screen.md`.

The rule itself is from `hub/decisions.md`, "Low Materials alert", and Stage B does
not change it.

## Edge cases

- **A second miss.** There is none. The first miss ends the game.
  (`hub/decisions.md`, "A failed tribute ends the game")
- **Missing a later tribute.** It ends the game just as missing the first one
  does, however many were paid before. `amount` stays at the amount that was missed.
  (`hub/decisions.md`, the same entry)
- **Enough for the last tribute but not for this one.** It is a miss. With 30
  Materials the first tribute is paid and the second is not. (Stage B, "Tribute
  climbs")
- **Enough Materials after a miss.** It is too late. Nothing is taken and the
  game stays over. (`hub/decisions.md`, "A failed tribute ends the game")
- **Large stock.** Only one `amount` is taken, however much the hive holds.
  (`GameState._handle_imperial_tribute`)
- **Materials below 0.** This counts as a miss. Normal play never gets there.
  (`GameState._handle_imperial_tribute`)
- **Starving with tribute due and too few Materials.** The game ends by famine only.
  `failed` stays `false` and there is no missed line. (Stage B, "Famine")
- **Starving on the day the countdown reaches 3, with too few Materials.**
  `is_low_materials_alert` is still `true`, although the game is over. See open
  question 7.
- **Counter below 0.** Normal play never gets there, but tribute is still
  handled. A payment sets the counter to exactly 10, with nothing carried over, and
  `amount` grows once. A miss leaves the counter where it was.
- **`handle` called again after a miss.** The game never does this; only a test
  can. `handle` does not look at `failed`: it pays or misses as usual, a payment
  makes `amount` grow, and `failed` stays `true` even if it pays.
- **Alert, then enough Materials in time.** The tribute is paid as usual. The
  alert has no effect of its own.
- **The alert is not a forecast.** Income, payouts and events after it can still
  change whether the tribute is paid, either way.

## How to test

Tests go in `tests/test_imperial_tribute.gd`. T1 to T7 and T12 need only
`ImperialTribute`, `ResourceStockpile` and `Balance`. T8 to T11 and T13 to T16 run
whole ticks and need `GameState`. No test needs a scene. `daily-tick.md` tests the
failing tick in full and the ticks after it.

The values for every test except T7 were checked by running them in Godot 4.8
stable against a throwaway copy of the simulation with these rules, the meal and
famine.

The tests use plain numbers, not `Balance` constants, so that they catch a wrong
constant. Tuning one of the four constants means updating them in the same change; see
open question 2.

"The paid line for day 18 and 40" means
`Day 18: Imperial tribute of 40 Materials paid.` and "the missed line for day 8"
means
`Day 8: WARNING: Failed to pay Imperial tribute! Consequences incoming...`. Other
days and amounts are read the same way. Compare whole strings.

**T1 (R1).** `Balance.FIRST_TRIBUTE_DAYS` is 7, `FIRST_TRIBUTE_AMOUNT` 30,
`TRIBUTE_INTERVAL` 10 and `TRIBUTE_GROWTH` 10. A new `ImperialTribute` has
`days_until_due` 7, `amount` 30 and `failed` `false`. Change all three on one object,
then make another: the new one has 7, 30 and `false`.

**T2 (R2, R3).** On a new `ImperialTribute`, call `count_down()` seven times.
`days_until_due` goes 6, 5, 4, 3, 2, 1, 0. `is_due()` is `false` after each of
the first six calls and `true` after the seventh.

**T3 (R4, R5, R6, R7). Paid and missed.** In both parts Biologics stay 30 and Minerals
stay 20 in every row.

*First tribute.* For each row, use a new `ImperialTribute` and a new stockpile. Set
`days_until_due` to 0 and Materials to the starting value, then call
`handle(stockpile, 8)`.

| Materials | Materials after | `days_until_due` after | `amount` after | `failed` after | Returns |
|---|---|---|---|---|---|
| 100 | 70 | 10 | 40 | `false` | the paid line for day 8 and 30 |
| 31 | 1 | 10 | 40 | `false` | the paid line for day 8 and 30 |
| 30 | 0 | 10 | 40 | `false` | the paid line for day 8 and 30 |
| 29 | 29 | 0 | 30 | `true` | the missed line for day 8 |
| 0 | 0 | 0 | 30 | `true` | the missed line for day 8 |
| -10 | -10 | 0 | 30 | `true` | the missed line for day 8 |

*Second tribute.* For each row, use a new `ImperialTribute`. Set `days_until_due` to 0
and pay the first tribute from a stockpile with 30 Materials, for day 8. Call
`count_down()` ten times: `is_due()` is `false` after each of the first nine and `true`
after the tenth. Then call `handle(stockpile, 18)` with a new stockpile holding the
Materials below.

| Materials | Materials after | `days_until_due` after | `amount` after | `failed` after | Returns |
|---|---|---|---|---|---|
| 100 | 60 | 10 | 50 | `false` | the paid line for day 18 and 40 |
| 41 | 1 | 10 | 50 | `false` | the paid line for day 18 and 40 |
| 40 | 0 | 10 | 50 | `false` | the paid line for day 18 and 40 |
| 39 | 39 | 0 | 40 | `true` | the missed line for day 18 |
| 30 | 30 | 0 | 40 | `true` | the missed line for day 18 |
| 0 | 0 | 0 | 40 | `true` | the missed line for day 18 |

**T4 (edge case: counter below 0).** Use a new `ImperialTribute` for each part.
With `days_until_due` -3, `is_due()` is `true`. With 30 Materials, `handle` leaves
`days_until_due` at 10, not 7, `amount` at 40 and `failed` `false`. With 29 Materials,
it leaves `days_until_due` at -3, `amount` at 30 and `failed` `true`.

**T5 (R5, R7, edge case: called again after a miss).** Set `days_until_due` to 0
and Materials to 29, and call `handle` for day 8 and again for day 9. Each returns
the missed line for its day, and leaves Materials 29, `days_until_due` 0,
`amount` 30 and `failed` `true`. Set Materials to 100 and call `handle` for day
10. It returns the paid line for day 10 and 30, Materials are 70, `days_until_due` is
10, `amount` is 40, and `failed` is still `true`.

**T6 (R4, R6: the line names the amount just paid).** Set `amount` to 45 and Materials
to 105, and call `handle(stockpile, 12)`. It returns
`Day 12: Imperial tribute of 45 Materials paid.`, not 55. Materials are 60 and
`amount` is 55. Call `handle(stockpile, 22)` with the same stockpile. It returns
`Day 22: Imperial tribute of 55 Materials paid.`, Materials are 5 and `amount` is 65.

**T7 (R8).** `count_down`, `is_due`, `handle` and `is_low_materials_alert` take
no generator, and `ImperialTribute` neither holds one nor calls a global random
function. Check this by reading the code. In the same reading, check that
`imperial_tribute.gd` takes the four numbers from `Balance` and repeats none of them.

**Whole-tick tests.** For T8 to T11, T13, T15 and T16, make a `GameState`, then set
its generator's seed. Do each one with seeds 1, 2, 3 and 26; the results hold for any
seed. With seed 26 the first day has an equipment malfunction, which takes Materials.
Nobody is assigned to a task.

- Before every tick, set Materials to the value given, so that income and events
  cannot change the outcome.
- **Before every tick, also set Biologics to 1000.** This keeps the city fed.
  Otherwise a famine ends the longer tests early. Only T15 and T16 set Biologics to
  0, on purpose.
- Go on setting both after the game is over.
- "Tribute lines" are the lines in `events_log` that contain `tribute`.

**T8 (R2, R3, R4, R7, R9). Always paid.** Materials 1000 before each of 40 ticks.
There are no tribute lines after the sixth tick (day 7). After each tick
`days_until_due` and `amount` are:

| Ticks | Days | `days_until_due` | `amount` |
|---|---|---|---|
| 1 to 6 | 2 to 7 | 6 down to 1 | 30 |
| 7 to 16 | 8 to 17 | 10 down to 1 | 40 |
| 17 to 26 | 18 to 27 | 10 down to 1 | 50 |
| 27 to 36 | 28 to 37 | 10 down to 1 | 60 |
| 37 to 40 | 38 to 41 | 10 down to 7 | 70 |

`is_game_over()` is `false` after every tick. After all 40 the day is 41 and the
tribute lines are exactly:

```
Day 8: Imperial tribute of 30 Materials paid.
Day 18: Imperial tribute of 40 Materials paid.
Day 28: Imperial tribute of 50 Materials paid.
Day 38: Imperial tribute of 60 Materials paid.
```

**T9 (R2, R3, R5, R7, R9). Always missed.** Materials 0 before each of 21 ticks. After
the first nine ticks `days_until_due` is 6, 5, 4, 3, 2, 1, 0, 0, 0, and it is 0 after
every later one. `is_game_over()` is `false` after each of the first six ticks and
`true` after every later one. After all 21 ticks the day is 8, the only tribute
line is the missed line for day 8, it is the last line in the log, `amount` is 30 and
`game_over_cause()` is `TRIBUTE`.

**T10 (edge case: missing a later tribute).** Materials 1000 before each of 26
ticks, then 0 before each of 11 more. `is_game_over()` is `false` after each of
the first 26 ticks and `true` after every later one. After all 37 ticks the day is
28, `days_until_due` is 0, `amount` is 50 and `game_over_cause()` is `TRIBUTE`. The
tribute lines are exactly the paid line for day 8 and 30, the paid line for day 18 and
40, and the missed line for day 28, which is the last line in the log.

**T11 (edge case: enough after a miss).** Materials 0 before each of the first
seven ticks, then 1000 before each of the next ten. After those 17 ticks the day
is 8, Materials are exactly 1000, `days_until_due` is 0, `amount` is 30 and
`is_game_over()` is `true`. The only tribute line is the missed line for day 8, and it
is the last line in the log.

**T12 (R10). When the alert is on.** For each `amount` and each cell, use a new
`ImperialTribute` and a new stockpile, set the values and call
`is_low_materials_alert(stockpile)`.

With `amount` 30:

| `days_until_due` | Materials 29 | Materials 30 | Materials 31 |
|---|---|---|---|
| 3 | `true` | `false` | `false` |
| 4, 2, 1 or 0 | `false` | `false` | `false` |

With `amount` 40:

| `days_until_due` | Materials 39 | Materials 40 | Materials 41 |
|---|---|---|---|
| 3 | `true` | `false` | `false` |
| 4, 2, 1 or 0 | `false` | `false` | `false` |

After each call `days_until_due`, `amount`, `failed` and the three stockpiles are
as they were set.

**T13 (R10). Once per tribute.** Run 37 ticks with Materials 1000 before each. After
each tick, set Materials as below, then call
`tribute.is_low_materials_alert(resources)` once.

| Materials set after each tick | The alert is `true` after |
|---|---|
| `tribute.amount` - 1, one too few | ticks 4, 14, 24 and 34 only (days 5, 15, 25 and 35), when `amount` is 30, 40, 50 and 60 |
| `tribute.amount`, exactly enough | no tick |

Use a new game for each row. In both, the tribute lines are the four of T8.

**T14 (R10). Judged when the tick is complete.** Make a `GameState` and replace its
subordinates with one: id `agent`, name "Test Administrator", each pool one D6, no
need. Empty `tasks`. Add task `push`, "Last Push", Logistics, required 1, and assign
`agent`. Set `days_until_due` to 4, Biologics to 1000, and `amount` and Materials as
below. Set seed 198 and tick once. The day's income is 3 Materials, then an equipment
malfunction takes 4.

| `amount` | Materials before the tick | Materials after | `days_until_due` after | Alert |
|---|---|---|---|---|
| 30 | 30 | 29 | 3 | `true` |
| 30 | 31 | 30 | 3 | `false` |
| 40 | 40 | 39 | 3 | `true` |
| 40 | 41 | 40 | 3 | `false` |

Judging before the event would give `false` for the first and third rows. In every row
`rng.state` is the same before and after asking.

**T15 (R3, R9, edge cases: starving).** Use a new game for each row. Set
`population.hungry_days` to 2, Biologics to 0, and `days_until_due` and Materials as
below. Tick once. The day's income of 1 or 2 Biologics cannot cover the meal of 4, so
this is the third hungry day.

| `days_until_due` before | Materials before | `days_until_due` after | Materials after | Alert |
|---|---|---|---|---|
| 1 | 1000 | 0 | 1000 plus the day's income | `false` |
| 1 | 0 | 0 | the day's income | `false` |
| 4 | 0 | 3 | the day's income | `true` |

The day's income is 1 to 3 Materials: the first `randi_range(1, 3)` of a second
generator with the same seed. In every row `game_over_cause()` is `FAMINE`, `failed` is
`false`, `amount` is 30 and there are no tribute lines.

**T16 (R3). Hungry but not starving.** As the first two rows of T15, but with
`population.hungry_days` 1.

| Materials before | `days_until_due` after | `amount` after | `game_over_cause()` | The only tribute line |
|---|---|---|---|---|
| 1000 | 10 | 40 | `NONE` | the paid line for day 2 and 30 |
| 0 | 0 | 30 | `TRIBUTE` | the missed line for day 2 |

## Existing tests that must change

In `tests/test_imperial_tribute.gd`, in the same order as the code:

| Method or helper | What changes |
|---|---|
| `PAID` | Takes the amount as well as the day |
| `_run` | Also sets Biologics to 1000 before every tick, and also returns `amount` for T8. This keeps T8 to T11 fed |
| `test_t1_starting_values` | Gains the check of the four `Balance` constants |
| `test_t3_paid_and_missed` | After a payment, 10 days instead of 30 and `amount` 40 instead of 30. The part for the second tribute is new |
| `test_t4_counter_below_zero` | After the payment, 10 instead of 30. Gains the check of `amount` |
| `test_t5_called_again_after_a_miss` | After the payment on day 10, 10 days instead of 30 and `amount` 40 instead of 30 |
| `test_t6_amount_in_text` | Starts with 105 Materials instead of 50, checks `amount`, and pays a second time |
| `test_t8_always_paid` | 40 ticks instead of 70, the new countdown and amounts, and paid lines for days 8, 18, 28 and 38 instead of 8, 38 and 68 |
| `test_t9_always_missed` | Same results. Fed through `_run`, and gains the check of the cause |
| `test_t10_missing_a_later_tribute` | 26 paid ticks instead of 36, and the miss is on day 28 instead of 38, after two payments. Gains the checks of `amount` and the cause |
| `test_t11_enough_after_a_miss` | Same results. Fed through `_run`, and gains the check of `amount` |
| `test_t12_when_the_alert_is_on` | The two single checks at 40 Materials become a full table for `amount` 40 |
| `test_t13_once_per_tribute` | Materials are set after each tick from the current `amount`, for two runs. Alerts after ticks 4, 14, 24 and 34 instead of 4 and 34 |
| `test_t14_judged_when_the_tick_is_complete` | Sets Biologics to 1000, and gains the two rows for `amount` 40 |

`test_t2_countdown` does not change. T15 and T16 are new. The comment at the top of the
file that lists the tests is updated.

## Open questions

Each has a default, so none of them blocks the builder.

1. **Does the amount ever stop growing?** `hub/decisions.md` names no limit. Default:
   no. It grows by 10 with every payment.
2. **Should these tests survive tuning?** `hub/decisions.md` wants the owner to be able
   to tune the numbers. Default: the tests state the numbers in the decision, so
   tuning a tribute constant means updating this spec and these tests with it.
3. **Does the failing day end at once?** Default: yes. The tick stops after the
   missed line, so that day has no random event.
4. **What does the countdown show after a miss?** Default: it stays at 0, with the
   amount that was missed.
5. **Should the missed line say that the game is over?** Default: no. The text stays
   as it is, "Consequences incoming..." included.
6. **When is the alert judged?** Default: when the tick that brings the countdown
   to 3 is complete, so that day's income and event count.
7. **Should the alert appear on the day the city starves?** `is_low_materials_alert`
   does not know that the game is over. Default: it stays that way, and the screen
   decides whether to show the alert (`main-screen.md`).
8. **What if `handle` is called again after a miss?** Only a test can do this.
   Default: it works as usual and `failed` stays `true`.
