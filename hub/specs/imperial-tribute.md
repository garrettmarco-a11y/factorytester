# Imperial tribute

The Imperium demands Materials from the hive at set times. When a payment falls
due it is taken automatically if the hive has enough, and the next one is larger.
If the hive has too little, a warning is logged and the game is over. A favour from the
noble houses can delay a payment, or keep the one after it from growing.

**Authority.** The Godot game is the authority on its own behaviour. The rules
marked "Stage B" come from "Tribute climbs" and the other entries under "Stage B"
in `hub/decisions.md`. Two older rules come from "Changes from the prototype" in
the same file: a failed tribute ends the game (R5, R9), and the low Materials alert
(R10). Stage D adds to the alert. The other rules came from
`reference/grimdark_system_admin.py`, which is now only a record. The function names in
brackets say where each of those was read.

The rules marked "Stage D" come from "Stage D" in `hub/decisions.md`, "The nobles' favour
has two uses" and "The low Materials alert is given again after a delay", and from the
acceptance lines "A nobles' favour can be called in" and "After a tribute is delayed" under
"Stage D" in `hub/roadmap.md`. A rule marked "default" is a working choice and is listed
under "Open questions".

Stage B replaces two older rules: a payment used to set the countdown to 30 days,
and the amount used to stay at 30 Materials for the whole game.

Related specs:

- `daily-tick.md`: the place of tribute within the day, and what a tick does once
  the game is over.
- `favours.md`: how a nobles' favour is earned and called in, when a call is refused, the
  log line of each call, and when `Court the Noble Houses` arrives.
- `resources.md`: the Materials stockpile, how subtracting works, the meal and
  famine, and the table of the Stage B `Balance` constants.
- `threats.md`: raids and riots. A bandit raid takes Materials, before tribute is handled.
- `main-screen.md`: how the countdown, the log, the alert and the end of the game
  are shown.

## What the player sees

- A new game says tribute is due in 7 days and costs 30 Materials. (Stage B)
- The number of days goes down by 1 each day. (`GameState.advance_tick`)
- On the day tribute is paid, the events log gets one line naming the amount just
  paid. The countdown already shows 10 days to the next one, and its amount, which
  is 10 Materials larger unless that payment was held. (Stage B; Stage D)
- When the first tribute is paid, the next log line says that `Court the Noble Houses` is
  available. (Stage D, "A new game shows only" in `hub/roadmap.md`; `favours.md`)
- If every tribute is paid and no favour is called in, the first four fall on Days 8, 18, 28
  and 38 and cost 30, 40, 50 and 60 Materials. (Stage B)
- With a banked nobles' favour the player can delay the tribute they are waiting for: it
  falls due 5 days later, once for each tribute. Or they can hold the demand: the tribute
  they are waiting for costs what it did, and the one after it costs the same. (Stage D)
