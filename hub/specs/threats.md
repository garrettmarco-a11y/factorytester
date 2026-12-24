# Threats

Raids and riots form, are announced with a countdown, and strike unless the
player's subordinates, or a favour from the garrison, finish a Security task in time. A
raid strikes once and leaves. A riot breaks out and does harm every day until it is put
down. Informants give 3 more days of warning.

**Authority.** These are new rules, not ports; nothing here comes from
`reference/`. "Decisions" below means "Stage C" in `hub/decisions.md`, followed by
the entry's name. "Roadmap" means the acceptance lines under "Stage C" in
`hub/roadmap.md`, followed by the line's first words. "Stage D Decisions" and "Stage D
Roadmap" mean the same two places under "Stage D". A rule marked "default" is a working
choice and is listed under "Open questions".

This spec owns when threats form, count down, strike and end, what they do, their
log lines, and the twenty Stage C constants. Related specs:

- `favours.md`: the informants, the tasks that arrive because of a threat, calling in the
  garrison, the log lines of all of these, and the nine Stage D constants.
- `daily-tick.md`: where the threat step falls in the day, and the 200-game check.
- `tasks.md`: assigning to the response task, working it, and the work freeze as
  task work sees it.
- `subordinates.md`: `injured_days`, and what an injured subordinate cannot do.
- `resources.md`: `take_up_to`, the meal and `hungry_days`.
- `random-events.md`: the random events that remain.
- `main-screen.md`: how the threat, its task and injuries are shown.

## What the player sees

- Some days a log line announces a threat: its kind, its size, and the days until it
  strikes. A new Security task appears at the end of the task list. (Decisions,
  "Threats count down")
