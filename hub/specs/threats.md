# Threats

Raids and riots form, are announced with a countdown, and strike unless the
player's subordinates finish a Security task in time. A raid strikes once and
leaves. A riot breaks out and does harm every day until it is put down.

**Authority.** These are new rules, not ports; nothing here comes from
`reference/`. "Decisions" below means "Stage C" in `hub/decisions.md`, followed by
the entry's name. "Roadmap" means the acceptance lines under "Stage C" in
`hub/roadmap.md`, followed by the line's first words. A rule marked "default" is
this stage's working choice and is listed under "Open questions".

This spec owns when threats form, count down, strike and end, what they do, their
log lines, and the twenty Stage C constants. Related specs:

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
- The player can put any number of subordinates on that task, including ones who are
  busy elsewhere. (Decisions, "Several subordinates may share a response task")
- If the task is finished in time, the threat is gone and everyone on it is free.
  There is no other reward. (Decisions, "Averting a threat is its own reward")
- If not, a raid takes Biologics or Materials once and is gone, along with its task.
  (Decisions, "Raids strike once and leave")
- A riot instead breaks out. Each day it destroys food, freezes paying work for the
  next day, or injures a subordinate, until its task is finished. (Decisions, "Riots
  last until put down")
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
| `static form(rng: RandomNumberGenerator, hungry: bool) -> Threat` | The daily check (H2). Returns `null` if nothing forms |

Other fields this spec uses:

| Field | Meaning |
|---|---|
| `GameState.threat: Threat` | The one threat, or `null`. `null` in a new game |
| `GameState.frozen_days: int` | Days of paying work still to be lost. 0 in a new game |
| `Subordinate.injured_days: int` | Days until they can be assigned again. 0 when uninjured |
| `SimTask.is_response: bool` | `true` only for the response task |

`form` writes no log line, adds no task and changes nothing but the generator.
`GameState` does the rest of the threat step.

## The balance numbers

`Balance` (`scripts/sim/balance.gd`) gains exactly these twenty constants.
(Decisions, "The numbers"; Roadmap, "Every number above")

| Constant | Value | Meaning |
|---|---|---|
| `THREAT_CHANCE` | 0.08 | Chance that a threat forms on a day with a full meal |
| `THREAT_CHANCE_HUNGRY` | 0.24 | The same chance on a hungry day |
| `RIOT_SHARE` | 0.5 | Share of new threats that are riots, on a day with a full meal |
| `RIOT_SHARE_HUNGRY` | 0.75 | The same share on a hungry day |
| `GANG_SHARE` | 0.5 | Share of raids that are gang raids. The rest are bandit raids |
| `LARGE_SHARE` | 0.3 | Share of threats that are large |
| `WARNING_DAYS_SMALL` | 3 | `days_left` of a new small threat |
| `WARNING_DAYS_LARGE` | 4 | `days_left` of a new large threat |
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

### H2. Forming

`GameState` calls `Threat.form(rng, hungry)`, with `hungry` `true` when
`population.hungry_days` is above 0. That day's meal has already been eaten, so
"hungry" means today. (Decisions, "Riots follow hunger")

`form` makes these draws, in this order. Every comparison is "below".
(Roadmap, "At most one threat" and "A new threat is")

1. `randf()` below `THREAT_CHANCE`, or `THREAT_CHANCE_HUNGRY` if hungry: a threat
   forms. Otherwise return `null` and make no more draws.
2. `randf()` below `RIOT_SHARE`, or `RIOT_SHARE_HUNGRY` if hungry: a riot. Otherwise a
   raid.
3. For a raid only, `randf()` below `GANG_SHARE`: a gang raid. Otherwise a bandit raid.
4. `randf()` below `LARGE_SHARE`: large. Otherwise small.

`days_left` is `WARNING_DAYS_LARGE` or `WARNING_DAYS_SMALL`, and `riot_days` is 0.

If a threat formed, then in the same step `GameState`:

1. sets `threat`;
2. logs the forming line (H9);
3. adds the response task to the end of `tasks`. (Roadmap, "Each threat adds")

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

On the day a threat forms it shows its full 3 or 4 days. Each later threat step takes
1 off `days_left`. If that leaves it above 0, nothing else happens: no log line and no
draws. In the step that reaches 0, the threat strikes. (Roadmap, "A threat is
announced"; Decisions, "Threats count down")

The strike comes after that day's task work, so the workers get as many days of work
as the warning says:

| Announced on Day 5 | Days of work | Strikes on |
|---|---|---|
| Small | 6, 7, 8 | Day 8 |
| Large | 6, 7, 8, 9 | Day 9 |

### H4. Averting a threat

If the response task is finished while `riot_days` is 0, the threat is averted.
(Roadmap, "Each threat adds"; Decisions, "Averting a threat is its own reward")

- It happens during task work: `threat` becomes `null`, everyone on the task is freed,
  the completed line and then the averted line are logged (H9), and the task leaves
  `tasks` with that day's finished tasks. It is not added to `completed_tasks`.
- Finishing on the strike day itself is in time.
- That day's threat step finds no threat, so it makes the ordinary forming check. A
  new threat can be announced the same day. (Default, open question 3)

### H5. A raid strikes

(Roadmap, "A raid that strikes"; Decisions, "Raids strike once and leave")

1. It takes up to `RAID_LOSS_LARGE` or `RAID_LOSS_SMALL` with
   `resources.take_up_to`: Biologics for a gang raid, Materials for a bandit raid. If
   there is less, it takes all there is. The other stockpiles do not change.
2. The strike line is logged with the amount taken, even if that is 0.
3. `threat` becomes `null`, the response task is removed from `tasks` with its progress
   lost, and everyone on it is freed. It is not added to `completed_tasks`.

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
- There is no limit on how long a riot lasts. Only finishing the task ends it.

**Putting it down.** If the response task is finished while `riot_days` is above 0, the
same things happen as in H4, but the line is the put-down line. Its day count is
`riot_days` as it stands, which is the number of days that had an effect. That day has
no effect of its own, and its threat step makes the forming check.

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
  their workers stay on them. The audit and the response task advance as usual.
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
to start"; Roadmap, "At most one threat")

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
- The averted and put-down lines come straight after the ordinary
  `Task '<task name>' completed!` line.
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
  rows.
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

## How to test

Tests go in `tests/test_threats.gd`, a new file. They need no scene. They use only the
names in "Class shape", so how the threat step is split into functions is up to the
builder.

Every seeded value was produced in Godot 4.8 stable by a throwaway copy of the
simulation with these rules. Expected values are for today's numbers in `Balance`: if
the owner tunes one, the tests that depend on it change with it.

**Conventions**

- "Seed N" means setting `seed = N` on the generator.
- Resources are written as (Materials, Biologics, Minerals).
- "Next" is what `rng.randi_range(1, 1000)` returns straight after the last step. It
  fails if a draw was missed or added.
- No random event happens in any test with a log, so no test depends on the event list,
  except T5's event draws.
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
   and the threat and its task exist.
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
tick once. The log is the one forming line for day 2, for example
`Day 2: THREAT: A small underhive gang raid is forming. It strikes in 3 days.` `tasks`
holds only the response task, which matches the table in H2 with progress 0 and nobody
on it.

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

After the strike `threat` is `null` and `tasks` is empty. The logs are:

```
Day 5: THREAT: A small underhive gang raid is forming. It strikes in 3 days.
Day 8: The small underhive gang raid struck and took 15 Biologics.
```

```
Day 5: THREAT: A large outland bandit raid is forming. It strikes in 4 days.
Day 9: The large outland bandit raid struck and took 30 Materials.
```

"Next" shows that the countdown days and the strike day made no forming check.

**T7 (H3, H4). Averted on the last possible day.** Standard setup, with no tasks. Set
`day` to 4, set the seed and tick once. Assign the workers to `response`, then tick to the
strike day.

*Small:* seed 300, worker `agent`. Progress after Days 6 and 7 is 5 and 10. After Day 8,
resources are (55, 20, 23) and Next is 670. The log:

```
Day 5: THREAT: A small riot is forming. It strikes in 3 days.
Day 6: Test Administrator made 5 progress on Put Down the Riot
Day 7: Test Administrator made 5 progress on Put Down the Riot
Day 8: Test Administrator made 4 progress on Put Down the Riot
Day 8: Task 'Put Down the Riot' completed!
Day 8: The small riot was averted.
```

*Large:* seed 4188, workers `agent` then `second`. Progress after Days 6, 7 and 8 is 3, 11
and 19. After Day 9, resources are (60, 18, 25) and Next is 64. The log is the forming line
for Day 5, `Day 5: THREAT: A large underhive gang raid is forming. It strikes in 4 days.`,
then two progress lines on `Stop the Gang Raid` for each of Days 6 to 9, with `agent` first
(2 and 1; 5 and 3; 1 and 7; 3 and 10), then:

```
Day 9: Task 'Stop the Gang Raid' completed!
Day 9: The large underhive gang raid was averted.
```

In both, `threat` is `null`, `tasks` and `completed_tasks` are empty, and the workers'
`current_task` is `""`.

**T8 (H4). A new threat on the day one is averted.** Formed setup, small gang raid, with
`days_left` 2. Set the response task's progress to 11 and assign `agent`. Set seed 215 and
tick once. The log:

```
Day 3: Test Administrator made 2 progress on Stop the Gang Raid
Day 3: Task 'Stop the Gang Raid' completed!
Day 3: The small underhive gang raid was averted.
Day 3: THREAT: A large outland bandit raid is forming. It strikes in 4 days.
```

`threat` is the new one, with `days_left` 4. The only response task is
`Stop the Bandit Raid`, 0 of 24, with nobody on it. `agent` is free. Resources are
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
In every case Next is 926, `threat` is `null`, `tasks` is `forge` and `drill`,
`completed_tasks` is empty, `agent` is free, and the log is two lines, for example:

```
Day 3: Test Administrator made 4 progress on Stop the Gang Raid
Day 3: The small underhive gang raid struck and took 15 Biologics.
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

`days_left` is 0 throughout, and the response task stays at 0 of 12. Next is 635. The log:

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
```

After Day 6 `threat` is `null`, `agent` is free, and `tasks` is `forge` and `drill`.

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

All three stay on their tasks throughout. Next is 294. The log:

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
Day 5: Second Administrator made 1 progress on Forge
```

**T17 (H7). Effect odds.** For each seed from 1 to 1000: formed setup, small riot, set the
seed, tick once. Food is destroyed 514 times, work is frozen 319 times and somebody is
injured 167 times.

### One at a time, and the end of the game

**T18 (H8). No second threat.** For each seed from 1 to 200, on a hungry day: formed setup,
small gang raid, with `days_left` 3 and Biologics 0. Set the seed and tick once. `threat` is
the same object, with `days_left` 2. There is one response task, and no line contains
`THREAT`. Do the same with a small riot that has `days_left` 0 and `riot_days` set to 1:
`threat` is the same object, with `riot_days` 2.

**T19 (H8). Over long games.** For each seed from 1 to 50, make a new game with that seed and
tick 200 times with nobody assigned. Before each tick set Materials to 5000, and Biologics to
0 and 500 in turn, so that the game does not end. After every tick, `tasks` holds one response
task, in last place, if `threat` is set, and none if it is `null`. After every tick, at most
two subordinates have an `injured_days` of 1 or 2, which is why the "nobody uninjured" case
does not arise.

**T20 (H1). Famine stops the threat step.** Formed setup, small gang raid. Set Biologics to 0
and `population.hungry_days` to 2. Set seed 1 and tick once. The threat is still there with
`days_left` 1, its task is still in `tasks`, and Next is 749. The log:

```
Day 3: The city went hungry. It needed 4 Biologics and had 1.
Day 3: FAMINE: The city has starved.
```

**T21 (H1, H5). A bandit raid on tribute day.** Formed setup, small bandit raid. Set
`tribute.days_until_due` to 1 and Materials to "Start". Set seed 1 and tick once. The day's
income is 1 Materials, and 30 are due. The first log line is
`Day 3: The small outland bandit raid struck and took 15 Materials.`

| Start | Second and last line | Materials | `tribute.failed` | Next |
|---|---|---|---|---|
| 43 | `Day 3: WARNING: Failed to pay Imperial tribute! Consequences incoming...` | 29 | `true` | 749 |
| 44 | `Day 3: Imperial tribute of 30 Materials paid.` | 0 | `false` | 730 |

## Open questions

The owner has not made these choices. Each has a default, so none blocks the builder.

1. **Where does the threat step fall in the day?** Default: after the meal and before
   tribute. A bandit raid can then cause a missed tribute the same day, while a gang raid
   can only make the next day hungry.
2. **Does a riot have its first effect on the strike day?** Default: yes. "Each day it lasts"
   then includes the first.
3. **Can a new threat form on the day one is averted or a riot is put down?** Default: yes,
   by the ordinary check.
4. **Can a new threat form on the day a raid strikes?** Default: no. The next check is the
   next day's.
5. **Can busy subordinates be moved to a response task?** Default: yes. They leave their
   task, whose progress stays. Every other assignment of a busy subordinate is still refused.
   `tasks.md` owns the rule.
6. **Wording.** Default: the names and log lines in H2 and H9. The freeze line says
   `tomorrow`, which is right only while `FREEZE_DAYS` is 1.
7. **What happens on an injury day with nobody uninjured?** Default: food is destroyed
   instead. Normal play cannot reach this (H7).