- On the day tribute cannot be paid, the events log gets one warning line, which
  is the last line of that game. The countdown stays at 0 and the game is over.
  Only a new game goes on from there. (`hub/decisions.md`, "A failed tribute ends
  the game")
- When 3 days are left and the hive holds fewer Materials than the amount due,
  the player is alerted. That happens at most once for a tribute that is not delayed.
  (`hub/decisions.md`, "Low Materials alert") If the tribute is delayed, the alert is given
  again when the new countdown reaches 3 days and Materials are still too few. (Stage D)
- On a day when the city starves, no tribute is taken or missed. The game has
  already ended. (Stage B, "Famine")
- The player does nothing to pay, and has no control to pay early or refuse. Without a
  nobles' favour, all they can affect is how many Materials the hive holds.

## Class shape

`ImperialTribute` extends `RefCounted` and lives in
`scripts/sim/imperial_tribute.gd`. The fields and methods it had keep their names and
types. Stage D adds the last two fields and the last two methods.

| Member | Meaning |
|---|---|
| `days_until_due: int` | Days to the next tribute |
| `amount: int` | Materials the next tribute takes |
| `failed: bool` | Set by a miss |
| `is_delayed: bool` | This tribute has been delayed, so it cannot be delayed again |
| `is_held: bool` | The next payment will not make `amount` grow |
| `count_down() -> void` | One day passes (R2) |
| `is_due() -> bool` | Whether tribute is handled today (R3) |
| `handle(stockpile: ResourceStockpile, day: int) -> String` | Pays or misses (R4, R5) |
| `is_low_materials_alert(stockpile: ResourceStockpile) -> bool` | The alert (R10) |
| `delay() -> void` | Puts this tribute off (R11) |
| `hold() -> void` | Holds the next demand (R12) |

`handle` returns the log line, and `GameState` appends it to `events_log`.

`delay` and `hold` change the tribute only. They write no line, know nothing of favours and
check nothing. `GameState.call_in_tribute_delay()` and `call_in_tribute_hold()` check that
the call is allowed, use up the favour, call these methods and write the log line
(`favours.md`, F7 and F8). Nothing else in the game calls them. (The two names are defaults,
open question 13)

**There is no `alert_passed`.** The first plan for Stage D had a third field with this name,
to stop a second alert for a delayed tribute. The owner has since decided that the alert is
given again (R10), so the field would have nothing to do, and it is left out. `favours.md`
(F7 and its tests) and `daily-tick.md` may still name it until they are corrected. On this
point this spec is the one to follow. (Stage D, "The low Materials alert is given again after
a delay"; leaving the field out is a default, open question 15)

The numbers come from `scripts/sim/balance.gd`. (Stage B, "Balance numbers live in
one script")

| Constant | Value | Used for |
|---|---|---|
| `Balance.FIRST_TRIBUTE_DAYS` | 7 | `days_until_due` in a new game |
| `Balance.FIRST_TRIBUTE_AMOUNT` | 30 | `amount` in a new game |
| `Balance.TRIBUTE_INTERVAL` | 10 | `days_until_due` after a payment |
| `Balance.TRIBUTE_GROWTH` | 10 | Added to `amount` after a payment that is not held |
| `Balance.TRIBUTE_DELAY_DAYS` | 5 | Added to `days_until_due` by a delay. New in Stage D |

No other file in `scripts/` repeats them. `ALERT_DAYS` (3) stays in
`imperial_tribute.gd`, because it is not one of the shared `Balance` constants. The comments
there that say `amount` grows with every payment, and that the countdown is at `ALERT_DAYS`
after only one tick per tribute, are no longer true and are replaced.

`GameState.game_over_cause()` is `GameOverCause.TRIBUTE` when `tribute.failed` is
`true`. A famine is the other way a game can end, and it never sets `failed`.
`daily-tick.md` owns `game_over_cause()` and `is_game_over()`.

## Rules

### R1. Starting values
Every new game starts with `days_until_due` 7 and `amount` 30, both read from
`Balance`, and with `failed` `false`. (`hub/decisions.md`, Stage B, "Tribute climbs"
and "Balance numbers live in one script") `is_delayed` and `is_held` are `false` too.
(Stage D)

### R2. The countdown
`days_until_due` goes down by exactly 1 at the start of every tick, together
with the day number going up. (`GameState.advance_tick`) Once the game is over, by a
miss or by famine, ticks do nothing, so it stops (R9).

Only two other things change the counter: a payment (R4) and a delay (R11). Neither a delay
nor a hold changes the speed of the countdown. (Stage D)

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
3. `days_until_due` is set to `Balance.TRIBUTE_INTERVAL`, 10. That is 10 days from the day
   of payment, also when the tribute was delayed. (Default, open question 10)
4. `amount` goes up by `Balance.TRIBUTE_GROWTH`, 10, unless `is_held` is `true`. If it is,
   `amount` stays as it is. (Stage D)
5. `is_delayed` and `is_held` both become `false`, so the next tribute can be delayed and
   held in its turn. (Stage D)

`failed` is not changed. The line must name the amount from before step 4.

After a payment `GameState` appends the paid line and then, straight after it, the arrival of
`Court the Noble Houses`, if that task is not in `tasks` yet. (Stage D; `favours.md`, F2)

Holding exactly `amount` is enough, and leaves 0 Materials.

### R5. Missed: the game is over
If Materials at that moment are less than `amount`:

1. Nothing is taken, not even part of the amount.
2. The missed line (R6) is logged.
3. `failed` is set to `true`.

Nothing else changes. `days_until_due` is not reset: it keeps the value it had,
which is 0 in normal play. `amount` does not grow. `is_delayed` and `is_held` keep their
values. (Default, open question 14) Biologics, Minerals, tasks and subordinates are not
affected.

The tick ends at once after the missed line, and later ticks change nothing
(`daily-tick.md`). Nothing sets `failed` back to `false`; a new game has a new
`ImperialTribute`.

A tribute that was delayed or held can still be missed, and the game ends just the same. A
held tribute still costs its full amount. No task arrives after a miss.

Stages B and D leave this rule as it was. (`hub/decisions.md`, "A failed tribute ends the
game", and Stage B, "Tribute climbs")

### R6. Log lines
`handle` returns one line each time tribute is handled, with exactly this text.
`<day>` is the new day number and `<amount>` is the amount just paid, not the next one.
(`GameState._handle_imperial_tribute`)

| Outcome | Text |
|---|---|
| Paid | `Day <day>: Imperial tribute of <amount> Materials paid.` |
| Missed | `Day <day>: WARNING: Failed to pay Imperial tribute! Consequences incoming...` |

The missed line ends in three full stops, not a single ellipsis character. Its
text is the prototype's, word for word, although the consequence is now the end
of the game. The lines for calling in a delay or a hold are in `favours.md`, F9.

### R7. The amount grows with each payment that is not held
`amount` goes up by 10 at each payment that is not held, and at no other time. After n
payments, h of them held, it is 30 + 10 x (n - h). There is no upper limit.
(`hub/decisions.md`, Stage B, "Tribute climbs", and Stage D)

Without a hold:

| Tribute | Day | Materials | `amount` afterwards |
|---|---|---|---|
| 1st | 8 | 30 | 40 |
| 2nd | 18 | 40 | 50 |
| 3rd | 28 | 50 | 60 |
| 4th | 38 | 60 | 70 |

With a hold called in while the 2nd tribute is awaited:

| Tribute | Day | Materials | `amount` afterwards |
|---|---|---|---|
| 1st | 8 | 30 | 40 |
| 2nd, held | 18 | 40 | 40 |
| 3rd | 28 | 40 | 50 |
| 4th | 38 | 50 | 60 |

Growth starts again from the held amount with the payment after it. The step that was left
out is never made up. (Stage D; default for the last sentence, open question 11)

### R8. No random draws
Counting down, checking and handling tribute, asking for the alert (R10), delaying (R11)
and holding (R12) never use the generator.
(`GameState.advance_tick`, `GameState._handle_imperial_tribute`)

### R9. The counter between ticks
While the game goes on, `days_until_due` is at least 1 whenever a tick has
returned, because a payment sets it to 10 within the same tick.
(`hub/decisions.md`, Stage B, "Tribute climbs")

It can be above 10. A delay adds 5 to whatever is left, so the most it can be in play is 15,
when the delay is called in on the day of a payment. (Stage D) The first tribute can be
neither delayed nor held in play, because nobles' favours cannot be earned before it is paid.

After a miss it is 0 and stays 0. `is_due()` therefore stays `true`, but tribute is
not handled again, because later ticks do nothing. (`hub/decisions.md`, "A failed
tribute ends the game")

After a famine it stays where the last tick left it. That is 0 if tribute was due on
the day the city starved. (`hub/decisions.md`, Stage B, "Famine")

### R10. The low Materials alert
`is_low_materials_alert(stockpile)` returns `true` when `days_until_due` is
exactly 3 and the stockpile's Materials are below `amount`. In every other case it returns
`false`. Holding exactly `amount` gives `false`. It changes nothing and makes no draws. It
does not look at `is_delayed` or `is_held`.

- `amount` is the current one, so without a hold the second tribute is judged against 40,
  the third against 50, and so on. (`hub/decisions.md`, Stage B, "Tribute climbs") A hold
  does not lower what the waiting tribute costs, so it does not change how that one is
  judged. (Stage D)
- The screen asks once after each tick, when the tick is complete. The Materials
  it looks at therefore include that day's income and any random event.
- **Not delayed: at most once per tribute.** The countdown is 3 after exactly one tick.
  (`hub/decisions.md`, "Low Materials alert") If every tribute is paid and none is delayed,
  the days it can come are 5, 15, 25, 35 and so on.
- **Delayed: judged each time the countdown reaches 3.** The day of the delay itself brings
  no alert, because the countdown is then at least 6. (Stage D, "The low Materials alert is
  given again after a delay")
  - Delayed with 4 or more days left, the countdown has not been at 3 yet. It gets there once,
    after the delay, so the alert can come once.
  - Delayed with 3 days or fewer left, the countdown reaches 3 a second time, 5 days after the
    first. If Materials are below `amount` both times, the alert comes twice for this tribute.
    A tribute can be delayed only once, so it is never more than twice.
  - The second judging does not depend on the first. A player who had enough the first time
    and falls short later is alerted the second time. (Default, open question 9)
- No flag is needed for any of this. The countdown alone decides it.
- Falling short later, with 2 days or 1 day left, gives no alert.
- It does not look at whether the game is over.
- What the pop-up says, and pausing the clock, are for `main-screen.md`.

The rule itself is from `hub/decisions.md`, "Low Materials alert". Stage B does not change
it. In Stage D the method stays as it was, and only the number of times the countdown can
reach 3 is new.

### R11. Delaying the tribute
`delay()` does this, in this order: (Stage D)

1. `days_until_due` goes up by `Balance.TRIBUTE_DELAY_DAYS`, 5.
2. `is_delayed` becomes `true`.

`amount`, `failed` and `is_held` do not change.

- A tribute can be delayed once. `GameState` refuses a second delay while `is_delayed` is
  `true` (`favours.md`, F7). The payment sets it to `false`, so the next tribute can be
  delayed again.
- The tribute is paid or missed on the new day, by the ordinary rules. The next one falls due
  10 days after the day it is paid (R4), so every later tribute also moves by 5 days.

| Days left when delayed | Days left after | If delayed in the wait for the 2nd tribute: called in on | Paid on | The 3rd falls on | The alert for the 2nd is judged on |
|---|---|---|---|---|---|
| 10 | 15 | Day 8 | Day 23 | Day 33 | Day 20 |
| 4 | 9 | Day 14 | Day 23 | Day 33 | Day 20 |
| 3 | 8 | Day 15 | Day 23 | Day 33 | Days 15 and 20 |
| 1 | 6 | Day 17 | Day 23 | Day 33 | Days 15 and 20 |

### R12. Holding the next demand
`hold()` sets `is_held` to `true` and changes nothing else. (Stage D)

- The waiting tribute falls due on the same day and costs the same. Its payment leaves
  `amount` as it is and sets `is_held` to `false` (R4).
- At most one hold can be waiting. `GameState` refuses another while `is_held` is `true`
  (`favours.md`, F8). After the payment a new one can be called in, for another favour.
- It makes no difference on which day of the wait the hold is called in.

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
  `amount` grows once, unless it is held. A miss leaves the counter where it was.
- **`handle` called again after a miss.** The game never does this; only a test
  can. `handle` does not look at `failed`: it pays or misses as usual, a payment
  makes `amount` grow unless it is held and clears the two Stage D fields, and `failed`
  stays `true` even if it pays.
- **Alert, then enough Materials in time.** The tribute is paid as usual. The
  alert has no effect of its own.
- **The alert is not a forecast.** Income, payouts and raids after it can still
  change whether the tribute is paid, either way.
- **A delay on the last day.** With 1 day left the counter becomes 6. The alert for this
  tribute was judged 2 days ago, and is judged again 3 days later. (R10, R11)
- **A delay with exactly 3 days left.** The counter becomes 8. If the alert was given that
  day, it is given again 5 days later if Materials are still too few. If they were enough that
  day and are too few 5 days later, it is given then for the first time. If they were too few
  and are now enough, it is not given again. (R10)
- **A delay with 4 days left.** The counter becomes 9, and the alert is judged once, 6 days
  later. (R10)
- **A delay on the day of a payment, with 10 days left.** The counter becomes 15. It is the
  next tribute that is delayed, not the one just paid. (R4, R9)
- **Materials too low on the day the tribute was first due.** After a delay nothing is taken
  or missed that day. Only the new day counts. (R3, R11)
- **A second delay of the same tribute.** It is refused, also when the first was called in
  many days ago. Once the tribute is paid, a delay is accepted for the next one. (R11;
  `favours.md`, F7)
- **A hold and a delay on the same tribute.** Both work, in either order, on the same day or
  on different days, for one favour each. The result is the same: it is paid 5 days later and
  the amount does not grow. (R11, R12; default, open question 12)
- **Two held payments in a row.** This takes two favours: the second hold can be called in
  only after the first held payment. Three tributes in a row then cost the same. (R12)
- **Missing a delayed or held tribute.** It is a miss like any other. The two fields stay
  as they were, and further calls are refused because the game is over. (R5)
- **Starving while a delayed or held tribute is due.** As always, tribute is not handled, and
  the two fields stay as they were. (R3)

## How to test

Tests go in `tests/test_imperial_tribute.gd`. T1 to T7, T12 and T17 to T20 need only
`ImperialTribute`, `ResourceStockpile` and `Balance`. T8 to T11, T13 to T16 and T21 to T28 run
whole ticks and need `GameState`. No test needs a scene. `daily-tick.md` tests the
failing tick in full and the ticks after it.

The values for every test except T7 were checked by running them in Godot 4.8
stable against a throwaway copy of the simulation with these rules, the threats and random
events of Stage C, and the tasks, informants and favours of Stage D.

The tests use plain numbers, not `Balance` constants, so that they catch a wrong
constant. Tuning one of the five constants means updating them in the same change; see
open question 2.

"The paid line for day 18 and 40" means
`Day 18: Imperial tribute of 40 Materials paid.` and "the missed line for day 8"
means
`Day 8: WARNING: Failed to pay Imperial tribute! Consequences incoming...`. Other
days and amounts are read the same way. Compare whole strings.

**T1 (R1).** `Balance.FIRST_TRIBUTE_DAYS` is 7, `FIRST_TRIBUTE_AMOUNT` 30,
`TRIBUTE_INTERVAL` 10, `TRIBUTE_GROWTH` 10 and `TRIBUTE_DELAY_DAYS` 5. A new
`ImperialTribute` has `days_until_due` 7, `amount` 30, and `failed`, `is_delayed` and
`is_held` `false`. Change all five on one object, then make another: the new one has 7, 30 and
three times `false`.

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

**T7 (R8).** `count_down`, `is_due`, `handle`, `is_low_materials_alert`, `delay` and `hold`
take no generator, and `ImperialTribute` neither holds one nor calls a global random
function. Check this by reading the code. In the same reading, check that
`imperial_tribute.gd` takes the five numbers from `Balance` and repeats none of them.

**Whole-tick tests.** For T8 to T11, T13, T15, T16 and T21 to T28, make a `GameState`, then set
its generator's seed. Do each one with seeds 1, 2, 3, 26 and 176; the results hold for any
seed. Nobody is assigned to a task, so every threat runs its course. With Materials 1000
before each tick:

| Seed | Threats that matter here |
|---|---|
| 1, 2, 3 | Bandit raids take Materials on Day 7, 6 and 19 |
| 26 | A riot forms on Day 2, breaks out on Day 5 and never ends |
| 176 | Bandit raids take 15 Materials on Days 8 and 28, both tribute days |

- Before every tick, set Materials to the value given, so that income and raids
  cannot change the outcome.
- **Before every tick, also set Biologics to 1000.** This keeps the city fed.
  Otherwise a famine ends the longer tests early. It is also far more than a riot can
  destroy in a day. Only T15, T16 and T28 set Biologics to
  0, on purpose.
- Go on setting both after the game is over.
- "Tribute lines" are the lines in `events_log` that contain `tribute`. The line of a delay
  or a hold is one of them. The arrival of `Court the Noble Houses` is not.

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

**T14 (R10). Judged when the tick is complete.** For each row, make a `GameState`, set its
generator's seed, and set `amount`. Tick four times, with Biologics 1000 before each, and
Materials 1000 before each of the first three and as below before the fourth. It is then
Day 5. Nobody is assigned.

- With seed 85 a small bandit raid forms on Day 2. On Day 5 the income is 3 Materials, and
  then the raid strikes and takes 15. The log is exactly these four lines. The two arrivals
  are new in Stage D (`favours.md`, F2):

  ```
  Day 2: THREAT: A small outland bandit raid is forming. It strikes in 3 days.
  Day 2: NEW TASK: Informant Network is now available.
  Day 5: The small outland bandit raid struck and took 15 Materials.
  Day 5: NEW TASK: Court the Garrison is now available.
  ```

- With seed 3 no threat forms and the log is empty. On Day 5 the income is 3 Materials.

| Seed | `amount` | Materials before the fourth tick | Materials after | `days_until_due` after | Alert |
|---|---|---|---|---|---|
| 85 | 30 | 41 | 29 | 3 | `true` |
| 85 | 30 | 42 | 30 | 3 | `false` |
| 85 | 40 | 51 | 39 | 3 | `true` |
| 85 | 40 | 52 | 40 | 3 | `false` |
| 3 | 30 | 26 | 29 | 3 | `true` |
| 3 | 30 | 27 | 30 | 3 | `false` |
| 3 | 40 | 36 | 39 | 3 | `true` |
| 3 | 40 | 37 | 40 | 3 | `false` |

Judging before the raid would give `false` for the first and third rows. Judging before the
income would give `true` for the sixth and last rows. In every row `rng.state` is the same
before and after asking.

This test used to lower Materials with an equipment malfunction. That event is retired
(`hub/decisions.md`, Stage C, "The food riots and equipment malfunction random events are
retired"), so a bandit raid takes its place.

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

### Delay and hold

"Fields" below are written as (`is_delayed`, `is_held`), with T for `true` and F for `false`.

**T17 (R11). `delay()`.** For each row, use a new `ImperialTribute`, set `days_until_due` and
call `delay()` once.

| `days_until_due` before | After | Fields after |
|---|---|---|
| 10 | 15 | (T, F) |
| 5 | 10 | (T, F) |
| 4 | 9 | (T, F) |
| 3 | 8 | (T, F) |
| 2 | 7 | (T, F) |
| 1 | 6 | (T, F) |

In every row `amount` is 30 and `failed` is `false`.

**T18 (R12). `hold()`.** On a new `ImperialTribute`, call `hold()`. `days_until_due` is 7,
`amount` 30, `failed` `false` and the fields are (F, T). Then take two new ones with
`days_until_due` 3. Call `hold()` and `delay()` on one, and `delay()` and `hold()` on the
other. Both have `days_until_due` 8, `amount` 30, `failed` `false` and fields (T, T).

**T19 (R4, R5, R7). Paid and missed with the fields set.** For each row, use a new
`ImperialTribute` with `days_until_due` 0, `amount` 40 and the fields shown, and call
`handle(stockpile, 18)`: once with 40 Materials, and once, on another new one, with 39.

| Fields before | `amount` after 40 Materials | `amount` after 39 Materials |
|---|---|---|
| (F, F) | 50 | 40 |
| (T, F) | 50 | 40 |
| (F, T) | 40 | 40 |
| (T, T) | 40 | 40 |

- With 40 Materials it returns the paid line for day 18 and 40. Materials are 0,
  `days_until_due` is 10, `failed` is `false` and the fields are (F, F).
- With 39 Materials it returns the missed line for day 18. Materials are 39, `days_until_due`
  is 0, `failed` is `true` and the fields are as before.

Then take a new `ImperialTribute` and a stockpile with 200 Materials. Call `hold()`, and
`handle` for days 8, 18 and 28. The paid lines name 30, 30 and 40. `amount` is 30, 40 and 50
after them, and Materials are 170, 140 and 100.

**T20 (R10). The alert does not look at the fields.** For each of the fields (F, F), (T, F),
(F, T) and (T, T), and each `days_until_due` of 8, 4, 3 and 2, use a new `ImperialTribute` with
`amount` 30. With 29 Materials the alert is `true` at 3 and `false` at 8, 4 and 2, whatever the
fields are. With 30 Materials it is `false` in every case. Asking changes nothing.

**Calls in whole days.** T21 to T26 use the setup under "Whole-tick tests", with Materials 1000
before each tick unless the test says otherwise. "A delay after Day 8" means
`call_in_tribute_delay()` once the tick that makes it Day 8 has returned, and "a hold" is
`call_in_tribute_hold()`. Before the first call, set `nobles_favours` to the number of calls
that are to be accepted, or as the test says. Every call returns `true` unless the test says
that it is refused. "Refused" means that it returns `false` and that `nobles_favours`, the five
values of `tribute` and the size of `events_log` are as before. `rng.state` is the same before
and after every call. The delay line and the hold line are:

```
Day <day>: A nobles' favour was called in. The tribute is due 5 days later.
Day <day>: A nobles' favour was called in. The next tribute paid will not make the amount grow.
```

**T21 (R4, R9, R11). A delayed tribute is paid on its new day.** For each row, use a new game,
make one delay and tick 42 times in all.

| Delay after | `days_until_due` before the call | After the call | Fields after the call |
|---|---|---|---|
| Day 8 | 10 | 15 | (T, F) |
| Day 14 | 4 | 9 | (T, F) |
| Day 15 | 3 | 8 | (T, F) |
| Day 17 | 1 | 6 | (T, F) |

In every row `days_until_due` goes down by 1 a day from there and is 1 after Day 22, with
`amount` 40. After Day 23 it is 10, `amount` is 50 and the fields are (F, F). After Day 43
it is 10 and `amount` is 70. The tribute lines are the paid line for day 8 and 30, the delay
line for the day of the call, and the paid lines for day 23 and 40, day 33 and 50, and day 43
and 60. Nothing is paid or missed on Day 18. At the end `rng.state` is the same as in a game
with the same seed and no call.

**T22 (R10). The alert after a delay.** As T21, but after each tick set Materials to
`tribute.amount` - 1, then ask `is_low_materials_alert` once, then make the call if it is the
day for it, and ask again after the call. The answer straight after the call is `false` in
every row.

| Delay after | Days after whose tick the alert is `true` |
|---|---|
| Day 8 | 5, 20, 30 and 40 |
| Day 14 | 5, 20, 30 and 40 |
| Day 15 | 5, 15, 20, 30 and 40 |
| Day 17 | 5, 15, 20, 30 and 40 |
| Day 15, with Materials set to `tribute.amount` after the tick of Day 15 only | 5, 20, 30 and 40 |
| Day 15, with Materials set to `tribute.amount` after the tick of Day 20 only | 5, 15, 30 and 40 |

So the alert for the 2nd tribute comes twice only when the delay was called in with 3 days or
fewer left and Materials are short both times.

The tribute lines are those of T21.

**T23 (R4, R7, R12). A held payment and the ones after it.** Tick 37 times, with one hold: in
one game after Day 8, in another after Day 17. After the call `days_until_due` and `amount`
are as before it, 10 and 40 in the first game and 1 and 40 in the second, and the fields are
(F, T). In both games:

| After Day | Paid that day | `days_until_due` | `amount` | Fields |
|---|---|---|---|---|
| 18 | 40 | 10 | 40 | (F, F) |
| 28 | 40 | 10 | 50 | (F, F) |
| 38 | 50 | 10 | 60 | (F, F) |

The tribute lines are the paid line for day 8 and 30, the hold line, and the three paid lines
of the table. Do the first game again with Materials set to `tribute.amount` - 1 after each
tick: the alert is `true` after Days 5, 15, 25 and 35.

**T24 (R11, R12). Hold and delay together.** Tick 42 times.

| Calls | After the last call: `days_until_due` | Fields |
|---|---|---|
| after Day 8 a hold, then a delay | 15 | (T, T) |
| after Day 8 a delay, then a hold | 15 | (T, T) |
| after Day 15 a delay, after Day 20 a hold | 3 | (T, T) |

In every row `amount` is 40 after the calls and `nobles_favours` is 0. Payments are 40 on Day
23, 40 on Day 33 and 50 on Day 43, and `amount` after them is 40, 50 and 60. After Day 23 the
fields are (F, F). The tribute lines of the first row:

```
Day 8: Imperial tribute of 30 Materials paid.
Day 8: A nobles' favour was called in. The next tribute paid will not make the amount grow.
Day 8: A nobles' favour was called in. The tribute is due 5 days later.
Day 23: Imperial tribute of 40 Materials paid.
Day 33: Imperial tribute of 40 Materials paid.
Day 43: Imperial tribute of 50 Materials paid.
```

In the second row the second and third lines change places. In the third row they are the delay
line for day 15 and the hold line for day 20.

**T25 (R11, R12). Twice in a row.** Use a new game for each part, with `nobles_favours` 2. Tick
47 times.

*Two holds.* Call in a hold after Day 8, and at once another, which is refused. Call in a hold
after Day 18, which is accepted. The tribute lines:

```
Day 8: Imperial tribute of 30 Materials paid.
Day 8: A nobles' favour was called in. The next tribute paid will not make the amount grow.
Day 18: Imperial tribute of 40 Materials paid.
Day 18: A nobles' favour was called in. The next tribute paid will not make the amount grow.
Day 28: Imperial tribute of 40 Materials paid.
Day 38: Imperial tribute of 40 Materials paid.
Day 48: Imperial tribute of 50 Materials paid.
```

`amount` is 40 after Days 8, 18 and 28, 50 after Day 38 and 60 after Day 48.

*Two delays.* Call in a delay after Day 8, and at once another, which is refused. A delay after
Day 22 is refused too, with 1 day left. A delay after Day 23 is accepted: `days_until_due` goes
from 10 to 15. The tribute lines:

```
Day 8: Imperial tribute of 30 Materials paid.
Day 8: A nobles' favour was called in. The tribute is due 5 days later.
Day 23: Imperial tribute of 40 Materials paid.
Day 23: A nobles' favour was called in. The tribute is due 5 days later.
Day 38: Imperial tribute of 50 Materials paid.
Day 48: Imperial tribute of 60 Materials paid.
```

In both parts `nobles_favours` is 1 after each refusal and 0 at the end.

**T26 (R5). A delayed or held tribute missed.** Tick 30 times, with Materials 1000 before each
tick until "Materials 0 from", and 0 before the tick that makes it that day and every later one.

| Calls | Materials 0 from | Missed on | Fields at the end |
|---|---|---|---|
| after Day 15 a delay, then a hold | Day 9 | Day 23 | (T, T) |
| after Day 8 a delay | Day 23 | Day 23 | (T, F) |
| after Day 8 a hold | Day 18 | Day 18 | (F, T) |

In every row the day stays at the day of the miss, `days_until_due` is 0, `amount` is 40,
`failed` is `true` and `game_over_cause()` is `TRIBUTE`. The tribute lines are the paid line for
day 8 and 30, the lines of the calls in order, and the missed line, which is the last line in the
log.

In the first row nothing is missed on Day 18. The alert, asked after each tick and before the
calls, is `true` after Days 15 and 20 only. Start that row with `nobles_favours` 3: after
Day 23 a delay and a hold are both refused and 1 favour is left.

**T27 (R4; `favours.md`, F2). `Court the Noble Houses` arrives once.** Tick 17 times with nobody
assigned and no calls. For every seed,
`Day 8: NEW TASK: Court the Noble Houses is now available.` is the line straight after the paid
line for day 8 and 30, and no other line in the log contains `Court the Noble Houses`. The paid line for day 18 and 40 is in the log too, and
`tasks` holds one task with the id `nobles`. With seed 176 the whole log is:

```
Day 3: Asteroid mining yields extra minerals!
Day 5: THREAT: A small outland bandit raid is forming. It strikes in 3 days.
Day 5: NEW TASK: Informant Network is now available.
Day 8: The small outland bandit raid struck and took 15 Materials.
Day 8: NEW TASK: Court the Garrison is now available.
Day 8: Imperial tribute of 30 Materials paid.
Day 8: NEW TASK: Court the Noble Houses is now available.
Day 8: Merchant convoy arrives with trade opportunities.
Day 11: Asteroid mining yields extra minerals!
Day 18: Imperial tribute of 40 Materials paid.
```

`tasks` is then `quota`, `harvest`, `audit`, `informants`, `garrison`, `nobles`, Materials are 962
and the next `rng.randi_range(1, 1000)` returns 805.

Do it again with Materials 0 before each tick. For every seed the last line is the missed line
for day 8, and `has_task("nobles")` is `false`.

**T28 (R3). Starving with a delayed and held tribute due.** As the first row of T15, but set
`is_delayed` and `is_held` to `true` before the tick. After it `days_until_due` is 0,
`amount` is 30, `failed` is `false`, the fields are (T, T), `game_over_cause()` is `FAMINE` and there are no tribute lines.

## Existing tests that must change

In `tests/test_imperial_tribute.gd`:

| Method or constant | What changes |
|---|---|
| `test_t14_judged_when_the_tick_is_complete` | The only one that breaks. The log for seed 85 gains the two arrival lines of T14 above. Every number stays |
| `test_t1_starting_values` | Still passes. Gains `TRIBUTE_DELAY_DAYS` and the two new fields |

The other methods pass unchanged: T2 to T6 and T12 run no whole day, and T8 to T11, T13, T15
and T16 keep every expected value, because they look only at tribute lines or at the last line.
The list came from running every existing test against the throwaway copy. With only the new log
put into T14, every test in the file passes there.

## Open questions

Each has a default, so none of them blocks the builder.

1. **Does the amount ever stop growing?** `hub/decisions.md` names no limit. Default:
   no. It grows by 10 with every payment that is not held.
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
   to 3 is complete, so that day's income and any raid count.
7. **Should the alert appear on the day the city starves?** `is_low_materials_alert`
   does not know that the game is over. Default: it stays that way, and the screen
   decides whether to show the alert (`main-screen.md`).
8. **What if `handle` is called again after a miss?** Only a test can do this.
   Default: it works as usual and `failed` stays `true`.
9. **Does the alert after a delay depend on the first one?** The owner has decided that the
   alert is given again after a delay if Materials are still below the amount due. They have not
   said what happens if Materials were enough the first time. Default: it makes no difference.
   The alert is given whenever the countdown reaches 3 with too few Materials, so a player who
   falls short only after the delay is alerted too.
10. **From which day does the next countdown run after a delay?** Default: 10 days from the day
    of payment, as always. Every later tribute therefore comes 5 days later too.
11. **Is the growth that a hold left out made up later?** Default: no. The amount goes on from
    where it was held.
12. **Can one tribute be both delayed and held?** Default: yes, for two favours, in either order.
13. **What are the two new methods called, and do they check anything?** Default: `delay` and
    `hold`, and they check nothing. `GameState` does.
14. **Does a miss clear a delay or a hold?** Default: no. The game is over, so it makes no
    difference in play.
15. **Is `alert_passed` kept?** It was planned to stop a second alert, which the owner now wants.
    Default: no. The field, and the step of a delay that sets it, are left out.