- While informants are active, a new threat is announced 3 days earlier: 6 days before it
  strikes if it is small, 7 if it is large. (Stage D Decisions, "Informants give earlier
  warning of threats")
- The player can put any number of subordinates on that task, including ones who are
  busy elsewhere. (Decisions, "Several subordinates may share a response task")
- If the task is finished in time, the threat is gone and everyone on it is free.
  There is no other reward. (Decisions, "Averting a threat is its own reward")
- A soldiers' favour can be called in between days. The garrison adds 12 progress to the
  task, and if that finishes it the threat is over at once. (Stage D Decisions, "The
  soldiers' favour")
- If not, a raid takes Biologics or Materials once and is gone, along with its task.
  (Decisions, "Raids strike once and leave")
- A riot instead breaks out. Each day it destroys food, freezes paying work for the
  next day, or injures a subordinate, until its task is finished. (Decisions, "Riots
  last until put down")
- The first threat to form makes the task `Informant Network` appear. The first threat to be
  over, however it ended, makes `Court the Garrison` appear. (Stage D Decisions,
  "Complexity deepens as the game goes on"; Stage D Roadmap, "A new game shows only")
- There is never more than one threat. (Decisions, "One threat at a time, to start")
- Threats are more common on hungry days, and are then more often riots. (Decisions,
  "Riots follow hunger")

## Class shape

`Threat` extends `RefCounted` and lives in `scripts/sim/threat.gd`.

| Member of `Threat` | Meaning |
|---|---|
| `enum Kind { GANG_RAID, BANDIT_RAID, RIOT }` | The three kinds |
| `kind: Kind` | Which kind this is |
| `is_large: bool` | `true` for large, `false` for small |
| `days_left: int` | Days until it strikes. Stays 0 once a riot has broken out |
| `riot_days: int` | 0 until a riot breaks out, then 1 on that day. Always 0 for a raid |
| `static form(rng: RandomNumberGenerator, hungry: bool, informants_active: bool = false) -> Threat` | The daily check (H2). Returns `null` if nothing forms. The third parameter is new in Stage D |

Other fields this spec uses:

| Field | Meaning |
|---|---|
| `GameState.threat: Threat` | The one threat, or `null`. `null` in a new game |
| `GameState.frozen_days: int` | Days of paying work still to be lost. 0 in a new game |
| `Subordinate.injured_days: int` | Days until they can be assigned again. 0 when uninjured |
| `SimTask.is_response: bool` | `true` only for the response task |
| `GameState.informant_days: int` | Informants are active while it is above 0. `favours.md` owns it |
| `GameState.soldiers_favours: int` | Soldiers' favours banked. `favours.md` owns it |
| `GameState.has_task(id: String) -> bool` | Whether a task with this id is in `tasks`. `favours.md` owns it |
| `GameState.can_call_in_garrison() -> bool`, `call_in_garrison() -> bool` | `favours.md`, F6, owns them. H4 and H6 say how a call ends a threat |

`form` writes no log line, adds no task and changes nothing but the generator.
`GameState` does the rest of the threat step. `form` does not read `informant_days`:
`GameState` passes the answer in.

## The balance numbers

These twenty constants in `Balance` (`scripts/sim/balance.gd`) are the Stage C ones.
(Decisions, "The numbers"; Roadmap, "Every number above") They are not all that `Balance`
holds: the eleven Stage B ones are in `resources.md`, R7, and the nine Stage D ones in
`favours.md`. This spec uses two of those nine, `INFORMANT_WARNING_DAYS` (3) in H2 and
`GARRISON_RESPONSE` (12) in H4.

| Constant | Value | Meaning |
|---|---|---|
| `THREAT_CHANCE` | 0.08 | Chance that a threat forms on a day with a full meal |
| `THREAT_CHANCE_HUNGRY` | 0.24 | The same chance on a hungry day |
| `RIOT_SHARE` | 0.5 | Share of new threats that are riots, on a day with a full meal |
| `RIOT_SHARE_HUNGRY` | 0.75 | The same share on a hungry day |
| `GANG_SHARE` | 0.5 | Share of raids that are gang raids. The rest are bandit raids |
| `LARGE_SHARE` | 0.3 | Share of threats that are large |
| `WARNING_DAYS_SMALL` | 3 | `days_left` of a new small threat, without informants |
| `WARNING_DAYS_LARGE` | 4 | `days_left` of a new large threat, without informants |
| `RESPONSE_PROGRESS_SMALL` | 12 | Progress needed to stop a small threat |
| `RESPONSE_PROGRESS_LARGE` | 24 | Progress needed to stop a large threat |
| `RAID_LOSS_SMALL` | 15 | The most a small raid takes |
| `RAID_LOSS_LARGE` | 30 | The most a large raid takes |
| `RIOT_FOOD_SHARE` | 0.5 | Share of riot days that destroy food |
| `RIOT_FREEZE_SHARE` | 0.35 | Share of riot days that freeze work |
| `RIOT_INJURY_SHARE` | 0.15 | Share of riot days that injure someone |
| `RIOT_FOOD_SMALL` | 6 | Biologics a small riot destroys if its first day destroys food |
| `RIOT_FOOD_LARGE` | 10 | The same for a large riot |
| `RIOT_FOOD_GROWTH` | 2 | Biologics added to that for each earlier day of the riot |
| `FREEZE_DAYS` | 1 | Days of paying work lost to one freeze |
| `INJURY_DAYS` | 3 | Days an injured subordinate cannot be assigned |

- No other script in `scripts/` repeats one of these numbers, in code or in a
  comment. It uses the constant. The same digits with another meaning are fine, such
  as the 3 in a random event's range.
- The three riot shares must add up to 1. Injury is whatever food and freeze leave
  (H7), so the simulation may never read `RIOT_INJURY_SHARE`; T1 checks the sum.

## Rules

### H1. The threat step

Once a day, after the meal and before tribute, `GameState` does exactly one of these.
(Order: default, open question 1. The cases: Decisions, "Threats count down" and "One
threat at a time, to start")

| State when the step starts | What happens |
|---|---|
| No threat | The forming check (H2) |
| `riot_days` is 0 | The countdown (H3), which may end in a strike (H5, H6) |
| `riot_days` is above 0 | One more day of riot (H6) |

- A tick that ends in famine never reaches the step. The threat, its countdown and its
  task stay as they were. A tick on a game that is over does nothing.
- A tribute missed the same day comes after the step, so the step has been done.
- Calling in the garrison happens between ticks and is not a threat step.

### H2. Forming

`GameState` calls `Threat.form(rng, hungry, informants_active)`.

- `hungry` is `true` when `population.hungry_days` is above 0. That day's meal has already
  been eaten, so "hungry" means today. (Decisions, "Riots follow hunger")
- `informants_active` is `true` when `informant_days` is above 0 at that moment. It has
  already gone down by 1 at the start of the day, and task work may have set it again since.
  So with 1 day left before the tick the informants have run out, and with 2 they are still
  active. (Stage D Roadmap, "Finishing `Informant Network`"; `favours.md`, F3)

`form` makes these draws, in this order. Every comparison is "below".
(Roadmap, "At most one threat" and "A new threat is")

1. `randf()` below `THREAT_CHANCE`, or `THREAT_CHANCE_HUNGRY` if hungry: a threat
   forms. Otherwise return `null` and make no more draws.
2. `randf()` below `RIOT_SHARE`, or `RIOT_SHARE_HUNGRY` if hungry: a riot. Otherwise a
   raid.
3. For a raid only, `randf()` below `GANG_SHARE`: a gang raid. Otherwise a bandit raid.
4. `randf()` below `LARGE_SHARE`: large. Otherwise small.

`days_left` is `WARNING_DAYS_LARGE` or `WARNING_DAYS_SMALL`, plus `INFORMANT_WARNING_DAYS`
if `informants_active` is `true`. `riot_days` is 0. (Stage D Decisions, "Informants give
earlier warning of threats"; Stage D Roadmap, "Finishing `Informant Network`")

| `days_left` | Without informants | With informants |
|---|---|---|
| Small | 3 | 6 |
| Large | 4 | 7 |

Informants change nothing else. The draws, the kind and the size are the same either way.

If a threat formed, then in the same step `GameState`:

1. sets `threat`;
2. logs the forming line (H9);
3. adds the response task to the end of `tasks` (Roadmap, "Each threat adds");
4. adds `Informant Network` after it and logs its arrival line, unless `tasks` already holds
   that task. (Stage D Roadmap, "A new game shows only"; `favours.md`, F2)

| Field of the response task | Value |
|---|---|
| `id` | `response` |
| `name` | `Stop the Gang Raid`, `Stop the Bandit Raid` or `Put Down the Riot` |
| `area` | `SECURITY` |
| `required_progress` | `RESPONSE_PROGRESS_LARGE` or `RESPONSE_PROGRESS_SMALL` |
| `is_response` | `true` |
| `duration_ticks`, `payout_type`, `payout_amount` | -1, -1 and 0: skill-based, pays nothing |

It has progress 0 and nobody on it. `tasks.md` owns its description and the rules for
assigning to it and working it.

### H3. The countdown

On the day a threat forms it shows its full 3 or 4 days, or 6 or 7 with informants. Each
later threat step takes 1 off `days_left`. If that leaves it above 0, nothing else
happens: no log line and no draws. In the step that reaches 0, the threat strikes.
(Roadmap, "A threat is announced"; Decisions, "Threats count down")

The strike comes after that day's task work, so the workers get as many days of work
as the warning says:

| Announced on Day 5 | Days of work | Strikes on |
|---|---|---|
| Small | 6, 7, 8 | Day 8 |
| Large | 6, 7, 8, 9 | Day 9 |
| Small, with informants | 6, 7, 8, 9, 10, 11 | Day 11 |
| Large, with informants | 6, 7, 8, 9, 10, 11, 12 | Day 12 |

Only the moment of forming counts. A threat already announced gets no more days when
informants become active, and loses none when they run out. (Default, open question 8)

### H4. Averting a threat

If the response task is finished while `riot_days` is 0, the threat is averted.
(Roadmap, "Each threat adds"; Decisions, "Averting a threat is its own reward") Everyone on
the task is freed, the completed line and then the averted line are logged (H9), `threat`
becomes `null`, and the task leaves `tasks`. It is not added to `completed_tasks`. This can
happen at two moments.

**During task work:**

- The task leaves `tasks` with that day's finished tasks.
- Then, if `tasks` does not hold it yet, `Court the Garrison` is added at the end and its
  arrival line is logged. All the day's work is done by then, so the line comes after those
  of tasks further down the list, and before any line of the meal or the threat step.
  (Stage D Roadmap, "A new game shows only"; the moment is a default, open question 9)
- Finishing on the strike day itself is in time.
- That day's threat step finds no threat, so it makes the ordinary forming check. A
  new threat can be announced the same day. (Default, open question 3)

**Between ticks, by calling in the garrison:** (Stage D Decisions, "The soldiers' favour";
Stage D Roadmap, "A soldiers' favour can be called in")

- The call logs its own line and adds `GARRISON_RESPONSE` to the response task, capped at
  what it needs. `favours.md`, F6, owns its conditions and its line.
- If that finishes the task, all of the above happens inside the call, and the task leaves
  `tasks` at once. The lines carry the current day.
- If it does not, the threat, its countdown and the workers stay as they are.
- `Court the Garrison` arrives here too if `tasks` does not hold it, after the averted line.
  In play it is always there already, because only that task earns the favour.
- No draws are made. The next forming check is the next day's, by the ordinary rule.
  (Default, open question 3)

### H5. A raid strikes

(Roadmap, "A raid that strikes"; Decisions, "Raids strike once and leave")

1. It takes up to `RAID_LOSS_LARGE` or `RAID_LOSS_SMALL` with
   `resources.take_up_to`: Biologics for a gang raid, Materials for a bandit raid. If
   there is less, it takes all there is. The other stockpiles do not change.
2. The strike line is logged with the amount taken, even if that is 0.
3. `threat` becomes `null`, the response task is removed from `tasks` with its progress
   lost, and everyone on it is freed. It is not added to `completed_tasks`.
4. If `tasks` does not hold it yet, `Court the Garrison` is added at the end and its arrival
   line is logged, straight after the strike line. (Stage D Roadmap, "A new game shows
   only")

No draws are made, and no forming check is made that day. (Default, open question 4)
The next check is the next day's.

### H6. A riot breaks out and lasts

(Roadmap, "A riot that is not averted"; Decisions, "Riots last until put down")

- **On the strike day:** `riot_days` becomes 1, the outbreak line is logged, and the
  first effect (H7) follows at once. (Default, open question 2)
- **In each later threat step:** `riot_days` goes up by 1, then one effect follows.
  `days_left` stays 0.
- The response task stays, with its progress and its workers. Progress made before the
  outbreak counts.
- There is no limit on how long a riot lasts. Only finishing the task ends it, by work or by
  a call to the garrison.
- A riot that breaks out is not over, so `Court the Garrison` does not arrive then. It
  arrives when the riot is put down. (Stage D Roadmap, "A new game shows only")

**Putting it down.** If the response task is finished while `riot_days` is above 0, the
same things happen as in H4, but the line is the put-down line. Its day count is
`riot_days` as it stands, which is the number of days that had an effect.

- **During task work,** that day has no effect of its own, and its threat step makes the
  forming check. `Court the Garrison` arrives as in H4.
- **Between ticks, by calling in the garrison,** the current day's effect has already
  happened and is not undone, and the count includes it. The next day has no effect, and its
  threat step makes the forming check. (Stage D Roadmap, "A soldiers' favour can be called
  in")

### H7. The daily effect

One `randf()`, called `r` here, chooses exactly one effect. (Roadmap, "A riot that is
not averted")

| `r` | Effect |
|---|---|
| Below `RIOT_FOOD_SHARE` | Food is destroyed |
| Otherwise, below `RIOT_FOOD_SHARE` + `RIOT_FREEZE_SHARE` | Work is frozen |
| Otherwise | A subordinate is injured |

**Food.** It destroys up to this many Biologics, with `take_up_to`: `RIOT_FOOD_LARGE`
or `RIOT_FOOD_SMALL`, plus `RIOT_FOOD_GROWTH` times (`riot_days` - 1). Every earlier day
counts, whatever its effect was. The line gives the amount taken, even if that is 0.
(Roadmap, "Food destroyed")

| Riot day | 1 | 2 | 3 |
|---|---|---|---|
| Small | 6 | 8 | 10 |
| Large | 10 | 12 | 14 |

**Freeze.** `frozen_days` is set to `FREEZE_DAYS`. It is set, not added to. (Roadmap,
"A work freeze")

- `frozen_days` goes down by 1 after task work, if it is above 0. The freeze comes
  after that, so it covers the whole of the next day's work and nothing else.
- On the frozen day paying tasks are skipped: no rolls, no draws and no log lines, and
  their workers stay on them. The audit and the response task advance as usual, and so do
  the three tasks that arrive in Stage D. (For those three: default, open question 10)
- Putting the riot down does not lift a freeze already set.

**Injury.** Let *n* be the number of subordinates whose `injured_days` is 0.
(Decisions, "Injury is temporary"; Roadmap, "An injured subordinate")

1. One `randi_range(0, n - 1)` is an index into those subordinates, in the order of
   `subordinates`.
2. That subordinate is taken off their task, if they have one: `current_task` becomes
   `""` and their id leaves the task's `assigned_subordinates`. The task keeps its
   progress and its other workers.
3. Their `injured_days` becomes `INJURY_DAYS`.

`injured_days` goes down by 1 at the start of each day. Someone injured on Day 3 shows
3 after Day 3, 2 after Day 4, 1 after Day 5 and 0 after Day 6. They miss the work of
Days 4, 5 and 6, and can be assigned again after Day 6.

**Nobody uninjured.** If *n* is 0, the day destroys food instead, by the food rule and
with the food line. No second draw is made. (Default, open question 7)

Normal play cannot reach this. There are three subordinates and at most one is injured a
day. Someone injured three days ago is back to 0 before the threat step, so at most two
are still injured when it starts. It could be reached if the owner raised `INJURY_DAYS`
above the number of subordinates. All three can be injured *after* a threat step, from
three injury days in a row. The next day then has no workers, and one of them recovers.

### H8. One at a time

While a threat exists, `form` is not called, so nothing else can form. A riot that has
broken out counts as existing. There is a response task in `tasks` between ticks exactly
when `threat` is not `null`, and never more than one. (Decisions, "One threat at a time,
to start"; Roadmap, "At most one threat") This also holds straight after the garrison is
called in, whether or not that ended the threat.

The response task need not be last in `tasks`. The tasks that arrive in Stage D can come
after it.

### H9. Log lines

Each starts `Day <day>: `, with the new day number. (Decisions, "Threats count down";
Roadmap, "A threat is announced" and "Each threat adds"; the wording is a default, open
question 6)

| When | Text after `Day <day>: ` |
|---|---|
| Formed | `THREAT: A <size> <threat> is forming. It strikes in <n> days.` |
| Averted | `The <size> <threat> was averted.` |
| Raid strikes | `The <size> <threat> struck and took <taken> <resource name>.` |
| Riot breaks out | `The <size> riot has broken out.` |
| Food destroyed | `The riot destroyed <taken> Biologics.` |
| Work frozen | `The riot froze work. Paying tasks will not advance tomorrow.` |
| Injury | `The riot injured <name>, who cannot be assigned for <INJURY_DAYS> days.` |
| Riot put down | `The <size> riot was put down after <n> days.` |

- `<size>` is `small` or `large`. `<threat>` is `underhive gang raid`,
  `outland bandit raid` or `riot`. `<resource name>` comes from
  `ResourceStockpile.type_name`. `<name>` is the display name.
- One day reads `1 day`, in every line with a number of days. With today's numbers only
  the put-down line can say it. (`hub/decisions.md`, "Grammar")
- `<n>` in the forming line is the new threat's `days_left`, so it is 6 or 7 with
  informants. The line does not mention them. (Stage D Roadmap, "Finishing `Informant
  Network`"; the wording is a default, open question 6)
- The averted and put-down lines come straight after the ordinary
  `Task '<task name>' completed!` line, in a call to the garrison too. There, the garrison's
  own line comes before both.
- An arrival reads `NEW TASK: <task name> is now available.` `favours.md`, F9, owns that line.
  `Informant Network` arrives straight after the forming line. `Court the Garrison` arrives
  after the strike line, or after the last line of the day's task work.
- On the strike day of a riot, the outbreak line comes first, then the effect line.
- Threat step lines come after the hunger line and before the tribute line.

## Random draws, in order

Every path through the threat step. A draw that is not listed is not made.

| Path | Draws |
|---|---|
| No threat, nothing forms | `randf()` chance |
| No threat, a riot forms | `randf()` chance, `randf()` riot, `randf()` large |
| No threat, a raid forms | `randf()` chance, `randf()` riot, `randf()` gang, `randf()` large |
| Countdown, still above 0 | none |
| A raid strikes | none |
| Riot day, first or later: food | `randf()` effect |
| Riot day, first or later: freeze | `randf()` effect |
| Riot day, first or later: injury | `randf()` effect, `randi_range(0, n - 1)` who |
| Riot day: injury chosen, nobody uninjured | `randf()` effect |
| Famine that day, or the game was already over | the step is not reached: none |

- A day on which a threat was averted or a riot put down uses one of the first three
  rows. So does the day after a garrison call that ended a threat.
- Informants change none of the rows. Calling in the garrison and the arrival of a task make
  no draws.
- With *n* = 1 the call is `randi_range(0, 0)`. Godot returns 0 without moving the
  generator.
- In a whole day these draws come after the task rolls and the three income draws, and
  before the random event check (`daily-tick.md`).

## Edge cases

- **A bandit raid on the day tribute is due.** It strikes first, so it can cause the
  tribute to be missed. (H1)
- **A gang raid or a riot's food loss.** It comes after the meal, so it can make the next
  day hungry, never the same day. (H1)
- **Nothing in stock.** The raid or riot still happens, and its line says 0. Biologics can
  be 0 at a strike in normal play. Materials cannot, because each day's income is at
  least 1. (H5, H7)
- **Nobody was ever on the response task.** A raid removes it all the same. (H5)
- **The injured person was the last one on a task.** The task stays with nobody on it and
  its progress kept. It is not "paused", and no paused line is logged. (H7)
- **The injured person was on the response task.** The riot goes on, and the task keeps
  its progress. (H7)
- **The injured person had no task.** They are injured all the same. (H7)
- **A freeze two days running.** The second is set after the first has run out, so each
  covers its own next day. (H7)
- **A riot put down on a frozen day.** The response task still advances, so this can
  happen. Paying tasks lose that day and advance the day after. (H6, H7)
- **A threat on the day the game ends.** It stays in `GameState.threat` as it was. (H1)
- **`Informant Network` finished on the day a threat forms.** Task work comes first, so that
  threat has the longer warning. (H2)
- **A threat averted and a new one formed on the same day.** `Court the Garrison` arrives
  between the two, so it stands before the new response task in `tasks`. (H2, H4)
- **The garrison called in on the last day before a strike.** It is in time. (H4)
- **A riot put down by the garrison on the day it froze work or injured someone.** The freeze
  still covers the next day, and the injury still lasts its 3 days. (H6, H7)
- **A garrison call that falls short.** The progress counts towards the task, also after a
  riot breaks out, and is lost if a raid strikes. (H4 to H6)

## How to test

Tests go in `tests/test_threats.gd`. They need no scene. They use only the names in "Class
shape", so how the threat step is split into functions is up to the builder. T1 to T21 are
from Stage C, and T22 to T31 are new in Stage D. "Tests that break" lists what changes.

Every seeded value was produced in Godot 4.8 stable by a throwaway copy of the
simulation with these rules. Expected values are for today's numbers in `Balance`: if
the owner tunes one, the tests that depend on it change with it.

**Conventions**

- "Seed N" means setting `seed = N` on the generator.
- Resources are written as (Materials, Biologics, Minerals).
- "Next" is what `rng.randi_range(1, 1000)` returns straight after the last step. It
  fails if a draw was missed or added.
- No random event happens in any test with a log, so no test depends on the event list,
  except the event draws of T5 and the comparison of whole days in T24.
- `Informant Network` and `Court the Garrison` in `tasks` are written `informants` and
  `garrison`, their ids. Unless a test says otherwise they are at progress 0 with nobody on
  them.
- "Add `garrison`" means calling `add_task` with the values in `favours.md`, F1. This logs
  nothing.
- **Every garrison call** is made like this: note `rng.state`, call `can_call_in_garrison()`,
  then `call_in_garrison()`. Both return `true`, `rng.state` has not moved, and
  `has_task("response")` is `true` exactly if `threat` is not `null`.
- Logs are complete and exact.

**Standard setup.** Construct a `GameState`, then replace `subordinates` with these
three, who have no need, and empty `tasks`:

| `id` | Name | Each pool |
|---|---|---|
| `agent` | Test Administrator | one D6 |
| `second` | Second Administrator | one D10 |
| `third` | Third Administrator | one D3 |

**Formed setup**, for a kind and size:

1. Do the standard setup.
2. Add `forge`, "Forge", Logistics, required 100, paying 5 Materials. Then add `drill`,
   "Drill", Security, `duration_ticks` 5, paying nothing.
3. Set the seed from T4's table for that kind and size, and tick once. It is now day 2,
   and `tasks` is `forge`, `drill`, `response`, `informants`.
4. Set resources to (100, 100, 20) and `tribute.days_until_due` to 100, and clear
   `events_log`.
5. Set `threat.days_left` to 1, unless the test says otherwise. The next tick, on day 3,
   is then the strike day.

The test then makes its own changes and assignments, and sets its seed last.

### Forming

**T1 (constants).** The twenty constants have the values in the table. The three riot
shares add up to 1, compared with `is_equal_approx`.

**T2 (H2). `form`, every kind and size.** Call `Threat.form(rng, hungry)` once on a new
generator. `riot_days` is 0 in every case. The draws are rounded.

| `hungry` | Seed | Draws | Result | `days_left` | Next |
|---|---|---|---|---|---|
| `false` | 1 | 0.3296 | `null` | | 790 |
| `false` | 144 | 0.0594, 0.7408, 0.0329, 0.9428 | small `GANG_RAID` | 3 | 276 |
| `false` | 28 | 0.0386, 0.9845, 0.3275, 0.1139 | large `GANG_RAID` | 4 | 170 |
| `false` | 122 | 0.0341, 0.7867, 0.6952, 0.6279 | small `BANDIT_RAID` | 3 | 264 |
| `false` | 76 | 0.0625, 0.5497, 0.7423, 0.2912 | large `BANDIT_RAID` | 4 | 189 |
| `false` | 13 | 0.0621, 0.3582, 0.4796 | small `RIOT` | 3 | 431 |
| `false` | 105 | 0.0649, 0.4195, 0.0416 | large `RIOT` | 4 | 749 |
| `true` | 1 | 0.3296 | `null` | | 790 |
| `true` | 74 | 0.2388, 0.8740, 0.2734, 0.8757 | small `GANG_RAID` | 3 | 743 |
| `true` | 28 | 0.0386, 0.9845, 0.3275, 0.1139 | large `GANG_RAID` | 4 | 170 |
| `true` | 122 | 0.0341, 0.7867, 0.6952, 0.6279 | small `BANDIT_RAID` | 3 | 264 |
| `true` | 150 | 0.0911, 0.9059, 0.6290, 0.2903 | large `BANDIT_RAID` | 4 | 412 |
| `true` | 76 | 0.0625, 0.5497, 0.7423 | small `RIOT` | 3 | 587 |
| `true` | 42 | 0.1184, 0.6590, 0.2982 | large `RIOT` | 4 | 499 |

Seed 76 is a large bandit raid when fed and a small riot when hungry: the riot share
differs, and so does the number of draws.

The thresholds, one call each:

| `hungry` | Seed | First draw | Forms |
|---|---|---|---|
| `false` | 16917 | about 0.079986 | yes |
| `false` | 17834 | about 0.080002 | no |
| `true` | 2994 | about 0.239994 | yes |
| `true` | 6938 | about 0.240072 | no |

**T3 (H2). Odds.** Call `form` once on a new generator for each seed from 1 to 10000.
The counts are exactly:

| `hungry` | `null` | Small gang | Large gang | Small bandit | Large bandit | Small riot | Large riot |
|---|---|---|---|---|---|---|---|
| `false` | 9209 | 142 | 55 | 140 | 62 | 265 | 127 |
| `true` | 7631 | 187 | 88 | 215 | 105 | 1208 | 566 |

So 7.9% of fed days and 23.7% of hungry days form a threat, and 50% and 75% of those are
riots.

**T4 (H2, H9). Forming within a day.** Standard setup, with no tasks. Set the seed and
tick once. The log is two lines, the forming line and an arrival. For seed 63:

```
Day 2: THREAT: A small underhive gang raid is forming. It strikes in 3 days.
Day 2: NEW TASK: Informant Network is now available.
```

`tasks` is `response`, `informants`. The response task matches the table in H2, with progress
0 and nobody on it.

| Seed | Threat | Task name | Required | Days | Resources | Next |
|---|---|---|---|---|---|---|
| 63 | small gang raid | Stop the Gang Raid | 12 | 3 | (52, 27, 20) | 588 |
| 24 | large gang raid | Stop the Gang Raid | 24 | 4 | (51, 28, 21) | 288 |
| 85 | small bandit raid | Stop the Bandit Raid | 12 | 3 | (51, 27, 21) | 589 |
| 2 | large bandit raid | Stop the Bandit Raid | 24 | 4 | (52, 28, 20) | 781 |
| 18 | small riot | Put Down the Riot | 12 | 3 | (51, 27, 21) | 206 |
| 480 | large riot | Put Down the Riot | 24 | 4 | (51, 27, 20) | 965 |

Then a hungry day. With seed 3 and the usual 30 Biologics, one tick forms nothing: the
log is empty and `threat` is `null`. With seed 3 and Biologics set to 0, one tick gives
`hungry_days` 1, resources (51, 0, 20), Next 345 and this log:

```
Day 2: The city went hungry. It needed 4 Biologics and had 1.
Day 2: THREAT: A small riot is forming. It strikes in 3 days.
Day 2: NEW TASK: Informant Network is now available.
```

**T5 (draw table). Draws by hand.** For each seed from 1 to 500, with Biologics 30 and
again with Biologics 0: standard setup with no tasks, set the seed, tick once. On a second
generator with that seed make the three income draws, then the draws for this path from the
table, then the random event's draws from `random-events.md`. The two generators' `state`
values are equal.

### Countdown and averting

**T6 (H3, H5). The countdown.** Standard setup, with no tasks. Set `day` to 4 and set
the seed, then tick until the threat has struck.

| Seed | Threat | `days_left` after Days 5, 6, ... | Strikes on | Resources then | Next |
|---|---|---|---|---|---|
| 63 | small gang raid | 3, 2, 1 | Day 8 | (58, 4, 22) | 447 |
| 2 | large bandit raid | 4, 3, 2, 1 | Day 9 | (30, 16, 25) | 627 |

Before the strike `tasks` is `response`, `informants`. After it `threat` is `null` and `tasks`
is `informants`, `garrison`. The logs are:

```
Day 5: THREAT: A small underhive gang raid is forming. It strikes in 3 days.
Day 5: NEW TASK: Informant Network is now available.
Day 8: The small underhive gang raid struck and took 15 Biologics.
Day 8: NEW TASK: Court the Garrison is now available.
```

```
Day 5: THREAT: A large outland bandit raid is forming. It strikes in 4 days.
Day 5: NEW TASK: Informant Network is now available.
Day 9: The large outland bandit raid struck and took 30 Materials.
Day 9: NEW TASK: Court the Garrison is now available.
```

"Next" shows that the countdown days and the strike day made no forming check.

**T7 (H3, H4). Averted on the last possible day.** Standard setup, with no tasks. Set
`day` to 4, set the seed and tick once. Assign the workers to `response`, then tick to the
strike day.

*Small:* seed 300, worker `agent`. Progress after Days 6 and 7 is 5 and 10. After Day 8,
resources are (55, 20, 23) and Next is 670. The log:

```
Day 5: THREAT: A small riot is forming. It strikes in 3 days.
Day 5: NEW TASK: Informant Network is now available.
Day 6: Test Administrator made 5 progress on Put Down the Riot
Day 7: Test Administrator made 5 progress on Put Down the Riot
Day 8: Test Administrator made 4 progress on Put Down the Riot
Day 8: Task 'Put Down the Riot' completed!
Day 8: The small riot was averted.
Day 8: NEW TASK: Court the Garrison is now available.
```

*Large:* seed 4188, workers `agent` then `second`. Progress after Days 6, 7 and 8 is 3, 11
and 19. After Day 9, resources are (60, 18, 25) and Next is 64. The log:

```
Day 5: THREAT: A large underhive gang raid is forming. It strikes in 4 days.
Day 5: NEW TASK: Informant Network is now available.
Day 6: Test Administrator made 2 progress on Stop the Gang Raid
Day 6: Second Administrator made 1 progress on Stop the Gang Raid
Day 7: Test Administrator made 5 progress on Stop the Gang Raid
Day 7: Second Administrator made 3 progress on Stop the Gang Raid
Day 8: Test Administrator made 1 progress on Stop the Gang Raid
Day 8: Second Administrator made 7 progress on Stop the Gang Raid
Day 9: Test Administrator made 3 progress on Stop the Gang Raid
Day 9: Second Administrator made 10 progress on Stop the Gang Raid
Day 9: Task 'Stop the Gang Raid' completed!
Day 9: The large underhive gang raid was averted.
Day 9: NEW TASK: Court the Garrison is now available.
```

In both, `threat` is `null`, `tasks` is `informants`, `garrison`, `completed_tasks` is empty,
and the workers' `current_task` is `""`.

**T8 (H4). A new threat on the day one is averted.** Formed setup, small gang raid, with
`days_left` 2. Set the response task's progress to 11 and assign `agent`. Set seed 215 and
tick once. The log:

```
Day 3: Test Administrator made 2 progress on Stop the Gang Raid
Day 3: Task 'Stop the Gang Raid' completed!
Day 3: The small underhive gang raid was averted.
Day 3: NEW TASK: Court the Garrison is now available.
Day 3: THREAT: A large outland bandit raid is forming. It strikes in 4 days.
```

`threat` is the new one, with `days_left` 4. `tasks` is `forge`, `drill`, `informants`,
`garrison`, `response`. The response task is `Stop the Bandit Raid`, 0 of 24, with nobody on
it. `agent` is free. Resources are
(101, 98, 22) and Next is 519.

### Raids

**T9 (H5). What a raid takes.** Formed setup. Set the raided stock to "Start" and leave the
others at 100 and 20. Assign `agent` to `response`, set seed 1 and tick once. The day's
income is 1, 2 and 1, so the stock at the strike is Start - 2 for Biologics, after the meal,
and Start + 1 for Materials.

| Raid | Start | At the strike | Taken | Left |
|---|---|---|---|---|
| small gang | 22 | 20 | 15 | 5 |
| small gang | 17 | 15 | 15 | 0 |
| small gang | 16 | 14 | 14 | 0 |
| small gang | 2 | 0 | 0 | 0 |
| large gang | 37 | 35 | 30 | 5 |
| large gang | 32 | 30 | 30 | 0 |
| large gang | 31 | 29 | 29 | 0 |
| large gang | 2 | 0 | 0 | 0 |
| small bandit | 19 | 20 | 15 | 5 |
| small bandit | 14 | 15 | 15 | 0 |
| small bandit | 13 | 14 | 14 | 0 |
| small bandit | -1 | 0 | 0 | 0 |
| large bandit | 34 | 35 | 30 | 5 |
| large bandit | 29 | 30 | 30 | 0 |
| large bandit | 28 | 29 | 29 | 0 |
| large bandit | -1 | 0 | 0 | 0 |

A start of -1 is possible only in a test; it is the way to have no Materials at a strike.

After a gang raid Materials are 101; after a bandit raid Biologics are 98; Minerals are 21.
In every case Next is 926, `threat` is `null`, `tasks` is `forge`, `drill`, `informants`,
`garrison`, `completed_tasks` is empty, `agent` is free, and the log is three lines, for
example:

```
Day 3: Test Administrator made 4 progress on Stop the Gang Raid
Day 3: The small underhive gang raid struck and took 15 Biologics.
Day 3: NEW TASK: Court the Garrison is now available.
```

### Riots

**T10 (H6, H7). A riot of several days.** Formed setup, small riot. Assign `agent` to
`forge`, set seed 1989 and tick five times.

| After Day | `riot_days` | Effect | `frozen_days` | `injured_days` of `agent` | `forge` | Resources |
|---|---|---|---|---|---|---|
| 3 | 1 | freeze | 1 | 0 | 3 | (101, 98, 22) |
| 4 | 2 | food, 8 | 0 | 0 | 3 | (103, 88, 23) |
| 5 | 3 | injury, `agent` | 0 | 3 | 8 | (105, 85, 24) |
| 6 | 4 | food, 12 | 0 | 2 | 8 | (108, 70, 24) |
| 7 | 5 | food, 14 | 0 | 1 | 8 | (111, 54, 25) |

`days_left` is 0 throughout, and the response task stays at 0 of 12. `tasks` is `forge`,
`drill`, `response`, `informants` after every tick: `garrison` does not arrive. Next is 635. The log:

```
Day 3: Test Administrator made 3 progress on Forge
Day 3: The small riot has broken out.
Day 3: The riot froze work. Paying tasks will not advance tomorrow.
Day 4: The riot destroyed 8 Biologics.
Day 5: Test Administrator made 5 progress on Forge
Day 5: The riot injured Test Administrator, who cannot be assigned for 3 days.
Day 6: The riot destroyed 12 Biologics.
Day 7: The riot destroyed 14 Biologics.
```

**T11 (H6, H7). Food on days 1, 2 and 3, then put down.** Formed setup, small riot and
again large riot. Set seed 22 and tick three times. Then set the response task's progress to
1 below what it needs, assign `agent` to it, and tick once more.

| Size | Destroyed on Days 3, 4, 5 | Biologics after Days 3, 4, 5 | Resources after Day 6 | Next |
|---|---|---|---|---|
| small | 6, 8, 10 | 91, 81, 69 | (108, 67, 23) | 475 |
| large | 10, 12, 14 | 87, 73, 57 | (108, 55, 23) | 475 |

For the small riot the log is as follows. For the large one, the amounts and the word
`large` differ.

```
Day 3: The small riot has broken out.
Day 3: The riot destroyed 6 Biologics.
Day 4: The riot destroyed 8 Biologics.
Day 5: The riot destroyed 10 Biologics.
Day 6: Test Administrator made 2 progress on Put Down the Riot
Day 6: Task 'Put Down the Riot' completed!
Day 6: The small riot was put down after 3 days.
Day 6: NEW TASK: Court the Garrison is now available.
```

After Day 6 `threat` is `null`, `agent` is free, and `tasks` is `forge`, `drill`,
`informants`, `garrison`.

**T12 (H7). Too little food.** Formed setup, small riot and again large riot. Set Biologics
to "Start", set seed 22 and tick once. The day's income is 1 Biologics, so the stock at the
strike is Start - 3. The log is the outbreak line, then `Day 3: The riot destroyed <taken>
Biologics.` Next is 438.

| Size | Start | At the strike | Taken | Left |
|---|---|---|---|---|
| small | 9 | 6 | 6 | 0 |
| small | 8 | 5 | 5 | 0 |
| small | 3 | 0 | 0 | 0 |
| large | 13 | 10 | 10 | 0 |
| large | 12 | 9 | 9 | 0 |
| large | 3 | 0 | 0 | 0 |

**T13 (H7). Who is injured.** Formed setup, large riot. Assign `agent` to `forge` and
`second` to `response`. Set the seed and tick once.

| Seed | Index drawn | Injured | They were on | `forge` | `response` | Resources |
|---|---|---|---|---|---|---|
| 317 | 0 | `agent` | the paying task | 4, nobody | 3, `second` | (102, 98, 22) |
| 75 | 1 | `second` | the response task | 3, `agent` | 4, nobody | (101, 98, 20) |
| 627 | 2 | `third` | no task | 5, `agent` | 2, `second` | (103, 97, 21) |

The injured one has `injured_days` 3 and `current_task` `""`. The other two are unchanged.
`tasks` is `forge`, `drill`, `response`, `informants`.
The last log line is `Day 3: The riot injured <name>, who cannot be assigned for 3 days.`

Then tick three more times. `injured_days` is 2, 1 and 0. The riot destroys 12, 14 and 16
Biologics, so nobody else is injured. After each of Days 3, 4 and 5, assigning the injured
one to `forge`, `drill` or `response` returns `false` and changes nothing. After Day 6, first
check that Next is 824, 532 and 785 for the three seeds, then assign the injured one to
`forge`: it returns `true`.

**T14 (H7). Counting only the uninjured.** Formed setup, small riot. Set `injured_days` as
shown, before the tick takes 1 off. Set seed 39 and tick once.

| `injured_days` before: `agent`, `second`, `third` | Result | After | Next |
|---|---|---|---|
| 0, 0, 0 | `third` injured | 0, 0, 3 | 84 |
| 2, 0, 0 | `second` injured | 1, 3, 0 | 84 |
| 2, 0, 2 | `second` injured | 1, 3, 1 | 474 |
| 2, 2, 2 | nobody left: 6 Biologics destroyed | 1, 1, 1 | 474 |

In the last row Biologics are 91 and the second log line is
`Day 3: The riot destroyed 6 Biologics.` In the others Biologics are 97.

**T15 (H7). A freeze, the day it covers and the day after.** Formed setup, large riot. Assign
`agent` to `forge`, `second` to `drill` and `third` to `response`. Set seed 3 and tick three
times.

| After Day | `frozen_days` | `forge` | `drill` | `response` | Resources |
|---|---|---|---|---|---|
| 3 | 1 | 1 | 1 | 1 | (101, 98, 22) |
| 4, the frozen day | 0 | 1 | 2 | 3 | (104, 83, 22) |
| 5 | 0 | 4 | 3 | 6 | (107, 66, 24) |

All three stay on their tasks throughout, and `informants` comes last in `tasks`. Next is 294. The log:

```
Day 3: Test Administrator made 1 progress on Forge
Day 3: Second Administrator made 1 progress on Drill
Day 3: Third Administrator made 1 progress on Put Down the Riot
Day 3: The large riot has broken out.
Day 3: The riot froze work. Paying tasks will not advance tomorrow.
Day 4: Second Administrator made 1 progress on Drill
Day 4: Third Administrator made 2 progress on Put Down the Riot
Day 4: The riot destroyed 12 Biologics.
Day 5: Test Administrator made 3 progress on Forge
Day 5: Second Administrator made 1 progress on Drill
Day 5: Third Administrator made 3 progress on Put Down the Riot
Day 5: The riot destroyed 14 Biologics.
```

**T16 (H6, H7). Put down after one day, on a frozen day.** Formed setup, small riot. Set the
response task's progress to 5. Assign `agent` to `response` and `second` to `forge`. Set seed
1 and tick three times. The response task has 6 after Day 3, so the 5 from before the outbreak
counts. Resources after Day 5 are (107, 92, 22) and Next is 506. The log:

```
Day 3: Second Administrator made 8 progress on Forge
Day 3: Test Administrator made 1 progress on Put Down the Riot
Day 3: The small riot has broken out.
Day 3: The riot froze work. Paying tasks will not advance tomorrow.
Day 4: Test Administrator made 6 progress on Put Down the Riot
Day 4: Task 'Put Down the Riot' completed!
Day 4: The small riot was put down after 1 day.
Day 4: NEW TASK: Court the Garrison is now available.
Day 5: Second Administrator made 1 progress on Forge
```

**T17 (H7). Effect odds.** For each seed from 1 to 1000: formed setup, small riot, set the
seed, tick once. Food is destroyed 514 times, work is frozen 319 times and somebody is
injured 167 times.

### One at a time, and the end of the game

**T18 (H8). No second threat.** For each seed from 1 to 200, on a hungry day: formed setup,
small gang raid, with `days_left` 3 and Biologics 0. Set the seed and tick once. `threat` is
the same object, with `days_left` 2. `tasks` is `forge`, `drill`, `response`, `informants`, and
no line contains `THREAT`. Do the same with a small riot that has `days_left` 0 and `riot_days` set to 1:
`threat` is the same object, with `riot_days` 2.

**T19 (H8). Over long games.** For each seed from 1 to 50, make a new game with that seed and
tick 200 times with nobody assigned. Before each tick set Materials to 5000, and Biologics to
0 and 500 in turn, so that the game does not end. After every tick, `tasks` is `quota`,
`harvest`, `audit`, then `informants`, `garrison`, `nobles` and `response`, each at most once
and in the order they were added. `response` is there exactly if `threat` is set. `informants`
is there once a threat has formed, `garrison` once one is over, `nobles` once a tribute has been
paid. After the last tick all 50 games have `informants` and `nobles`, and 17 have `garrison`. In
the other 33 the first threat was a riot, which never ends because nobody answers it. After every
tick, at most
two subordinates have an `injured_days` of 1 or 2, which is why the "nobody uninjured" case
does not arise.

**T20 (H1). Famine stops the threat step.** Formed setup, small gang raid. Set Biologics to 0
and `population.hungry_days` to 2. Set seed 1 and tick once. The threat is still there with
`days_left` 1, `tasks` is still `forge`, `drill`, `response`, `informants`, and Next is 749. The log:

```
Day 3: The city went hungry. It needed 4 Biologics and had 1.
Day 3: FAMINE: The city has starved.
```

**T21 (H1, H5). A bandit raid on tribute day.** Formed setup, small bandit raid. Set
`tribute.days_until_due` to 1 and Materials to "Start". Set seed 1 and tick once. The day's
income is 1 Materials, and 30 are due. The log starts with these two lines:

```
Day 3: The small outland bandit raid struck and took 15 Materials.
Day 3: NEW TASK: Court the Garrison is now available.
```

| Start | Lines after them | Materials | `tribute.failed` | Next |
|---|---|---|---|---|
| 43 | `Day 3: WARNING: Failed to pay Imperial tribute! Consequences incoming...` | 29 | `true` | 749 |
| 44 | `Day 3: Imperial tribute of 30 Materials paid.`, then `Day 3: NEW TASK: Court the Noble Houses is now available.` | 0 | `false` | 730 |

### Informants, arriving tasks and the garrison

**T22 (H2). `form` with informants, every kind and size.** Call `Threat.form(rng, hungry, true)`
once on a new generator. The seeds, kinds, sizes and Next values are those of T2. `riot_days` is
0, and the generator's `state` equals that of a second one with the same seed after
`Threat.form(rng, hungry)`.

| `hungry` | Seed | Result | `days_left` | Next |
|---|---|---|---|---|
| `false` | 1 | `null` | | 790 |
| `false` | 144 | small `GANG_RAID` | 6 | 276 |
| `false` | 28 | large `GANG_RAID` | 7 | 170 |
| `false` | 122 | small `BANDIT_RAID` | 6 | 264 |
| `false` | 76 | large `BANDIT_RAID` | 7 | 189 |
| `false` | 13 | small `RIOT` | 6 | 431 |
| `false` | 105 | large `RIOT` | 7 | 749 |
| `true` | 1 | `null` | | 790 |
| `true` | 74 | small `GANG_RAID` | 6 | 743 |
| `true` | 28 | large `GANG_RAID` | 7 | 170 |
| `true` | 122 | small `BANDIT_RAID` | 6 | 264 |
| `true` | 150 | large `BANDIT_RAID` | 7 | 412 |
| `true` | 76 | small `RIOT` | 6 | 587 |
| `true` | 42 | large `RIOT` | 7 | 499 |

**T23 (H3). A countdown with informants.** Standard setup, with no tasks. Set `day` to 4,
resources to (100, 100, 20), `tribute.days_until_due` to 100 and `informant_days` to 15. Set the
seed, then tick until the threat has struck.

| Seed | Threat | `days_left` after Days 5, 6, ... | Strikes on | `informant_days` then | Resources then | Next |
|---|---|---|---|---|---|---|
| 63 | small gang raid | 6, 5, 4, 3, 2, 1 | Day 11 | 8 | (114, 66, 28) | 867 |
| 2 | large bandit raid | 7, 6, 5, 4, 3, 2, 1 | Day 12 | 7 | (87, 80, 25) | 66 |

`tasks` is `response`, `informants` before the strike and `informants`, `garrison` after it. The
logs:

```
Day 5: THREAT: A small underhive gang raid is forming. It strikes in 6 days.
Day 5: NEW TASK: Informant Network is now available.
Day 11: The small underhive gang raid struck and took 15 Biologics.
Day 11: NEW TASK: Court the Garrison is now available.
```

```
Day 5: THREAT: A large outland bandit raid is forming. It strikes in 7 days.
Day 5: NEW TASK: Informant Network is now available.
Day 12: The large outland bandit raid struck and took 30 Materials.
Day 12: NEW TASK: Court the Garrison is now available.
```

Do both again with `informant_days` 2. They run out on Day 6, during the countdown.
`informant_days` is 0 at the end, and everything else is the same.

**T24 (H2). Informants on their last days.** Standard setup, with no tasks. Set `informant_days`
as shown, set the seed and tick once.

| Seed | `informant_days` before | After | `days_left` | Resources | Next |
|---|---|---|---|---|---|
| 63 | 1 | 0 | 3 | (52, 27, 20) | 588 |
| 63 | 2 | 1 | 6 | (52, 27, 20) | 588 |
| 2 | 1 | 0 | 4 | (52, 28, 20) | 781 |
| 2 | 2 | 1 | 7 | (52, 28, 20) | 781 |

The log is the forming line with that number of days, then the arrival of `Informant Network`.
For the second row:

```
Day 2: THREAT: A small underhive gang raid is forming. It strikes in 6 days.
Day 2: NEW TASK: Informant Network is now available.
```

Then, for each seed from 1 to 500, tick one state with `informant_days` 0 and another with 15,
both from the standard setup with no tasks. The generators' `state` and the resources are equal,
and a threat formed in both or in neither.

**T25 (H2, H5). The first threat and the second.** Standard setup, with no tasks. Set seed 1479
and tick five times.

| After Day | `tasks` |
|---|---|
| 2, 3, 4 | `response`, `informants` |
| 5 | `informants`, `garrison` |
| 6 | `informants`, `garrison`, `response` |

`threat` is a small bandit raid with `days_left` 3. Resources are (46, 17, 24) and Next is 270.
The log:

```
Day 2: THREAT: A small outland bandit raid is forming. It strikes in 3 days.
Day 2: NEW TASK: Informant Network is now available.
Day 5: The small outland bandit raid struck and took 15 Materials.
Day 5: NEW TASK: Court the Garrison is now available.
Day 6: THREAT: A small outland bandit raid is forming. It strikes in 3 days.
```

**T26 (H4, H5, H6). Where the arrival of `garrison` falls.** Formed setup. Assign `agent` to
`response` and `second` to `informants`, which comes after it in `tasks`.

*Averted.* Small gang raid, with `days_left` 2 and `response` at progress 11. Set seed 1 and tick
once. Resources are (102, 97, 20) and Next is 588. The log:

```
Day 3: Test Administrator made 4 progress on Stop the Gang Raid
Day 3: Task 'Stop the Gang Raid' completed!
Day 3: The small underhive gang raid was averted.
Day 3: Second Administrator made 9 progress on Informant Network
Day 3: NEW TASK: Court the Garrison is now available.
```

*A raid that struck.* Small gang raid. Set seed 1 and tick once. Resources are (102, 82, 20) and
Next is 130. The log:

```
Day 3: Test Administrator made 4 progress on Stop the Gang Raid
Day 3: Second Administrator made 9 progress on Informant Network
Day 3: The small underhive gang raid struck and took 15 Biologics.
Day 3: NEW TASK: Court the Garrison is now available.
```

In both, `tasks` is `forge`, `drill`, `informants`, `garrison`, with `informants` at progress 9 and
`second` still on it.

*A riot.* Small riot. Set seed 22 and tick once. The riot has broken out, `tasks` is `forge`,
`drill`, `response` at progress 1 and `informants` at progress 3, and resources are (101, 97, 21):
nothing has arrived. Set `response` to progress 11 and tick once more. `tasks` is `forge`, `drill`,
`informants` at progress 7 with `second` on it, and `garrison`. Resources are (104, 95, 21) and
Next is 65. The log:

```
Day 3: Test Administrator made 1 progress on Put Down the Riot
Day 3: Second Administrator made 3 progress on Informant Network
Day 3: The small riot has broken out.
Day 3: The riot froze work. Paying tasks will not advance tomorrow.
Day 4: Test Administrator made 2 progress on Put Down the Riot
Day 4: Task 'Put Down the Riot' completed!
Day 4: The small riot was put down after 1 day.
Day 4: Second Administrator made 4 progress on Informant Network
Day 4: NEW TASK: Court the Garrison is now available.
```

**T27 (H2, H4, H9). Averted, informants active and a new threat, all on one day.** Formed setup,
small gang raid, with `days_left` 2. Set `response` to progress 11 and `informants` to progress 9.
Assign `agent` to `response` and `second` to `informants`. Set seed 29 and tick once. The log:

```
Day 3: Test Administrator made 2 progress on Stop the Gang Raid
Day 3: Task 'Stop the Gang Raid' completed!
Day 3: The small underhive gang raid was averted.
Day 3: Second Administrator made 4 progress on Informant Network
Day 3: Task 'Informant Network' completed! Informants are active for 15 days.
Day 3: NEW TASK: Court the Garrison is now available.
Day 3: THREAT: A large outland bandit raid is forming. It strikes in 7 days.
```

`threat` has `days_left` 7 and `informant_days` is 15. `tasks` is `forge`, `drill`, `informants`,
`garrison`, `response`, all at progress 0 with nobody on them. Everyone is free. Resources are
(103, 97, 21) and Next is 127.

**T28 (H4). The garrison averts a raid.** Formed setup, small gang raid: the strike is due in the
next tick. Add `garrison`, and set `soldiers_favours` to 1 and `response` to progress 3. Assign
`agent` to `response` and `second` to `forge`. Set seed 1 and call in the garrison.

At once: `threat` is `null`, `tasks` is `forge`, `drill`, `informants`, `garrison`, `agent` is free,
`second` is still on `forge`, `soldiers_favours` is 0, `completed_tasks` is empty and resources are
(100, 100, 20). Then tick once: no strike, and nothing forms. Resources are (101, 98, 21) and Next
is 52. The log, whose first three lines are there before the tick:

```
Day 2: A soldiers' favour was called in. The garrison made 12 progress on Stop the Gang Raid.
Day 2: Task 'Stop the Gang Raid' completed!
Day 2: The small underhive gang raid was averted.
Day 3: Second Administrator made 8 progress on Forge
```

**T29 (H4, H6, H7). The garrison puts down a riot.** Formed setup, small riot. Add `garrison` and
set `soldiers_favours` to 1. Assign `agent` to `response` and `second` to `forge`. Set seed 2 and
tick once. The riot has broken out, with `riot_days` 1, and `response` is at 4 of 12. Call in the
garrison.

At once: `threat` is `null`, `tasks` is `forge`, `drill`, `informants`, `garrison`, `agent` is free
and `second` is still on `forge`. `frozen_days` is still 1, and resources are (101, 97, 21). Then
tick once more. The freeze still covers that day, so `forge` stays at 1, and `frozen_days` is 0
after it. The forming check is made and a large gang raid forms, with `days_left` 4. `tasks` is
`forge`, `drill`, `informants`, `garrison`, `response`. Resources are (102, 94, 23) and Next is 570.
The log:

```
Day 3: Second Administrator made 1 progress on Forge
Day 3: Test Administrator made 4 progress on Put Down the Riot
Day 3: The small riot has broken out.
Day 3: The riot froze work. Paying tasks will not advance tomorrow.
Day 3: A soldiers' favour was called in. The garrison made 12 progress on Put Down the Riot.
Day 3: Task 'Put Down the Riot' completed!
Day 3: The small riot was put down after 1 day.
Day 4: THREAT: A large underhive gang raid is forming. It strikes in 4 days.
```

**T30 (H4, H5, H6). The garrison falls short.** Formed setup. Add `garrison`, and set
`soldiers_favours` to 1 and `response` to progress 5. Make the assignments below, set seed 22 and
call in the garrison. `threat` is the same object with `days_left` 1, and `response` is at 17 of 24
with its workers. Then tick once.

*Large bandit raid, `agent` then `second` on `response`.* The raid strikes. `threat` is `null`,
`tasks` is `forge`, `drill`, `informants`, `garrison`, and both workers are free. Resources are
(71, 97, 21) and Next is 438. `garrison` was there already, so there is no arrival line. The log:

```
Day 2: A soldiers' favour was called in. The garrison made 12 progress on Stop the Bandit Raid.
Day 3: Test Administrator made 1 progress on Stop the Bandit Raid
Day 3: Second Administrator made 3 progress on Stop the Bandit Raid
Day 3: The large outland bandit raid struck and took 30 Materials.
```

*Large riot, `agent` on `response`.* The riot breaks out. `threat` is the same object with
`riot_days` 1, and `response` is at 18 of 24 with `agent` on it. Resources are (102, 88, 20) and
Next is 58. The log:

```
Day 2: A soldiers' favour was called in. The garrison made 12 progress on Put Down the Riot.
Day 3: Test Administrator made 1 progress on Put Down the Riot
Day 3: The large riot has broken out.
Day 3: The riot destroyed 10 Biologics.
```

**T31 (H8). Garrison calls over long games.** Play the 50 games of T19 again. After every fifth
tick, if `threat` is set, set `soldiers_favours` to 1 and call in the garrison. The checks of T19 on
`tasks` hold after every tick and straight after every call. In all, 1142 calls are made and 855 of
them end the threat. After the last tick all 50 games have `garrison`.

### Tests that break

With the Stage D rules in place these fifteen existing methods in `tests/test_threats.gd` fail,
because a line or a task now arrives. No draw, resource value or Next value changes in any of them.

| Method | What changes |
|---|---|
| `test_t4_forming_within_a_day` | log, `tasks` |
| `test_t4_forming_on_a_hungry_day` | log |
| `test_t6_the_countdown` | logs, `tasks` before and after the strike |
| `test_t7_averted_on_the_last_possible_day` | logs, `tasks` each day and at the end |
| `test_t8_a_new_threat_on_the_day_one_is_averted` | log, `tasks`; the response task is now the fifth, at index 4 |
| `test_t9_what_a_raid_takes` | logs, `tasks` |
| `test_t10_a_riot_of_several_days` | `tasks` |
| `test_t11_food_on_three_days_then_put_down` | logs, `tasks` |
| `test_t13_who_is_injured` | `tasks` |
| `test_t15_a_freeze_and_the_day_after` | `tasks` |
| `test_t16_put_down_after_one_day` | log |
| `test_t18_no_second_threat` | `tasks` |
| `test_t19_over_long_games` | `tasks`; the response task is no longer always last |
| `test_t20_famine_stops_the_threat_step` | `tasks` |
| `test_t21_a_bandit_raid_on_tribute_day` | logs |

These eight still pass unchanged: `test_t1_constants`, `test_t2_form_every_kind_and_size`,
`test_t2_thresholds`, `test_t3_odds`, `test_t5_draws_by_hand`, `test_t12_too_little_food`,
`test_t14_counting_only_the_uninjured` and `test_t17_effect_odds`.

## Open questions

The owner has not made these choices. Each has a default, so none blocks the builder.

1. **Where does the threat step fall in the day?** Default: after the meal and before
   tribute. A bandit raid can then cause a missed tribute the same day, while a gang raid
   can only make the next day hungry.
2. **Does a riot have its first effect on the strike day?** Default: yes. "Each day it lasts"
   then includes the first.
3. **Can a new threat form on the day one is averted or a riot is put down?** Default: yes,
   by the ordinary check. After a garrison call the next check is the next day's, because that
   day's threat step is already over.
4. **Can a new threat form on the day a raid strikes?** Default: no. The next check is the
   next day's.
5. **Can busy subordinates be moved to a response task?** Default: yes. They leave their
   task, whose progress stays. Every other assignment of a busy subordinate is still refused.
   `tasks.md` owns the rule.
6. **Wording.** Default: the names and log lines in H2 and H9. The freeze line says
   `tomorrow`, which is right only while `FREEZE_DAYS` is 1. The forming line shows the longer
   time with informants but does not say why it is longer.
7. **What happens on an injury day with nobody uninjured?** Default: food is destroyed
   instead. Normal play cannot reach this (H7).
8. **Do informants change a threat that is already announced?** Default: no, neither when they
   become active nor when they run out. `favours.md` has the same default.
9. **When in the day does `Court the Garrison` arrive?** Default: after all the day's task work if
   the threat ended by work, and straight after the strike line if a raid struck. `favours.md` has
   the same default.
10. **Does a work freeze stop the tasks that arrive in Stage D?** Default: no. It stops paying
    tasks only. `favours.md` has the same default.
