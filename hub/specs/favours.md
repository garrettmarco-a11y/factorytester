# Favours and informants

Three Intelligence tasks appear as the game goes on. One gives earlier warning of
threats. The other two win favours from the garrison and the noble houses, which the
player banks and calls in when they choose.

**Authority.** These are new rules, not ports; nothing here comes from `reference/`.
"Decisions" below means "Stage D" in `hub/decisions.md`, followed by the entry's name.
"Roadmap" means the acceptance lines under "Stage D" in `hub/roadmap.md`, followed by
the line's first words. A rule marked "default" is this stage's working choice and is
listed under "Open questions".

This spec owns when the three tasks appear, what finishing one gives, the bank, calling
favours in, the log lines of all of these, and the nine Stage D constants. Related specs:

- `tasks.md`: assigning to these tasks, sharing and working them, and the work freeze.
- `threats.md`: how a threat forms, counts down, strikes and ends.
- `imperial-tribute.md`: the countdown, the payment and the low Materials alert.
- `daily-tick.md`: the order of a day, game over, and the 200-game check.
- `main-screen.md`: the status panel and the buttons.

## What the player sees

- A new game shows only the Stage C tasks. (Decisions, "Complexity deepens as the game
  goes on")
- When the first threat forms, `Informant Network` appears at the end of the task list.
  When the first threat is over, `Court the Garrison` does. When the first tribute is
  paid, `Court the Noble Houses` does. Each arrival writes a log line. (Roadmap, "A new
  game shows only")
- All three use Intelligence dice, take any number of subordinates, and go back to 0%
  when they are finished. (Decisions, "Diplomacy uses Intelligence dice"; Roadmap, "All
  three are Intelligence tasks")
- Finishing `Informant Network` makes informants active for 15 days. A threat that forms
  in that time is announced 3 days earlier. (Decisions, "Informants give earlier warning
  of threats")
- Finishing one of the other two banks a favour, up to 2 from each faction. Each nobles'
  favour takes more work than the last. (Decisions, "Favours, not standing" and "The
  nobles' favour has two uses")
- A soldiers' favour sends the garrison against the current threat. A nobles' favour
  delays the tribute by 5 days, or keeps the next demand from growing. The effect is
  immediate, also while the clock is paused, and writes a log line. (Decisions, "The
  soldiers' favour" and "The nobles' favour has two uses"; Roadmap, "The status panel
  shows the banked favours")

## Names

### Balance

`Balance` (`scripts/sim/balance.gd`) gains exactly these nine constants. (Decisions, "The
numbers"; Roadmap, "Every number above")

| Constant | Value | Meaning |
|---|---|---|
| `INFORMANT_PROGRESS` | 10 | Progress needed to finish `Informant Network` |
| `INFORMANT_DAYS` | 15 | Days informants are active, counting the day the task is finished |
| `INFORMANT_WARNING_DAYS` | 3 | Days added to the warning of a threat that forms while they are active |
| `GARRISON_PROGRESS` | 15 | Progress needed to finish `Court the Garrison` |
| `GARRISON_RESPONSE` | 12 | Progress a soldiers' favour adds to the response task |
| `NOBLES_PROGRESS` | 20 | Progress needed to finish `Court the Noble Houses` the first time |
| `NOBLES_PROGRESS_GROWTH` | 10 | Added to that each time it is finished |
| `FAVOUR_LIMIT` | 2 | The most favours of one faction that can be banked |
| `TRIBUTE_DELAY_DAYS` | 5 | Days a delay adds to the tribute countdown |

No other script in `scripts/` repeats one of these numbers with its meaning here, in code
or in a comment. The numbers in the log lines come from the constants too.

### GameState

| Member | Meaning |
|---|---|
| `informant_days: int` | Days informants stay active, today included. 0 in a new game. They are active while it is above 0 |
| `soldiers_favours: int` | Soldiers' favours banked. 0 in a new game |
| `nobles_favours: int` | Nobles' favours banked. 0 in a new game |
| `has_task(id: String) -> bool` | Whether a task with this id is in `tasks` |
| `can_call_in_garrison() -> bool`, `call_in_garrison() -> bool` | F6 |
| `can_call_in_tribute_delay() -> bool`, `call_in_tribute_delay() -> bool` | F7 |
| `can_call_in_tribute_hold() -> bool`, `call_in_tribute_hold() -> bool` | F8 |

### SimTask

`SimTask` gains `enum Grant { NONE, INFORMANTS, SOLDIERS_FAVOUR, NOBLES_FAVOUR }` and the
field `grant`, default `NONE`. It is a new last parameter of the constructor and of
`GameState.add_task`. A task whose `grant` is not `NONE` is a **granting task**. It
repeats and is shared like a paying task, but has no payout and is not paying. `tasks.md`
owns the kinds of task.

### ImperialTribute

Two new fields, both `false` in a new game. `imperial-tribute.md` owns what a payment does with
them, and the two new methods that set them, `delay()` (R11) and `hold()` (R12).

| Field | Meaning |
|---|---|
| `is_delayed` | This tribute has been delayed, so it cannot be delayed again |
| `is_held` | The next payment will not make the amount grow |

## Rules

### F1. The three tasks

(Decisions, "Diplomacy uses Intelligence dice" and "Two factions to start"; Roadmap, "All
three are Intelligence tasks", "Finishing `Informant Network`" and "Finishing `Court the
Garrison`"; the descriptions are defaults, open question 1)

| `id` | `name` | `required_progress` | `grant` | `description` |
|---|---|---|---|---|
| `informants` | Informant Network | `INFORMANT_PROGRESS` | `INFORMANTS` | Build a web of informants who warn of threats sooner |
| `garrison` | Court the Garrison | `GARRISON_PROGRESS` | `SOLDIERS_FAVOUR` | Win a favour from the soldiers of the garrison |
| `nobles` | Court the Noble Houses | `NOBLES_PROGRESS` | `NOBLES_FAVOUR` | Win a favour from the noble houses |

All three have the area `INTELLIGENCE`, no duration (-1), no payout (-1 and 0) and
`is_response` `false`. The descriptions have no full stop.

### F2. Arrival

(Decisions, "Complexity deepens as the game goes on"; Roadmap, "A new game shows only")

An arriving task is added at the end of `tasks` with `add_task`, with progress 0 and nobody
on it, and then its line (F9) is logged. If `has_task` is already `true` for its id,
nothing happens: no second task and no line. No other flag is stored. A granting task never
leaves `tasks`, so in play each one arrives once.

| Task | Arrives when | Exact moment |
|---|---|---|
| `informants` | a threat forms | in the threat step, after the forming line and after the response task is added |
| `garrison` | a threat is over: averted, put down, or a raid that struck | see below |
| `nobles` | a tribute is paid | straight after the paid line |

**The moment `garrison` arrives.** (Default, open question 4)

- **The response task was finished by task work:** once every task has been worked and the
  finished tasks have been removed. Its line therefore comes after the lines of tasks
  further down the list, and before the threat step.
- **A raid struck:** in the threat step, after the strike line and after the response task
  is removed.
- **A soldiers' favour ended the threat:** at once, after the averted or put-down line and
  after the response task is removed. In play the favour can only have come from this task,
  so it is already there. Only a test that sets `soldiers_favours` itself can see this.

A riot that breaks out is not over, so nothing arrives. A missed tribute brings nothing.
Arrivals make no draws.

### F3. Informants

(Decisions, "Informants give earlier warning of threats"; Roadmap, "Finishing `Informant
Network`")

- Finishing the task sets `informant_days` to `INFORMANT_DAYS`. It is set, not added to,
  whatever it was before.
- `informant_days` goes down by 1 at the start of each day, if it is above 0. That is
  before task work.
- When a threat forms, `GameState` passes `informant_days > 0` to
  `Threat.form(rng, hungry, informants_active)`. If it is `true`, `days_left` is
  `INFORMANT_WARNING_DAYS` higher: 6 for a small threat and 7 for a large one. The draws,
  the kind and the size are the same either way.
- Informants therefore cover the threat step of the day the task is finished and of the 14
  days after it. (Default for which day is the first, open question 3)

  | Finished on Day 2 | Day 2 | Day 3 | ... | Day 16 | Day 17 |
  |---|---|---|---|---|---|
  | `informant_days` after the tick | 15 | 14 | ... | 1 | 0 |
  | A small threat forming that day strikes in | 6 days | 6 days | ... | 6 days | 3 days |

- A threat that has already been announced does not get more days. One that was announced
  with them keeps them after the informants run out. (Default, open question 3)
- Nothing is logged when informants run out. (Default, open question 2)

### F4. Banking a favour

(Decisions, "Favours, not standing"; Roadmap, "Finishing `Court the Garrison`")

- Finishing `Court the Garrison` adds 1 to `soldiers_favours`. Finishing `Court the Noble
  Houses` adds 1 to `nobles_favours`.
- As with every granting task, all its workers are freed, its progress goes back to 0, it
  stays in its place in `tasks`, and one line is logged (F9). It is not added to
  `completed_tasks`. `tasks.md` owns how the work itself is done.
- While a faction's favours are at `FAVOUR_LIMIT`, its task refuses every assignment, by
  anyone. The other faction's task is not affected. Once a favour is called in, the task
  accepts again, at once. `tasks.md` owns the place of this check among the others.
- The bank cannot go past the limit. A task finishes at most once a day and that frees
  everyone on it, so nobody can be at work on it while the bank is full. No rule is needed
  for finishing with a full bank.
- Favours do not expire. (Decisions, "Favours do not expire")
- A work freeze does not stop any of the three tasks. (Decisions, "A work freeze does not stop
  Intelligence tasks")

### F5. The rising price of a nobles' favour

Each time `Court the Noble Houses` is finished, its own `required_progress` goes up by
`NOBLES_PROGRESS_GROWTH`: 20, 30, 40, 50 and so on, with no upper limit. Calling a favour in
does not bring it down. `Informant Network` and `Court the Garrison` keep their price.
(Decisions, "The nobles' favour has two uses"; Roadmap, "Finishing `Court the Garrison`")

The task's line is logged after the favour is banked. It does not name the new price.

### F6. Calling in the garrison

(Decisions, "The soldiers' favour"; Roadmap, "A soldiers' favour can be called in")

**Rules for all three calls:**

- They happen between ticks. The day does not move on, and the lines carry the current day.
- Each `can_` method changes nothing. If it returns `false`, the call returns `false` and
  changes nothing at all. Otherwise the call returns `true`.
- Each accepted call uses exactly one favour. No call makes a draw.
- There is no limit on calls in one day other than the conditions. (Default, open question 6)

`can_call_in_garrison()` is `true` when all of these are:

1. the game is not over;
2. `soldiers_favours` is above 0;
3. `threat` is not `null`. A riot that has broken out counts.

`call_in_garrison()` then does this, in this order:

1. Takes 1 off `soldiers_favours`.
2. Logs the garrison line (F9). It always says `GARRISON_RESPONSE`, even if less was needed.
3. Adds `GARRISON_RESPONSE` to the response task's `progress`, but no higher than its
   `required_progress`. Anything above is lost. (Default, open question 5)
4. If the task is now complete, the threat ends as it does when the task is worked to the
   end (`threats.md`, H4 and H6): everyone on the task is freed, the completed line and then
   the averted or put-down line are logged, `threat` becomes `null`, and the task leaves
   `tasks`. All of it happens in the call, not in the next tick. It is not added to
   `completed_tasks`.

If the task is not complete, its workers stay on it, `threat` does not change, and a riot
goes on. If it is, the next day's threat step finds no threat and makes the ordinary forming
check.

### F7. Calling in a delay of the tribute

(Decisions, "The nobles' favour has two uses"; Roadmap, "A nobles' favour can be called in")

`can_call_in_tribute_delay()` is `true` when the game is not over, `nobles_favours` is above
0, and `tribute.is_delayed` is `false`.

`call_in_tribute_delay()` then does this, in this order:

1. Takes 1 off `nobles_favours`.
2. Calls `tribute.delay()`, which adds `TRIBUTE_DELAY_DAYS` to `tribute.days_until_due` and sets
   `tribute.is_delayed` to `true` (`imperial-tribute.md`, R11).
3. Logs the delay line (F9).

The amount does not change. The tribute after this one falls due the usual number of days
after this one is paid, so every later tribute moves by the same 5 days. The payment sets
`is_delayed` back to `false` (`imperial-tribute.md`), so the next tribute can be delayed too.

The low Materials alert is judged again when the countdown reaches 3 after the delay, also if it
was already judged, or given, before the call. The call itself does nothing about the alert.
(Decisions, "The low Materials alert is given again after a delay"; Roadmap, "After a tribute is
delayed"; `imperial-tribute.md`, R10)

### F8. Calling in a hold on the demand

(Decisions, "The nobles' favour has two uses"; Roadmap, "A nobles' favour can be called in")

`can_call_in_tribute_hold()` is `true` when the game is not over, `nobles_favours` is above
0, and `tribute.is_held` is `false`.

`call_in_tribute_hold()` then does this, in this order:

1. Takes 1 off `nobles_favours`.
2. Calls `tribute.hold()`, which sets `tribute.is_held` to `true` (`imperial-tribute.md`, R12).
3. Logs the hold line (F9).

The tribute now waiting still costs its full amount. When it is paid, the amount does not
grow, and `is_held` becomes `false` (`imperial-tribute.md`). The payment after that makes it
grow by the usual step.

### F9. Log lines

Each starts `Day <day>: `. The wording is a default (open question 1). That there is a line
is Roadmap, "A new game shows only" and "The status panel shows the banked favours".

| When | Text after `Day <day>: ` |
|---|---|
| A task arrives | `NEW TASK: <task name> is now available.` |
| `informants` finished | `Task 'Informant Network' completed! Informants are active for 15 days.` |
| `garrison` finished | `Task 'Court the Garrison' completed! +1 soldiers' favour.` |
| `nobles` finished | `Task 'Court the Noble Houses' completed! +1 nobles' favour.` |
| Garrison called in | `A soldiers' favour was called in. The garrison made 12 progress on <task name>.` |
| Delay called in | `A nobles' favour was called in. The tribute is due 5 days later.` |
| Hold called in | `A nobles' favour was called in. The next tribute paid will not make the amount grow.` |

- 15, 12 and 5 are `INFORMANT_DAYS`, `GARRISON_RESPONSE` and `TRIBUTE_DELAY_DAYS`. If the
  owner tunes a number of days to 1, the line reads `1 day`. (`hub/decisions.md`, "Grammar")
- `<task name>` in the garrison line is the name of the response task, such as
  `Put Down the Riot`.
- A refused call and a refused assignment log nothing.

## Edge cases

- **`Informant Network` finished while informants are active.** The count goes back to 15.
  Days that were left are lost. (F3)
- **A threat that forms on the day the task is finished,** or on the 14th day after, has the
  extra days. On the 15th day after, it does not. (F3)
- **Informants finished on their last day.** The count goes 1, 0, then 15 within one day, so
  there is no gap. (F3)
- **A nobles' favour earned on the day a tribute is due.** It comes too late for that
  tribute, which is handled later in the same tick. If the tribute is paid, the favour can be
  used on the next one. If it is missed, the game is over and the favour is worth nothing.
  (F4, F7; default, open question 7)
- **A soldiers' favour earned on the strike day.** It comes too late to stop a raid, which
  strikes later in the same tick. A riot has broken out, and can still be put down with it.
  (F4, F6)
- **The garrison falls short.** The response task keeps the progress and its workers, and the
  countdown or the riot goes on. (F6)
- **The garrison brings more than is needed.** The extra is lost, and the line still says 12.
  (F6)
- **Two soldiers' favours on one day.** Both may be called in on the same threat. Together
  they stop a large threat that nobody has worked on. (F6)
- **A riot that has broken out.** The garrison can put it down. The put-down line counts the
  days that had an effect. That day's effect has already happened and is not undone, and
  neither are a freeze or an injury. (F6)
- **The last day before a strike.** The call is in time. (F6)
- **Subordinates on the response task when the garrison finishes it.** They are free at once
  and can be assigned before the next tick. Those on other tasks stay there. (F6)
- **A delay and a hold on the same tribute.** Both are allowed, in either order, for one
  favour each. (F7, F8; default, open question 8)
- **A delay on the last day before the tribute.** The countdown goes from 1 to 6. The alert
  for that tribute was judged 2 days ago, and is judged again 3 days later. (F7;
  `imperial-tribute.md`, R10)
- **A delay with 4 or more days left.** The alert has not had its day yet. It is judged once,
  when the countdown reaches 3 after the delay. (F7; `imperial-tribute.md`, R10)
- **A delay with exactly 3 days left.** The countdown goes from 3 to 8. The alert was judged
  after the tick that brought the countdown to 3, and is judged again 5 days later. It is given
  then if Materials are below the amount, whether or not they were the first time. (F7;
  `imperial-tribute.md`, R10, where the last point is a default)
- **After either kind of game over.** All three calls are refused, whatever is banked, and
  whether or not a threat is open. The banked favours stay as they were. (F6 to F8;
  `daily-tick.md`, G8)

## How to test

Tests go in `tests/test_favours.gd`, a new file. They need no scene. They use only the names
above and those of the related specs.

Every seeded value was produced in Godot 4.8 stable by a throwaway copy of the simulation with
these rules. Expected values are for today's numbers in `Balance`.

**Conventions**

- "Seed N" means setting `seed = N` on the generator.
- Resources are written as (Materials, Biologics, Minerals).
- "Next" is what `rng.randi_range(1, 1000)` returns straight after the last step. It fails if
  a draw was missed or added.
- Logs are complete and exact.
- `response` 0/12 means progress 0 of 12.
- **Every call** in these tests is made like this: note `rng.state`, call the `can_` method,
  then call the method. Both return the same value, and `rng.state` has not moved.
- **"Refused"** means that both return `false` and that nothing has changed: `day`, the three
  new `GameState` fields, all five fields of `tribute`, the resources, `threat` and its
  `days_left` and `riot_days`, the progress, requirement and workers of every task, the size
  of `events_log`, and `rng.state`.

**Standard setup.** Construct a `GameState`. Replace `subordinates` with these three, who have
no need, and empty `tasks`. Set resources to (100, 100, 20) and `tribute.days_until_due` to
100. It is day 1.

| `id` | Name | Each pool |
|---|---|---|
| `agent` | Test Administrator | one D6 |
| `second` | Second Administrator | one D10 |
| `third` | Third Administrator | one D3 |

**"Add `informants`"** (or `garrison`, or `nobles`) means calling `add_task` with the values in
F1. This logs nothing.

**Threat setup**, for a seed:

1. Do the standard setup, set the seed and tick once. It is now day 2, and `tasks` is
   `response`, `informants`.
2. Set resources to (100, 100, 20) and `tribute.days_until_due` to 100, and clear
   `events_log`.

| Seed | Threat | `response` | `days_left` |
|---|---|---|---|
| 63 | small underhive gang raid | 0/12 | 3 |
| 18 | small riot | 0/12 | 3 |
| 2 | large outland bandit raid | 0/24 | 4 |
| 480 | large riot | 0/24 | 4 |

"A riot on its *n*th day" means also setting `threat.days_left` to 0 and `threat.riot_days` to
*n*.

The test then makes its own changes and assignments, and sets its own seed last.

### Values and arrival

**T1 (constants).** The nine constants have the values in the table.

**T2 (Names, F2). A new game.** In a new `GameState`: `informant_days`, `soldiers_favours` and
`nobles_favours` are 0; `tribute.is_delayed` and `is_held` are `false`; `tasks`
is `quota`, `harvest`, `audit`, each with `grant` `NONE`; `has_task("quota")` is `true`, and
`has_task` is `false` for `informants`, `garrison`, `nobles` and `""`. All three calls are
refused.

**T3 (F1, F2). `informants` arrives, once.** Standard setup. Set the seed and tick once.

| Seed | `tasks` | Resources | Next |
|---|---|---|---|
| 63 | `response` 0/12, `informants` 0/10 | (102, 97, 20) | 588 |
| 2 | `response` 0/24, `informants` 0/10 | (102, 98, 20) | 781 |

The log for seed 63:

```
Day 2: THREAT: A small underhive gang raid is forming. It strikes in 3 days.
Day 2: NEW TASK: Informant Network is now available.
```

For seed 2 the first line is
`Day 2: THREAT: A large outland bandit raid is forming. It strikes in 4 days.` The new task has
every value in F1, and nobody is on it.

Do seed 63 again, but add `informants` before the tick. The log is only the forming line,
`tasks` is `informants`, `response`, and Next is still 588.

**T4 (F1, F2). `garrison` arrives after task work.** Threat setup, seed 63. Set `response` to
progress 11. Assign `agent` to `response` and `second` to `informants`. Set seed 1 and tick
once. The log:

```
Day 3: Test Administrator made 4 progress on Stop the Gang Raid
Day 3: Task 'Stop the Gang Raid' completed!
Day 3: The small underhive gang raid was averted.
Day 3: Second Administrator made 9 progress on Informant Network
Day 3: NEW TASK: Court the Garrison is now available.
```

`tasks` is `informants` 9/10 with `second` on it, then `garrison` 0/15 with nobody. The new task
has every value in F1. Resources are (102, 97, 20) and Next is 588.

**T5 (F2). `garrison` arrives after a riot, after a raid, and once.** Threat setup with the seed
shown. Make the changes, set seed 1 and tick once. In every row `threat` is `null`, `tasks` is
`informants` 0/10, `garrison` 0/15, and everyone is free.

| Setup | Changes | Resources | Next |
|---|---|---|---|
| 18 | a riot on its 2nd day; `response` at 11; `agent` on it | (101, 98, 21) | 52 |
| 63 | `days_left` 1; `agent` on `response` | (101, 83, 21) | 926 |
| 63 | `days_left` 1; `garrison` added; nobody assigned | (101, 82, 21) | 730 |

The three logs:

```
Day 3: Test Administrator made 4 progress on Put Down the Riot
Day 3: Task 'Put Down the Riot' completed!
Day 3: The small riot was put down after 2 days.
Day 3: NEW TASK: Court the Garrison is now available.
```

```
Day 3: Test Administrator made 4 progress on Stop the Gang Raid
Day 3: The small underhive gang raid struck and took 15 Biologics.
Day 3: NEW TASK: Court the Garrison is now available.
```

```
Day 3: The small underhive gang raid struck and took 15 Biologics.
```

**T6 (F2). A riot that breaks out is not over.** Threat setup, seed 18. Set `days_left` to 1, set
seed 22 and tick once. `tasks` is `response`, `informants`. Resources are (101, 91, 20) and Next
is 438. The log:

```
Day 3: The small riot has broken out.
Day 3: The riot destroyed 6 Biologics.
```

**T7 (F2). Over, and a new threat the same day.** Threat setup, seed 63. Set `days_left` to 2 and
`response` to progress 11, and assign `agent` to it. Set seed 215 and tick once. `tasks` is
`informants` 0/10, `garrison` 0/15, `response` 0/24. Resources are (101, 98, 22) and Next is 519.
The log:

```
Day 3: Test Administrator made 2 progress on Stop the Gang Raid
Day 3: Task 'Stop the Gang Raid' completed!
Day 3: The small underhive gang raid was averted.
Day 3: NEW TASK: Court the Garrison is now available.
Day 3: THREAT: A large outland bandit raid is forming. It strikes in 4 days.
```

**T8 (F1, F2). `nobles` arrives when a tribute is paid, once.** Standard setup. Set
`tribute.days_until_due` to 1 and Materials as shown, set seed 1 and tick once.

| Materials | `nobles` added before | `tasks` | Resources | Next | Log |
|---|---|---|---|---|---|
| 100 | no | `nobles` 0/20 | (71, 97, 21) | 130 | the paid line, the arrival line |
| 100 | yes | `nobles` 0/20 | (71, 97, 21) | 130 | the paid line |
| 5 | no | empty | (6, 97, 21) | 730 | the missed line |

```
Day 2: Imperial tribute of 30 Materials paid.
Day 2: NEW TASK: Court the Noble Houses is now available.
```

The missed line is `Day 2: WARNING: Failed to pay Imperial tribute! Consequences incoming...`.
In the first row the new task has every value in F1.

**T9 (F2). All three in a real game.** Set seed 17 on a generator, construct a `GameState` with
it, and tick 7 times with nobody assigned. `tasks` is `quota`, `harvest`, `audit`, `informants`,
`garrison`, `nobles`, all at progress 0. Resources are (35, 0, 29) and Next is 172. The log:

```
Day 5: THREAT: A small underhive gang raid is forming. It strikes in 3 days.
Day 5: NEW TASK: Informant Network is now available.
Day 8: The small underhive gang raid struck and took 13 Biologics.
Day 8: NEW TASK: Court the Garrison is now available.
Day 8: Imperial tribute of 30 Materials paid.
Day 8: NEW TASK: Court the Noble Houses is now available.
```

### Informants

**T10 (F3). Finished by two workers.** Standard setup. Add `informants` and set its progress to
7. Assign `agent`, then `second`. Set seed 3 and tick once. `informant_days` is 15, the task is at
0/10 with nobody on it, both workers are free, and `completed_tasks` is empty. Resources are
(101, 98, 22) and Next is 377. The log:

```
Day 2: Test Administrator made 1 progress on Informant Network
Day 2: Second Administrator made 9 progress on Informant Network
Day 2: Task 'Informant Network' completed! Informants are active for 15 days.
```

**T11 (F3). Set, not added to.** Standard setup. Add `informants` at progress 9 and assign
`agent`. Set `informant_days` to 0, 1 and 8 in turn, each on a new state. Set seed 1 and tick
once. In all three, `informant_days` is 15, resources are (101, 98, 21) and Next is 52. The log:

```
Day 2: Test Administrator made 4 progress on Informant Network
Day 2: Task 'Informant Network' completed! Informants are active for 15 days.
```

**T12 (F3). The first and last covered day, and the day after.** Standard setup. Add `informants`
at progress 9 and assign `agent`. Set the seed, then tick until the day shown. After each tick
`informant_days` is 15 on Day 2, one less each day after, and 0 on Day 17.

| Seed | Forms on | `agent`'s roll | Threat | `days_left` | `informant_days` | Resources | Next |
|---|---|---|---|---|---|---|---|
| 12 | Day 2 | 6 | small riot | 6 | 15 | (103, 98, 22) | 375 |
| 29 | Day 2 | 2 | large riot | 7 | 15 | (101, 97, 20) | 778 |
| 169 | Day 16 | 4 | small riot | 6 | 1 | (127, 61, 36) | 161 |
| 2087 | Day 16 | 5 | large riot | 7 | 1 | (128, 61, 33) | 445 |
| 343 | Day 17 | 5 | small riot | 3 | 0 | (135, 60, 33) | 38 |
| 1856 | Day 17 | 5 | large riot | 4 | 0 | (132, 60, 37) | 806 |

Each log is three lines: `Day 2: Test Administrator made <roll> progress on Informant Network`,
the completed line of T11, and the forming line, for example
`Day 16: THREAT: A small riot is forming. It strikes in 6 days.`

**T13 (F3). The count as the day starts.** Standard setup. Add `informants` with nobody on it. Set
`informant_days` as shown, set the seed and tick once. Next is 588 for seed 63 and 781 for seed 2
in every row, as in T3.

| `informant_days` before | After | `days_left`, seed 63 | `days_left`, seed 2 |
|---|---|---|---|
| 3 | 2 | 6 | 7 |
| 2 | 1 | 6 | 7 |
| 1 | 0 | 3 | 4 |
| 0 | 0 | 3 | 4 |

The log is the forming line only, with the number of days in the table.

**T14 (F3). From the announcement to the strike.** Standard setup. Add `informants` at progress 9
and assign `agent`. Set seed 115 and tick 7 times. `days_left` after Days 2 to 7 is 6, 5, 4, 3, 2
and 1. After Day 8 `informant_days` is 9, resources are (103, 83, 28) and Next is 488. The log:

```
Day 2: Test Administrator made 6 progress on Informant Network
Day 2: Task 'Informant Network' completed! Informants are active for 15 days.
Day 2: THREAT: A small outland bandit raid is forming. It strikes in 6 days.
Day 8: The small outland bandit raid struck and took 15 Materials.
Day 8: NEW TASK: Court the Garrison is now available.
```

**T15 (F3). A threat already announced.** Threat setup, seed 63. Set `informants` to progress 9
and assign `agent` to it. Set seed 1 and tick once. `days_left` is 2, not 5, and `informant_days`
is 15. Resources are (101, 98, 21) and Next is 926. The log is that of T11, with `Day 3`.

**T16 (F3). The draws do not change.** For each seed from 1 to 10000, and for `hungry` `false` and
`true`, call `Threat.form(rng, hungry)` and `Threat.form(rng, hungry, true)`, each on a new
generator with that seed. The two generators' `state` values are equal. Either both results are
`null`, or they have the same kind and size, `riot_days` 0, and the second has `days_left` 3
higher. Over all 20000 pairs, 3160 are not `null`.

### Banking

**T17 (F4). Earned from 0 by three workers.** Standard setup. Add `garrison`. Assign `second`,
`agent` and `third`, in that order. Set seed 3 and tick twice. `soldiers_favours` is 1 and
`nobles_favours` 0. The task is at 0/15 with nobody on it, and all three are free.
`completed_tasks` is empty. Resources are (102, 96, 22) and Next is 922. The log:

```
Day 2: Second Administrator made 5 progress on Court the Garrison
Day 2: Test Administrator made 1 progress on Court the Garrison
Day 2: Third Administrator made 1 progress on Court the Garrison
Day 3: Second Administrator made 6 progress on Court the Garrison
Day 3: Test Administrator made 5 progress on Court the Garrison
Day 3: Task 'Court the Garrison' completed! +1 soldiers' favour.
```

**T18 (F4). Both limits.** Do this for `garrison` and again for `nobles`. Standard setup. Add
`garrison`, then `nobles`. Set seed 1. Then, twice: set the task's progress to 1 below what it
needs, assign `agent` to it, and tick once.

- `agent` rolls 4 both times. The faction's favours are 1 and then 2; the other's stay 0.
- `required_progress` of `garrison` is still 15. That of `nobles` is 30 and then 40.
- Resources are (104, 96, 22) and Next is 459.

For `garrison` the log is as follows. For `nobles` the task name is `Court the Noble Houses` and
the last word but one is `nobles'`.

```
Day 2: Test Administrator made 4 progress on Court the Garrison
Day 2: Task 'Court the Garrison' completed! +1 soldiers' favour.
Day 3: Test Administrator made 4 progress on Court the Garrison
Day 3: Task 'Court the Garrison' completed! +1 soldiers' favour.
```

Now assigning `agent`, `second` or `third` to the full faction's task returns `false` and changes
nothing. Assigning `third` to the other faction's task returns `true`. Set the full faction's
favours to 1: assigning `agent` to its task returns `true`.

**T19 (F5). Four nobles' favours in a row.** Standard setup. Add `nobles` and set seed 1. Four
times: set its progress to 1 below what it needs, assign `agent`, which returns `true`, and tick
once. After the second tick, call in a hold. After the third, call in a delay.

| After the tick on | `required_progress` | `nobles_favours` | After the call |
|---|---|---|---|
| Day 2 | 30 | 1 | no call |
| Day 3 | 40 | 2 | 1 |
| Day 4 | 50 | 2 | 1 |
| Day 5 | 60 | 2 | no call |

A call does not change `required_progress`. At the end `days_until_due` is 101, `is_delayed` and
`is_held` are `true`, resources are (108, 90, 24) and Next is 233. The
log:

```
Day 2: Test Administrator made 4 progress on Court the Noble Houses
Day 2: Task 'Court the Noble Houses' completed! +1 nobles' favour.
Day 3: Test Administrator made 4 progress on Court the Noble Houses
Day 3: Task 'Court the Noble Houses' completed! +1 nobles' favour.
Day 3: A nobles' favour was called in. The next tribute paid will not make the amount grow.
Day 4: Test Administrator made 1 progress on Court the Noble Houses
Day 4: Task 'Court the Noble Houses' completed! +1 nobles' favour.
Day 4: A nobles' favour was called in. The tribute is due 5 days later.
Day 5: Test Administrator made 1 progress on Court the Noble Houses
Day 5: Task 'Court the Noble Houses' completed! +1 nobles' favour.
```

**T20 (F4). A freeze.** Standard setup. Add `forge`, "Forge", Logistics, required 100, paying 5
Materials; then add `informants` and `garrison`. Set `frozen_days` to 1. Assign `agent` to
`forge`, `second` to `garrison` and `third` to `informants`. Set seed 1 and tick once. `forge` is
at 0, `informants` at 1 and `garrison` at 9, each with its worker. `frozen_days` is 0. Resources
are (102, 97, 20) and Next is 588. The log:

```
Day 2: Third Administrator made 1 progress on Informant Network
Day 2: Second Administrator made 9 progress on Court the Garrison
```

### Calling in the garrison

**T21 (F6). Short, exact and too much, before and during a riot.** Threat setup with the seed
shown. Add `garrison`, set `soldiers_favours` to 2 and `response` to the progress shown. Where a
riot day is given, make it a riot on that day. Call in the garrison: it returns `true`.

| Setup | Riot day | Progress before | `response` after | Last line |
|---|---|---|---|---|
| 63 | | 0/12 | gone | `Day 2: The small underhive gang raid was averted.` |
| 63 | | 1/12 | gone | the same |
| 2 | | 11/24 | 23/24 | the garrison line |
| 2 | | 12/24 | gone | `Day 2: The large outland bandit raid was averted.` |
| 2 | | 13/24 | gone | the same |
| 18 | | 0/12 | gone | `Day 2: The small riot was averted.` |
| 18 | 1 | 0/12 | gone | `Day 2: The small riot was put down after 1 day.` |
| 18 | 3 | 0/12 | gone | `Day 2: The small riot was put down after 3 days.` |
| 480 | 2 | 11/24 | 23/24 | the garrison line |
| 480 | 2 | 20/24 | gone | `Day 2: The large riot was put down after 2 days.` |

In every row `soldiers_favours` is 1, `day` is 2, resources are (100, 100, 20) and
`completed_tasks` is empty.

- **Gone:** `threat` is `null` and `tasks` is `informants` 0/10, `garrison` 0/15. The log is three
  lines. For the first row:

  ```
  Day 2: A soldiers' favour was called in. The garrison made 12 progress on Stop the Gang Raid.
  Day 2: Task 'Stop the Gang Raid' completed!
  Day 2: The small underhive gang raid was averted.
  ```

- **Short:** `threat` is the same object with the same `days_left` and `riot_days`, `response` is
  still first in `tasks`, and the log is one line, for example
  `Day 2: A soldiers' favour was called in. The garrison made 12 progress on Stop the Bandit Raid.`

**T22 (F6). Two on one day.** Threat setup, seed 2. Add `garrison` and set `soldiers_favours` to 2.
Call in the garrison twice. Both return `true`. After the first, `response` is at 12/24. After the
second, `threat` is `null` and `soldiers_favours` is 0. The log:

```
Day 2: A soldiers' favour was called in. The garrison made 12 progress on Stop the Bandit Raid.
Day 2: A soldiers' favour was called in. The garrison made 12 progress on Stop the Bandit Raid.
Day 2: Task 'Stop the Bandit Raid' completed!
Day 2: The large outland bandit raid was averted.
```

**T23 (F6). With subordinates on the response task.** Threat setup with the seed shown. Add
`garrison` and set `soldiers_favours` to 1. Assign `second` and then `agent` to `response`, and
`third` to `informants`. Set seed 1, call in the garrison, then tick once.

*Seed 63, finished.* After the call `agent` and `second` have `current_task` `""`, and `third` is
still on `informants`. After the tick, resources are (101, 98, 21) and Next is 52. The log is the
three lines of T21's first row, then
`Day 3: Third Administrator made 1 progress on Informant Network`.

*Seed 2, short.* After the call `response` is at 12/24 with `second`, `agent` on it, in that order.
After the tick it is at 21/24 with the same two, `days_left` is 3, resources are (102, 98, 22) and
Next is 52. The log:

```
Day 2: A soldiers' favour was called in. The garrison made 12 progress on Stop the Bandit Raid.
Day 3: Second Administrator made 8 progress on Stop the Bandit Raid
Day 3: Test Administrator made 1 progress on Stop the Bandit Raid
Day 3: Third Administrator made 2 progress on Informant Network
```

**T24 (F6). The day after.** Threat setup, seed 63. Add `garrison`, set `soldiers_favours` to 1 and
`days_left` to 1. Set the seed, call in the garrison and tick once. The log starts with the three
lines of T21's first row.

| Seed | More lines | `threat` | Resources | Next |
|---|---|---|---|---|
| 1 | none: no strike | `null` | (101, 97, 21) | 130 |
| 2 | `Day 3: THREAT: A large outland bandit raid is forming. It strikes in 4 days.` | the new one | (102, 98, 20) | 781 |

**T25 (F6). A riot that goes on, then ends.** Threat setup, seed 480, a riot on its 1st day. Add
`garrison` and set `soldiers_favours` to 2. Set seed 22. Call in the garrison, tick, call it in
again, and tick again.

| After | `response` | `riot_days` | `soldiers_favours` | Resources | Next |
|---|---|---|---|---|---|
| the first tick | 12/24 | 2 | 1 | (101, 85, 20) | 438 |
| the second call | gone | `threat` is `null` | 0 | (101, 85, 20) | 438 |
| the second tick | gone | `threat` is `null` | 0 | (103, 83, 21) | 925 |

The log:

```
Day 2: A soldiers' favour was called in. The garrison made 12 progress on Put Down the Riot.
Day 3: The riot destroyed 12 Biologics.
Day 3: A soldiers' favour was called in. The garrison made 12 progress on Put Down the Riot.
Day 3: Task 'Put Down the Riot' completed!
Day 3: The large riot was put down after 2 days.
```

**T26 (F2, F6). Without `garrison` in the list.** Only a test can do this. Threat setup, seed 63.
Set `soldiers_favours` to 1 and call in the garrison. `tasks` is `informants` 0/10, `garrison` 0/15.
The log is the three lines of T21's first row, then
`Day 2: NEW TASK: Court the Garrison is now available.`

**T27 (F4, F6). A favour earned on the strike day.** Threat setup, seed 63. Add `garrison` at
progress 14 and assign `agent` to it. Set `days_left` to 1. Set seed 1 and tick once.
`soldiers_favours` is 1 and `threat` is `null`. Resources are (101, 83, 21) and Next is 926. Calling
in the garrison is refused. The log:

```
Day 3: Test Administrator made 4 progress on Court the Garrison
Day 3: Task 'Court the Garrison' completed! +1 soldiers' favour.
Day 3: The small underhive gang raid struck and took 15 Biologics.
```

**T28 (F6). Refused.** Each row is refused.

| Setup | `soldiers_favours` | `nobles_favours` | Reason |
|---|---|---|---|
| threat setup, seed 63 | 0 | 2 | no soldiers' favour |
| standard setup | 2 | 0 | no threat |

The refusals after game over are in T35.

### Calling in on the tribute

**T29 (F7). A delay.** Standard setup. Add `nobles`, set `nobles_favours` to 2 and `days_until_due`
as shown. Call in a delay: it returns `true`.

| `days_until_due` before | After |
|---|---|
| 10 | 15 |
| 4 | 9 |
| 3 | 8 |
| 2 | 7 |
| 1 | 6 |

In every row `nobles_favours` is 1, `is_delayed` is `true`, `is_held` is `false`, `amount` is 30 and
resources are (100, 100, 20). The log is
`Day 1: A nobles' favour was called in. The tribute is due 5 days later.` A second delay is then
refused.

**T30 (F7). A delay, then the payment.** Standard setup. Add `nobles`, and set `nobles_favours` to
1, Materials to 0 and `days_until_due` as shown. Set the seed and call in a delay. Tick until the
day before the tribute, set Materials to 100, and tick once more.

| `days_until_due` before | Seed | Ticks in all | Paid on | Resources | Next |
|---|---|---|---|---|---|
| 1 | 3 | 6 | Day 7 | (73, 85, 25) | 71 |
| 3 | 3 | 8 | Day 9 | (72, 80, 26) | 209 |
| 4 | 4 | 9 | Day 10 | (72, 79, 29) | 93 |

After the payment `days_until_due` is 10, `amount` is 40, and `is_delayed` and `is_held`
are `false`. For the first row, a delay on the last day before the tribute, the log
is as follows. In the others only the second line's day differs.

```
Day 1: A nobles' favour was called in. The tribute is due 5 days later.
Day 7: Imperial tribute of 30 Materials paid.
```

**T31 (F7). The alert after a delay.** Standard setup. Add `nobles`, and set `nobles_favours` to 1,
and Materials and `days_until_due` as shown. Set seed 1. Ask
`tribute.is_low_materials_alert(resources)`, call in a delay, and ask again. Then tick until
`days_until_due` is 1, setting Materials as shown and Biologics to 1000 before each tick and asking
after it. `amount` is 30 throughout.

| `days_until_due` before | Materials before the call | Materials before each tick | Before the call | Straight after it | `days_until_due` after it | Ticks | While ticking |
|---|---|---|---|---|---|---|---|
| 4 | 0 | 0 | `false` | `false` | 9 | 8 | `true` only after the 6th tick, Day 7 |
| 3 | 0 | 0 | `true` | `false` | 8 | 7 | `true` only after the 5th tick, Day 6 |
| 1 | 0 | 0 | `false` | `false` | 6 | 5 | `true` only after the 3rd tick, Day 4 |
| 3 | 30 | 0 | `false` | `false` | 8 | 7 | `true` only after the 5th tick, Day 6 |
| 3 | 0 | 30 | `true` | `false` | 8 | 7 | never `true` |

Wherever it is `true` while ticking, `days_until_due` is 3. In the fourth row Materials were enough
the first time and are short the second time. In the last row it is the other way round.

**T32 (F8). A hold.** Standard setup. Add `nobles` and set `nobles_favours` to 2. Call in a hold: it
returns `true`. `nobles_favours` is 1, `is_held` is `true`, `is_delayed` is
`false`, `days_until_due` is 100 and `amount` 30. The log is
`Day 1: A nobles' favour was called in. The next tribute paid will not make the amount grow.` A
second hold is then refused.

**T33 (F7, F8). A hold alone, and with a delay.** Standard setup. Add `nobles`, and set
`nobles_favours` to 2 and `days_until_due` to 1. Set seed 4, make the calls in the order shown, and
tick until the second payment.

| Calls | Ticks | Paid on | `nobles_favours` | Resources | Next |
|---|---|---|---|---|---|
| hold | 11 | Days 2 and 12 | 1 | (61, 73, 33) | 723 |
| hold, delay | 16 | Days 7 and 17 | 0 | (73, 59, 38) | 65 |
| delay, hold | 16 | Days 7 and 17 | 0 | (73, 59, 38) | 65 |

Both payments are 30. `amount` is 30 after the first and 40 after the second. After the first
payment `is_delayed` and `is_held` are `false`. The log for the second row:

```
Day 1: A nobles' favour was called in. The next tribute paid will not make the amount grow.
Day 1: A nobles' favour was called in. The tribute is due 5 days later.
Day 7: Imperial tribute of 30 Materials paid.
Day 17: Imperial tribute of 30 Materials paid.
```

In the third row the first two lines change places. In the first row the log is the hold line, then
the paid lines for Days 2 and 12.

**T34 (F4). A favour earned on the day a tribute is due.** Standard setup. Add `nobles` at progress
19 and assign `agent`. Set `days_until_due` to 1 and Materials as shown. Set seed 1 and tick once.
In both rows `nobles_favours` is 1, and `nobles` is at 0/30 with nobody on it.

| Materials | Third line | `amount` | Resources | Next | Then |
|---|---|---|---|---|---|
| 100 | the paid line | 40 | (71, 98, 21) | 52 | a hold returns `true`: `is_held` is `true`, `amount` still 40, `nobles_favours` 0 |
| 5 | the missed line | 30 | (6, 98, 21) | 926 | a hold and a delay are both refused |

The first row's log, after the hold:

```
Day 2: Test Administrator made 4 progress on Court the Noble Houses
Day 2: Task 'Court the Noble Houses' completed! +1 nobles' favour.
Day 2: Imperial tribute of 30 Materials paid.
Day 2: A nobles' favour was called in. The next tribute paid will not make the amount grow.
```

**T35 (F6, F7, F8). Refused after each kind of game over.** Threat setup, seed 63. Add `garrison`
and `nobles`, and set `soldiers_favours` to 1 and `nobles_favours` to 2. Make the changes, set seed 1
and tick once.

| Changes | `game_over_cause()` | `days_left` | `days_until_due` | Resources | Next |
|---|---|---|---|---|---|
| `days_until_due` 1, Materials 5 | `TRIBUTE` | 2 | 0 | (6, 97, 21) | 749 |
| Biologics 0, `population.hungry_days` 2 | `FAMINE` | 3 | 99 | (101, 0, 21) | 749 |

In both, the threat is still there. All three calls are refused, and the favours are still 1 and 2.
The two logs:

```
Day 3: WARNING: Failed to pay Imperial tribute! Consequences incoming...
```

```
Day 3: The city went hungry. It needed 4 Biologics and had 1.
Day 3: FAMINE: The city has starved.
```

**T36 (F7, F8). Refused without a nobles' favour, or when already in use.** Standard setup, with
`nobles` added.

| `soldiers_favours` | `nobles_favours` | `is_delayed` | `is_held` | Delay | Hold |
|---|---|---|---|---|---|
| 2 | 0 | `false` | `false` | refused | refused |
| 0 | 1 | `true` | `false` | refused | returns `true` |
| 0 | 1 | `false` | `true` | returns `true` | refused |

Use a new state for each call.

## The Stage D acceptance lines

| Roadmap line | Rules | Tests |
|---|---|---|
| A new game shows only the Stage C tasks, and the three arrivals | F1, F2 | T2 to T9 |
| All three are Intelligence tasks that repeat and may be shared | F1, F4; `tasks.md` | T3, T4, T8, T10, T17; `tasks.md` |
| Finishing `Informant Network`: 15 days, 3 more days of warning | F3 | T10 to T16 |
| The same line: the status panel | `main-screen.md` | `main-screen.md` |
| Finishing `Court the Garrison` and `Court the Noble Houses`, the price and the limit | F4, F5; `tasks.md` | T17 to T19; `tasks.md` |
| A soldiers' favour, only while a threat exists | F6 | T21 to T28, T35 |
| A nobles' favour, called in two ways | F7, F8; `imperial-tribute.md` | T29 to T36; `imperial-tribute.md` |
| After a tribute is delayed, the low Materials alert is given again | F7; `imperial-tribute.md`, R10; `main-screen.md`, M14 | T31; `imperial-tribute.md`, T22; `main-screen.md`, T65 |
| The status panel shows the banked favours, and the buttons | `main-screen.md`, which asks the `can_` methods | `main-screen.md` |
| Calling one in writes a log line | F9 | T19, T21, T29, T32 |
| Every number above is a named constant | "Balance" | T1, and reading the code |
| Over 200 games with fixed seeds | `daily-tick.md` | `daily-tick.md` |
| Every test still passes | each spec, for its own tests | every test file |

## Open questions

The owner has not made these choices. Each has a default, so none blocks the builder.

The owner has settled three that stood here: a work freeze does not stop the three tasks (F4),
favours do not expire (F4), and the low Materials alert is given again after a delay (F7). The last
is the one that `hub/decisions.md` calls open question 11.

1. **Wording.** Default: the names come from the roadmap; the descriptions in F1 and the lines in F9
   are working text.
2. **Is there a line when informants run out?** Default: no. The status panel shows the days left.
3. **Which threats do informants help with?** Default: those that form on the day the task is
   finished or on the 14 days after it. A threat already announced gets no more days.
4. **When in the day does `Court the Garrison` appear?** Default: after all the day's task work if
   the threat was stopped by work, and straight after the strike line if a raid struck.
5. **What becomes of garrison progress that is not needed?** Default: it is lost, and the line still
   names the full 12.
6. **Can several favours be called in on one day?** Default: yes, as long as each call's own
   conditions hold.
7. **Can a nobles' favour earned on the day a tribute is due help with that tribute?** Default: no.
   Calls happen between days, and the tribute is handled before the day ends.
8. **Can one tribute be both delayed and held?** Default: yes, for two favours.
