# Tasks

A task is a piece of work in one governance area. The player assigns
subordinates to it and it advances once per day. When it is finished, everyone on
it is free again. There are four kinds:

- A **paying** task then adds its payout to the stockpile and starts again from 0.
- A **granting** task gives informants or a favour instead, and also starts again from 0.
  The three granting tasks are not there on Day 1. They arrive as the game goes on.
- The **response task** exists only while a threat does. Finishing it ends the threat.
- A **plain** task does none of these, and is over for good. The audit is the only one.

**Authority.** The Godot game is the authority on its own behaviour. Rules marked
"Stage B", "Stage C" or "Stage D" come from that section of `hub/decisions.md`, followed
by the entry's name. "Roadmap, Stage C" and "Roadmap, Stage D" mean the acceptance lines
under that stage in `hub/roadmap.md`, followed by the line's first words. The other rules came from
`reference/grimdark_system_admin.py`, which is now only a record. The function names
in brackets say where each of those rules was read. A rule marked "default" is a
choice listed under "Open questions".

Related specs:

- `threats.md`: when a threat forms and strikes, who is injured, when work freezes,
  the log lines of all of these, and the table of Stage C constants.
- `favours.md`: what informants and favours do, the banks, calling a favour in, and the
  table of Stage D constants.
- `imperial-tribute.md`: when a tribute is paid, which makes a granting task arrive.
- `dice-pools.md` and `subordinates.md`: the roll, the need bonus, the
  governance areas and the subordinate's fields, `injured_days` included.
- `resources.md`: the stockpile that a payout goes into.
- `daily-tick.md`: where task work falls within the day.
- `main-screen.md`: screen layout and wording.

## What the player sees

- A new game starts with three active tasks and nobody assigned: Foundry Quota,
  Hydroponics Harvest and Test Action: Administrative Audit. (Stage B, "The starting
  task list"; Roadmap, Stage D, "A new game shows only")
- Three Intelligence tasks appear later, each at the end of the list and with a log line:
  Informant Network when the first threat forms, Court the Garrison when the first threat
  is over, and Court the Noble Houses when the first tribute is paid. They never leave the
  list again. (Stage D, "Complexity deepens as the game goes on"; Roadmap, Stage D, "A new
  game shows only")
- Each active task shows its name, area, progress, required progress, percentage
  and description, and who is assigned if anyone is. (`GDSAGui._update_tasks`)
- When a threat forms, a Security task to stop it appears at the end of the list. It
  goes when it is finished or when a raid strikes. While a riot lasts, it stays.
  (Stage C, "Threats count down", "Raids strike once and leave" and "Riots last until
  put down")
- The player picks a subordinate and a task and presses Assign. A message says
  whether it worked. If it was refused, the message does not say why.
  (`GDSAGui._assign_task`)
- Several subordinates can work on the same paying task, on the same granting task, and on
  the response task. The audit takes only one. (Stage B, "Several subordinates may work the
  same paying task"; Stage C, "Several subordinates may share a response task"; Roadmap,
  Stage D, "All three are Intelligence tasks")
- While 2 soldiers' favours are banked, nobody can be put on Court the Garrison. The same
  goes for nobles' favours and Court the Noble Houses. Informant Network is never refused
  for this reason, also while informants are active. (Roadmap, Stage D, "Finishing `Court the
  Garrison`" and "Finishing `Informant Network`")
- Assigning a busy subordinate to the response task moves them there at once. The task
  they left keeps its progress and its other workers. A busy subordinate cannot be
  given any other task. (Default, open question 1)
- An injured subordinate cannot be given any task. (Stage C, "Injury is temporary")
- The choices include every subordinate and every active task, even busy or injured
  subordinates and taken tasks. (`GDSAGui._update_comboboxes`)
- Each day the log says how much progress each subordinate made, and when a task
  completes. For a paying task, that line also names the payout, and for a granting task
  what it gave. For the response task, the next line says how the threat ended. (Stage B, "Tasks pay out and
  repeat"; Roadmap, Stage C, "Each threat adds")
- On a day when work is frozen, the paying tasks do not move and the log has no lines
  about them. Their workers stay on them and go on the day after. The audit, the response
  task and the granting tasks go on as usual. (Roadmap, Stage C, "A work freeze"; for
  granting tasks a default, open question 17)
- A finished paying or granting task stays in the list at 0%, with nobody assigned, ready to
  be assigned again. Nobody goes back to it by themselves. (Stage B, "Tasks pay out
  and repeat"; Roadmap, Stage D, "All three are Intelligence tasks")
- Each time Court the Noble Houses is finished, it needs 10 more progress the next time.
  (Stage D, "The nobles' favour has two uses")
- A finished audit or response task leaves the active list. The completed list is
  not shown anywhere; the log is the only record the player sees.
  (`GDSAGui._update_tasks`)
- The player cannot cancel or create a task, or take a subordinate off a task other
  than by moving them to the response task.

## Rules

### K1. Fields

`SimTask` extends `RefCounted` and lives in `scripts/sim/sim_task.gd`. (`Task`)

| Field | Type in Godot | Default | Meaning |
|---|---|---|---|
| `id` | `String` | set at creation | Internal id. The player never sees it |
| `name` | `String` | set at creation | Display name |
| `area` | `Subordinate.GovernanceArea` | set at creation | Which pool is rolled |
| `progress` | `int` | `0` | Progress so far |
| `required_progress` | `int` | `10` | Progress needed |
| `assigned_subordinates` | `Array[String]` | empty, meaning nobody | The workers' ids, in the order they were assigned |
| `description` | `String` | `""` | Text shown to the player |
| `duration_ticks` | `int` | `-1`, meaning skill-based | Days needed, for a duration-based task |
| `payout_type` | `int` | `-1`, meaning none | A `ResourceStockpile.ResourceType`: what the task pays |
| `payout_amount` | `int` | `0` | How much it pays each time it is finished |
| `is_response` | `bool` | `false` | `true` only for the response task |
| `grant` | `SimTask.Grant` | `NONE` | What a granting task gives each time it is finished |

`SimTask` has `enum Grant { NONE, INFORMANTS, SOLDIERS_FAVOUR, NOBLES_FAVOUR }`, in that
order. (Stage D, "Favours, not standing" and "Informants give earlier warning of threats")

- A **paying** task is one with `payout_amount` above 0. Nothing else decides it.
  (Stage B, "Tasks pay out and repeat")
- The **response task** is the one with `is_response` `true`. Nothing else decides it:
  not its id, its name or its area. (Stage C, "Threats count down")
- A **granting** task is one whose `grant` is not `NONE`. Nothing else decides it. It has no
  payout, so it is not a paying task. (Roadmap, Stage D, "All three are Intelligence tasks")
- A task has at most one of a payout, `is_response` and a grant. A task with none of them is
  plain.
- `required_progress` is fixed at creation, with one exception: that of the nobles' task goes
  up each time it is finished (K8).
- An id is never in `assigned_subordinates` twice.
- Tasks and subordinates have ids as well as names. `assigned_subordinates` and
  the subordinate's `current_task` hold ids. (`hub/decisions.md`, "Display names
  and internal ids are distinct")
- `duration_ticks` and `payout_type` use `-1` for "none", because a GDScript `int`
  cannot be null.

### K2. Kinds of task

**What finishing it does.** Four kinds:

| Kind | Which | Workers | When it is finished | On a frozen day |
|---|---|---|---|---|
| Paying | `payout_amount` above 0 | any number | pays, goes back to 0 and stays in `tasks` | skipped |
| Granting | `grant` is not `NONE` | any number | gives informants or a favour, goes back to 0 and stays in `tasks` | advances |
| Response | `is_response` is `true` | any number | ends the threat and leaves `tasks`; not listed as completed | advances |
| Plain | none of these | one | moves to `completed_tasks` | advances |

(Stage B, "Tasks pay out and repeat" and "Several subordinates may work the same paying
task"; Stage C, "Several subordinates may share a response task" and "Averting a threat
is its own reward"; Roadmap, Stage C, "A work freeze"; Roadmap, Stage D, "All three are
Intelligence tasks". That a granting task advances on a frozen day is a default, open
question 17)

**How it advances.** Two ways:
(`Task`, `GameState.add_task`, `GameState.advance_tick`)

| Way | `duration_ticks` | Progress per worker per tick | Random draws |
|---|---|---|---|
| Skill-based | `-1` | That worker's `roll_for_area` for the task's `area` | Those of the roll |
| Duration-based | 0 or more | Exactly 1 | None |

A duration-based task never calls `roll_for_area`, so dice and the need bonus
have no effect on it.

A paying, granting or plain task can advance either way. In play, the two paying tasks are
skill-based, the audit is duration-based, the response task is skill-based and rolls
Security, and the three granting tasks are skill-based and roll Intelligence. (Stage D,
"Diplomacy uses Intelligence dice"; Roadmap, Stage D, "All three are Intelligence tasks")

### K3. Creating a task

`GameState.add_task(id, name, area, required_progress = 10, description = "",
duration_ticks = -1, payout_type = -1, payout_amount = 0, is_response = false,
grant = SimTask.Grant.NONE)` creates a task and appends it to the end of `tasks`.
(`GameState.add_task`; the two payout arguments are Stage B, `is_response` is Stage C, `grant`
is Stage D) `SimTask.new` takes the same arguments in the same order.

- `grant` is a new tenth argument, after all the present ones. Their order and
  defaults do not change, so no present call changes.
- If a duration is given, `required_progress` is set to the duration, and any
  `required_progress` passed in is ignored.
- The new task has progress 0 and nobody assigned.
- Nothing is logged and no draws are made.
- The caller must give each task a different id, and must give a paying task a
  valid `payout_type`. A response task must have no payout and no duration. A granting
  task must have no payout and not be a response task. None of this is checked.

**The response task.** When a threat forms, the threat step adds its task with
`add_task`, at the end of `tasks`. With the first threat, `informants` arrives straight
after it and is then the last. (Roadmap, Stage C, "Each threat adds";
`threats.md`, H2)

| Threat | `name` | `description` |
|---|---|---|
| `GANG_RAID` | Stop the Gang Raid | Hunt down the underhive gang before it raids the Biologics stores |
| `BANDIT_RAID` | Stop the Bandit Raid | Drive off the outland bandits before they raid the Materials stores |
| `RIOT` | Put Down the Riot | Restore order in the streets |

- The `id` is `response`, the area is Security and `is_response` is `true`. The
  duration and payout arguments keep their defaults.
- `required_progress` is `Balance.RESPONSE_PROGRESS_SMALL` (12) for a small threat and
  `Balance.RESPONSE_PROGRESS_LARGE` (24) for a large one.
- The descriptions have no full stop and give no numbers or size. The riot's is true
  before and after it breaks out. (Default, open question 6)

**The granting tasks.** (Stage D, "Informants give earlier warning of threats", "Two factions
to start" and "Diplomacy uses Intelligence dice"; the numbers: Roadmap, Stage D, "Finishing
`Informant Network`" and "Finishing `Court the Garrison`")

| `id` | `name` | `required_progress` when it arrives | `grant` |
|---|---|---|---|
| `informants` | Informant Network | `Balance.INFORMANT_PROGRESS` (10) | `INFORMANTS` |
| `garrison` | Court the Garrison | `Balance.GARRISON_PROGRESS` (15) | `SOLDIERS_FAVOUR` |
| `nobles` | Court the Noble Houses | `Balance.NOBLES_PROGRESS` (20) | `NOBLES_FAVOUR` |

| `id` | `description` |
|---|---|
| `informants` | Build a web of informants who warn of threats sooner |
| `garrison` | Win a favour from the soldiers of the garrison |
| `nobles` | Win a favour from the noble houses |

- The area of all three is Intelligence. The duration, payout and `is_response` arguments
  keep their defaults.
- The descriptions have no full stop and give no numbers. (Default, open question 18)

**Arrival.** Each is added once, at these moments. (Stage D, "Complexity deepens as the game
goes on"; Roadmap, Stage D, "A new game shows only". The exact place within the day is a
default, open question 19)

| `id` | Arrives when | Exactly |
|---|---|---|
| `informants` | a threat forms | in the threat step, after the forming line and after the response task is added |
| `garrison` | a threat is over because a raid struck | in the threat step, straight after the strike line, once the response task is gone |
| `garrison` | a threat is over because it was averted or put down in task work | after every task has been worked and finished tasks are removed (K8) |
| `nobles` | a tribute is paid | straight after the paid line |

1. If `tasks` already holds a task with that id, nothing happens: no task and no line. This
   is the only check. No other flag records an arrival.
2. Otherwise the task is added to the end of `tasks` with `add_task`, and the arrival line
   (K9) is logged.

- `GameState.has_task(id: String) -> bool` tells whether a task in `tasks` has that id. It does
  not look at `completed_tasks`.
- An arrival makes no draws. The task has progress 0 and nobody on it.
- A riot that breaks out is not over, so it brings nothing.
- A threat ended by a soldiers' favour (K11) needs no row of its own: the first such favour comes
  from finishing `garrison`, so in play that task is already there.
- A missed tribute brings nothing: the game is over.
- All three moments come after the day's task work, so a task that has just arrived is worked
  on the next tick at the earliest, by whoever is put on it before then.

### K4. Lists

`GameState` holds `tasks` (active) and `completed_tasks`. In a new game `tasks`
is filled by K5 and `completed_tasks` is empty. Only a finished plain task is ever
added to `completed_tasks`. (`GameState.__init__`; Stage B, "Tasks pay out and repeat")

The three granting tasks join `tasks` when they arrive (K3), in whatever order that happens.
From then on they never leave it and never enter `completed_tasks`. (Roadmap, Stage D, "All
three are Intelligence tasks") The response task of the first threat stands before all of
those that came after it. The response task of a later threat is added after the granting
tasks that are already there, and so is worked after them.

The response task is in `tasks` exactly while `GameState.threat` is not `null`, looked
at between ticks. It leaves in one of three ways, and everyone on it is then free:

- It is finished in task work (K8). (Roadmap, Stage C, "Each threat adds")
- It is finished by a soldiers' favour, between ticks. (Stage D, "The soldiers' favour";
  Roadmap, Stage D, "A soldiers' favour"; K11)
- A raid strikes. The threat step removes it, and its progress is lost. (Roadmap, Stage C, "A raid that strikes"; `threats.md`, H5)

A riot that breaks out leaves the task, its progress and its workers as they are.
(Stage C, "Riots last until put down")

### K5. The starting tasks

Three tasks, in this order. Stage D does not change them. (Stage B, "Two paying tasks, both
Logistics" and "The starting task list"; Roadmap, Stage D, "A new game shows only")

| `id` | `name` | Area | Advances by | Required | Pays |
|---|---|---|---|---|---|
| `quota` | Foundry Quota | Logistics | skill | `Balance.QUOTA_PROGRESS` (15) | `Balance.QUOTA_PAYOUT` (12) Materials |
| `harvest` | Hydroponics Harvest | Logistics | skill | `Balance.HARVEST_PROGRESS` (15) | `Balance.HARVEST_PAYOUT` (12) Biologics |
| `audit` | Test Action: Administrative Audit | Intelligence | duration | 5 | nothing |

| `id` | `description` |
|---|---|
| `quota` | Run the foundries to add Materials to the stockpile |
| `harvest` | Bring in the hydroponics crop to add Biologics to the stockpile |
| `audit` | Development test: completes after exactly five simulation ticks. |

Only the last description ends with a full stop.

- The four numbers are constants in `scripts/sim/balance.gd`, and `GameState` reads
  them from there. No other file in `scripts/` repeats them. (Stage B, "Balance
  numbers live in one script")
- The descriptions give no numbers, so they stay true when the owner tunes
  `Balance`.
- There is no response task in a new game. (Stage C, "Threats count down")
- There is no granting task in a new game. (Stage D, "Complexity deepens as the game goes on")
- `GameState` adds the tasks itself, as part of its construction. This makes no
  draws.

### K6. Complete, and percentage

(`Task.is_complete`, `Task.completion_percentage`)

- `is_complete` is true when `progress >= required_progress`. It is worked out
  each time it is read, not stored.
- `completion_percentage` is `progress / required_progress * 100`, and at most
  `100.0`. It is a decimal number: divide as floats, because GDScript drops the
  fraction when it divides two ints.
- For a requirement of 0, see "Edge cases".

### K7. Assigning

`GameState.assign_subordinate_to_task(subordinate_id, task_id) -> bool`.
(`GameState.assign_subordinate_to_task`)

It is refused if any of these is true, checked in this order:

1. No subordinate in `subordinates` has that id.
2. The subordinate is injured: `injured_days` is above 0. (Stage C, "Injury is
   temporary"; Roadmap, Stage C, "An injured subordinate")
3. No task in `tasks` has that id and is not complete. This covers an unknown
   id, a task already moved to `completed_tasks`, a response task that is gone, and a
   complete task still in `tasks`.
4. The subordinate's `current_task` is set and is a different task, and the task asked
   for is not the response task. (Default, open question 1)
5. The task's faction has a full bank: `grant` is `SOLDIERS_FAVOUR` and `soldiers_favours` is
   `Balance.FAVOUR_LIMIT` (2) or more, or `grant` is `NOBLES_FAVOUR` and `nobles_favours` is.
   (Roadmap, Stage D, "Finishing `Court the Garrison`"; its place in this order is a default,
   open question 20)
6. The task is plain, and its `assigned_subordinates` holds a different subordinate.

A refusal returns `false` and changes nothing.

Otherwise:

1. **If the subordinate's `current_task` is set and is a different task, they are
   moved.** Their id is taken out of that task's `assigned_subordinates`. Check 4
   means that this happens only when the task asked for is the response task.
2. The subordinate's `current_task` is set to the task's id.
3. Their id is added to the end of the task's `assigned_subordinates`, unless it is
   already there.
4. It returns `true`.

**Who may be assigned.**

- A paying task, a granting task and the response task accept any number of subordinates.
  (Stage B, "Several subordinates may work the same paying task"; Stage C, "Several
  subordinates may share a response task"; Roadmap, Stage D, "All three are Intelligence
  tasks")
- A plain task accepts one. (Stage B, the same entry)
- A subordinate still has one task at a time.
- Any subordinate may take a task in any area.
- Check 2 applies to all four kinds of task, so an injured subordinate is always refused.
- Check 4 lets a busy subordinate through only to the response task, so one who is busy
  elsewhere is refused a granting task as well. (Stage C, "A busy subordinate may be moved
  onto a response task")

**A full bank.** (Roadmap, Stage D, "Finishing `Court the Garrison`")

- Check 5 looks only at the bank of the task's own faction. The other faction's task is not
  affected.
- `Informant Network` has no bank. It is accepted at any time, also while informants are
  active. (Roadmap, Stage D, "Finishing `Informant Network`")
- Check 5 refuses everyone, also someone who repeats an assignment they already have.
- **Nobody can be on a faction's task while its bank is full.** The bank goes up only when
  that task is finished, and finishing frees everyone on it. So at the moment the bank fills
  the task is empty, and check 5 keeps it empty until a favour is called in. Task work
  therefore does not look at the bank, and the bank cannot go above the limit in play.
- Calling in one favour takes the bank from 2 to 1, and the task can be assigned again at
  once.

**Moving.** (Default, open question 1; it serves Roadmap, Stage C, "Over 200 games",
which asks for at least 70% of threats averted)

- The task they left keeps its progress and its other workers, in their order. If
  nobody is left, it waits like any unassigned task, with no paused line. This is so
  for a paying task, a granting task and the audit.
- It works in one direction only. Someone on the response task is refused every other
  task by check 4, until the response task is finished or gone.
- They do not go back to the old task afterwards. The player assigns them again.
- There is still no function that only unassigns.

**Every assignment.**

- Repeating an existing assignment, also to the response task or a granting task, passes
  every check, returns `true` and changes nothing. The subordinate keeps their place in the list.
- An assignment never changes progress, never logs anything and makes no draws,
  whether it succeeds or is refused.
- `frozen_days` plays no part. A subordinate can be put on a paying task while work is
  frozen. (Default, open question 5)

### K8. One tick of task work

(`GameState.advance_tick`)

The day number has already gone up when task work starts, so the log lines of
the first tick of a game say `Day 2`.

Go through `tasks` in list order, not in the order of `subordinates`. For each
task:

1. If nobody is assigned, or the task is already complete, skip it. No log line,
   no draws, no change.
2. If the task is a paying one and `frozen_days` is above 0, skip it in the same way.
   Its workers stay on it. (Roadmap, Stage C, "A work freeze") A granting task is not a
   paying one, so it goes on. (Default, open question 17)
3. Remove from `assigned_subordinates` every id that nobody in `subordinates` has.
   The others keep their order.
   - If someone is left, go on with them. Nothing is logged about the missing.
   - If nobody is left, log the paused line (K9) once, however many were missing,
     and go on to the next task. Progress is kept and no draws are made, for
     every kind of task.
4. Each worker takes a turn, in the order of `assigned_subordinates`:
   1. Get the amount: 1 for a duration-based task, otherwise the worker's roll (K2).
   2. Set `progress` to `progress + amount`, but no higher than
      `required_progress`. Anything above is lost.
   3. Log the progress line (K9), with the amount before the cap.
   4. If the task is now complete, stop. The workers after this one take no turn
      today: no roll, no draws, no log line.
5. If the task is complete, finish it:
   1. Set the `current_task` of everyone in `assigned_subordinates` to `""`,
      including those who took no turn today.
   2. Empty `assigned_subordinates`.
   3. If it is a paying task, add `payout_amount` of `payout_type` to `resources` and
      set `progress` to 0. If it is a granting task, set `progress` to 0 and give what it
      grants, by the table below. If it is plain, append it to `completed_tasks`. If it is
      the response task, do none of these.
   4. Log the completed line (K9).
   5. If it is the response task, log the line that says how the threat ended (K9),
      then set `GameState.threat` to `null`. (Roadmap, Stage C, "Each threat adds";
      Stage C, "Riots last until put down")

**What a granting task gives.** (Stage D, "Favours, not standing" and "The nobles' favour has
two uses"; Roadmap, Stage D, "Finishing `Informant Network`" and "Finishing `Court the
Garrison`")

| `grant` | Effect |
|---|---|
| `INFORMANTS` | `informant_days` is set to `Balance.INFORMANT_DAYS` (15). It is set, not added to |
| `SOLDIERS_FAVOUR` | `soldiers_favours` goes up by 1 |
| `NOBLES_FAVOUR` | `nobles_favours` goes up by 1, and the task's `required_progress` goes up by `Balance.NOBLES_PROGRESS_GROWTH` (10) |

- The nobles' task therefore needs 20, then 30, then 40, and so on without a limit. Calling a
  favour in does not lower it.
- `informant_days` went down by 1 before task work, and is then set. So it is 15 at the end of
  the day the task is finished, and 14 a day later. A threat that forms on that same day is
  already announced with the longer warning, because the threat step comes later.
  (`favours.md`, `threats.md`)

After every task has been processed:

1. Remove all complete tasks from `tasks`. The others keep their order. A paying task
   that has just been finished is at 0, so it is not complete and keeps its place. A
   finished response task goes here, and a finished granting task stays, for the same reason
   as a paying one. Do not remove tasks during the loop, as that would skip the task after
   the removed one.
2. If the response task was finished today, `garrison` arrives, unless it is already there
   (K3). (Roadmap, Stage D, "A new game shows only")
3. If `frozen_days` is above 0, take 1 off it. This comes after all the work, so the
   whole day was frozen. (Roadmap, Stage C, "A work freeze")

Income, the meal and the threat step come later in the day (`daily-tick.md`). The
threat step can add a response task, remove one, set `frozen_days` or injure someone,
so all of these count from the next day's work on.

Workers on the response task take turns by the same step 4 as on a paying task: they
roll Security in the order they were assigned and share its progress. (Stage C,
"Several subordinates may share a response task") Workers on a granting task do the same
with Intelligence. (Roadmap, Stage D, "All three are Intelligence tasks") On every kind, the
workers after the finishing roll take no turn, and progress above the requirement is lost.

Where the rest comes from: several workers sharing one task's progress, in the order
they were assigned, is Stage B, "Several subordinates may work the same paying task".
The payout, the release and the reset to 0 are Stage B, "Tasks pay out and repeat".
Everything else is `GameState.advance_tick`.

### K9. Log lines

Each is appended to `events_log`. `<day>` is the new day number. Names are
display names, never ids. (`GameState.advance_tick`)

| Line | Exact text |
|---|---|
| Progress | `Day <day>: <subordinate name> made <amount> progress on <task name>` |
| Completed, plain or response | `Day <day>: Task '<task name>' completed!` |
| Threat averted, straight after that | `Day <day>: The <size> <threat> was averted.` |
| Riot put down, straight after that | `Day <day>: The <size> riot was put down after <n> days.` |
| Completed, paying | `Day <day>: Task '<task name>' completed! +<amount> <resource name>.` |
| Completed, `INFORMANTS` | `Day <day>: Task '<task name>' completed! Informants are active for <n> days.` |
| Completed, `SOLDIERS_FAVOUR` | `Day <day>: Task '<task name>' completed! +1 soldiers' favour.` |
| Completed, `NOBLES_FAVOUR` | `Day <day>: Task '<task name>' completed! +1 nobles' favour.` |
| A granting task arrives | `Day <day>: NEW TASK: <task name> is now available.` |
| Paused | `Day <day>: Task '<task name>' paused because its assigned subordinate is missing.` |

- The payout in the paying line is the task's `payout_amount` and the name from
  `ResourceStockpile.type_name`. Example:
  `Day 4: Task 'Foundry Quota' completed! +12 Materials.` (Stage B, "Tasks pay out
  and repeat")
- A granting task writes one completed line and no other. Its `<n>` is
  `Balance.INFORMANT_DAYS`, with `1 day` for one. (Stage D, "The numbers"; "Grammar" in
  `hub/decisions.md`; the wording is a default, open question 18)
- The arrival line comes at the moment given in K3. After an averted or put-down threat it
  follows the lines of all of the day's tasks, not only those of the response task. (Roadmap,
  Stage D, "A new game shows only")
- The two threat lines belong to `threats.md` (H9), which gives `<size>` and
  `<threat>`. The put-down line is used when `threat.riot_days` is above 0, and that is
  its `<n>`, with `1 day` for one. Otherwise the averted line is used. (Roadmap, Stage C,
  "Each threat adds"; "Grammar" in `hub/decisions.md`)
- The progress line has no quotes round the task name and no full stop. The completed
  and paused lines have single quotes round it.
- Being moved, being assigned and being skipped on a frozen day write no line.
  (Default, open question 3)
- There is one progress line for each worker who took a turn, in turn order.
  (Stage B, "Several subordinates may work the same paying task")
- A task's lines stay together: its progress lines, then completed, then the threat
  line if there is one. They come before any line from the next task in the list.
- The progress line gives the amount before the cap. A task at 8/10 that gets a
  4 logs `made 4 progress`, although progress rose by only 2.

### K10. After completion

**A paying task** (Stage B, "Tasks pay out and repeat"):

- It is in the same place in `tasks`, with progress 0 and nobody assigned. Its
  other fields are unchanged.
- It can be assigned again before the next tick, to the same subordinates or to
  others, and pays again each time it is finished.
- It pays at most once a day, because no turns are taken after the finishing one.
- The payout is in the stockpile before the day's income, meal and tribute. A
  harvest finished today can feed today's meal, and a quota finished today counts
  towards today's tribute. `daily-tick.md` owns that order.

**A granting task** (Roadmap, Stage D, "All three are Intelligence tasks"):

- It is in the same place in `tasks`, with progress 0 and nobody assigned. Its other fields
  are unchanged, except the `required_progress` of the nobles' task (K8).
- It can be assigned again before the next tick, unless it is a faction's task and that
  finish filled the bank (K7, check 5).
- It gives at most once a day, because no turns are taken after the finishing one.
- It changes no resource.

**A plain task** (`GameState.advance_tick`):

- It stays in `completed_tasks`, in order of completion, with `progress` equal to
  `required_progress` and nobody assigned. It is never changed again.
- It changes no resource.

**The response task:**

- It is in neither `tasks` nor `completed_tasks`, and `GameState.threat` is `null`.
  (Roadmap, Stage C, "Each threat adds")
- It changes no resource. (Stage C, "Averting a threat is its own reward")
- That day's threat step finds no threat, so it can form a new one, with a new response
  task at progress 0 and nobody on it. (`threats.md`, H4) Those just freed are not on
  the new task.

In all four cases, everyone who was on it can be given a new task before the next
tick.

### K11. How a subordinate leaves a task

These are the only ways. In every one the subordinate's `current_task` becomes `""`, or
`response` if they were moved. (Finished: Stage B, "Tasks pay out and repeat". Moved:
default, open question 1. Injured and raid: `threats.md`, H7 and H5. Called in: Roadmap,
Stage D, "A soldiers' favour")

| Way | Who leaves | The task afterwards |
|---|---|---|
| The task is finished (K8) | everyone on it | as in K10 |
| They are moved to the response task (K7) | that subordinate | keeps its progress and its other workers |
| They are injured in a riot | that subordinate | keeps its progress and its other workers |
| A raid strikes | everyone on the response task | gone, with its progress |
| A soldiers' favour finishes the response task | everyone on it | gone, between ticks |

**A favour called in.** `favours.md` owns `call_in_garrison`: when it is allowed, its own log
line and its other effects. For tasks it means this. (Stage D, "The soldiers' favour";
Roadmap, Stage D, "A soldiers' favour")

- It adds `Balance.GARRISON_RESPONSE` (12) to the response task's progress, but no more than
  the task needs. Nobody rolls, there is no progress line, and workers are not needed.
- If the task is still not complete, its workers stay on it, in the same order.
- If that completes it, it is finished at once, between ticks: everyone on it is freed, the
  completed line and the averted or put-down line are logged with the present day,
  `GameState.threat` becomes `null`, and the task leaves `tasks`. Those freed can be given any
  task before the next tick, and so lose no day.
- This is the only way in which a task is finished outside a tick.

This replaces the earlier rule that a subordinate left a task only when it was
finished.

**A task that loses its last worker** by a move or an injury stays in `tasks` with its
progress. It waits as any unassigned task does (K8, step 1): no paused line, no draws.
Any free subordinate can take it, unless K7, check 5 refuses it, and so can one who moves to
it if it is the response task. (Roadmap, Stage C, "An injured subordinate"; `threats.md`, H7)

## Edge cases

- **No unassigning.** There is no function that only takes a subordinate off a task. K11
  lists the ways one leaves.
- **Moving to a response task that is gone.** Check 3 refuses it before anyone is taken
  off anything, so a busy subordinate stays where they were. (K7)
- **The last worker is moved off a task.** It waits with its progress. If it was the
  audit, someone else can now take it. (K11)
- **Several busy subordinates are moved.** Their order on the response task is the order
  in which they were moved, whatever it was on the old one. (K7)
- **The response task in the task box on screen.** Its id is always `response`. If one
  threat ends and another forms, an assignment to `response` goes to the new task.
- **Injured between two days.** `injured_days` goes down before task work, so someone at
  1 is refused before the tick and accepted after it. (`threats.md`, H7)
- **Progress lost on a granting task.** A roll above what is still needed gives one favour, or
  15 days of informants, and no more. The task goes back to exactly 0. (K8)
- **A worker on a granting task is injured.** They leave it, and it keeps its progress and its
  other workers. If nobody is left it waits, with no paused line. (K11)
- **From a granting task to the response task.** This is allowed, as from any other task. The
  granting task keeps its progress and its other workers. The way back is refused. (K7)
- **Two granting tasks finished on the same day.** Each is handled in list order, gives what it
  grants and writes its own line. Both stay in `tasks`. (K8)
- **A task that arrives.** Before that, its id is unknown and check 3 refuses it. It is worked on
  the next tick at the earliest. (K3)
- **A second threat, or a second tribute.** The task it would bring is already in `tasks`, so
  there is no line, and its progress and workers stay as they are. (K3)
- **`Informant Network` finished while informants are active.** The days left are replaced by
  15, not added to them. (K8)
- **A granting task finished on a frozen day.** It gives what it grants as usual. (K8, open
  question 17)
- **A full bank with somebody on the task.** Only a test that sets the fields can make this. The
  tick does not look at the bank, so the work goes on. (K7)
- **A freeze.** Only the work of paying tasks is skipped. Every paying task keeps its progress, its
  workers and their order, whether it is skill-based or duration-based. (Roadmap,
  Stage C, "A work freeze")
- **A missing worker on a frozen paying task.** The task is skipped before missing
  workers are looked for. They stay in the list and nothing is logged that day. (K8,
  step 2)
- **`frozen_days` above 1.** Each day of task work takes 1 off, so 2 freezes two days. The
  game sets it only to `Balance.FREEZE_DAYS`. (`threats.md`, H7)
- **The response task is finished on a frozen day.** It ends the threat as usual, and
  does not lift the freeze. (K8)
- **Progress above the requirement.** It is lost, on every kind of task. A paying or
  granting task goes back to exactly 0 and does not carry the extra over. (Stage B, "resets the task to 0%")
- **A worker still to come when the task is finished.** They do nothing that day,
  and are freed with the others. Because they make no draws, every later draw that
  day is the same as if they had not been assigned.
- **One of several workers is missing.** The task drops them and the others work as
  usual, with the same draws as if the missing one had never been there. It is not
  paused and nothing is logged.
- **The last worker is missing**, or all of several are. The task is paused: one
  paused line, nobody assigned, progress kept, no draws, no payout.
- **Task that requires 0 progress**, or has a duration of 0:
  - It is complete as soon as it is created. (`Task.is_complete`)
  - It cannot be assigned. (`GameState.assign_subordinate_to_task`)
  - The next tick removes it from `tasks`. There is no log line, no payout or grant even if
    it is a paying or granting task, and it is not added to `completed_tasks`.
    (`GameState.advance_tick`)
  - Its percentage divides by zero, which is an error in the prototype.
    (`Task.completion_percentage`) In Godot it is
    `100.0`; see open question 11.
  - No task in the game is like this.
- **Roll of 0.** An empty pool without the need bonus rolls 0. The line
  `made 0 progress` is still logged and the worker stays on the task.
  (`GameState.advance_tick`)
- **Paused task.** It stays in `tasks` with its progress, and any free
  subordinate can take it. On later ticks it is skipped as unassigned, so the
  paused line appears once. (`GameState.advance_tick`)
- **Missing subordinate who comes back.** Dropping them from a task does not touch
  the missing subordinate's `current_task`. If they were put back in `subordinates`,
  they could be assigned only to that same task or the response task. The game never removes
  subordinates, so this does not happen in play. (`GameState.advance_tick`,
  `GameState.assign_subordinate_to_task`)
- **Out-of-step fields.** The tick reads only the task's
  `assigned_subordinates`. It does not check that the subordinate's
  `current_task` agrees, or that they are uninjured. (`GameState.advance_tick`) A move
  looks only at the task that `current_task` names. If that task is not in `tasks`, or
  does not list them, there is nothing to take off and the move goes on.
- **Finished task still selected.** The task choice on screen can still hold a
  task that has since been finished. If it pays, assigning to it works. If it is a granting
  task it works too, unless its bank is now full. If it is neither, it is refused by K7,
  check 3. (`GDSAGui._assign_task`)
- **Several completions in one tick.** Each is handled in list order, with its own
  payout. Plain and response tasks are removed together at the end.
  (`GameState.advance_tick`)

## How to test

Tests go in `tests/test_tasks.gd`. They need no scene.

**Standard setup.** Construct a `GameState`. Replace `subordinates` with one
subordinate: id `agent`, name "Test Administrator", each pool one D6, no need.
Empty `tasks`, `completed_tasks` and `events_log`. Then set the state's generator to
`seed = 1`, because construction makes draws. Every test that ticks needs this, also
one that rolls nothing, because the threat step of each day can add a task.

**Second subordinate**, where a test asks for one: id `second`, name
"Second Administrator", each pool one D10.

**Third subordinate**, where a test asks for one: id `third`, name
"Third Administrator", each pool one D3.

**Starting-list setup**, where a test asks for it: the standard setup, but keep the
three starting tasks in `tasks`. Set `required_progress` to 15 and `payout_amount` to
12 on `quota` and `harvest`, so that tuning `Balance` does not break the test; T3 is
the one that checks `Balance`. Set any starting progress a test asks for directly.

**Response setup**, where a test asks for it, for one kind and size of threat:

1. Do the starting-list setup, with the second and third subordinates.
2. Set the seed from this table and tick once. It is now day 2, the threat has formed,
   and `tasks` is `quota`, `harvest`, `audit`, `response`, `informants`.

| Threat | Small | Large |
|---|---|---|
| gang raid | 63 | 24 |
| bandit raid | 85 | 2 |
| riot | 18 | 480 |

3. Set the resources to 100 Materials, 100 Biologics and 20 Minerals, set
   `tribute.days_until_due` to 100, and clear `events_log`.
4. Set seed 1.

The test then makes its own changes. The next tick is day 3. `informants` stays at progress
0 with nobody on it unless a test says otherwise. `threat.days_left` is 3 or
4 at this point, so nothing strikes on day 3 unless the test sets it lower.

**Granting setup**, where a test asks for it:

1. Do the starting-list setup, with the second and third subordinates.
2. Add the three granting tasks of K3 with `add_task`, in the order `informants`, `garrison`,
   `nobles`. Use 10, 15 and 20 for `required_progress`, not `Balance`.
3. Set seed 1.

`tasks` is then `quota`, `harvest`, `audit`, `informants`, `garrison`, `nobles`. It is day 1,
and the next tick is day 2. No threat forms on Day 2 with seed 1.

**Tuning.** The lines, days and limits in the tests of Stage D are for today's `Balance`. T55
is the one that checks the numbers of the tasks.

**Other systems.** A tick also draws for resources, feeds the population, does the
threat step, and may log hunger, tribute or an event (`daily-tick.md`). These come after
task work, so the first lines a tick adds are the task lines. "Task lines" below means
lines containing `progress on`, `completed!` or `paused because`. Tests need not turn
the other systems off.

**The threat step.** While there is no threat, each day's step draws `randf()` against
0.08, or 0.24 on a hungry day, after the meal. The values below include that draw. With
these seeds:

- A large bandit raid forms on Day 3 in T14, T34 and T37. It adds a response task and then
  Informant Network at the end of `tasks`, and two lines to the log. None is a task line, and
  none changes anything that those tests check.
- In every other test no threat forms, apart from the one that the response setup makes and
  the one in T68.
- No random event happens in any test in this file, so none depends on the list of
  events.

**"Next"** is what `rng.randi_range(1, 1000)` returns straight after the last step of
the test. It fails if a draw was missed or added. It moves the generator, so take it
last.

**Resource values.** The meal takes Biologics on the same tick. A test that checks a
Biologics payout therefore compares two states instead of giving a total, and is
right with or without the meal. Materials totals below include that day's income.

**Seed 1 in Godot 4.8 stable** gives these first draws:

| Draws | Values |
|---|---|
| `randi_range(1, 6)` | 4 |
| `randi_range(1, 6)`, `randi_range(1, 10)` | 4, 9 |
| `randi_range(1, 10)`, `randi_range(1, 6)` | 8, 1 |
| `randi_range(1, 3)`, `randi_range(1, 6)`, `randi_range(1, 10)` | 1, 1, 10 |

### The five prototype tests

Each keeps its name from `reference/test_game_state.py`. All use the standard
setup, and all their tasks are plain. They keep their meaning. Stage C changes only the
seed of the first, so that no threat adds a task to the list it checks.

**`test_duration_task_completes_on_fifth_tick_and_releases_agent`** (K2, K7, K8, K10)

- Setup: add task `five`, "Five Tick Test", Intelligence, `duration_ticks` 5. Set
  seed 3. (With seed 1 a threat forms on Day 3.)
- Steps: assign `agent` to `five`, then tick five times.
- Expect: the assignment returns `true`. After each of ticks 1 to 4,
  `completed_tasks` is empty, `tasks` has one task, its progress is 1, 2, 3, 4
  in turn, and the agent's `current_task` is `five`. After tick 5,
  `completed_tasks` holds only "Five Tick Test", `tasks` is empty, the agent's
  `current_task` is `""`, the task's `assigned_subordinates` is empty, and a log
  line contains `completed!`.

**`test_busy_agent_cannot_be_assigned_to_second_task`** (K7, check 4)

- Setup: add `first`, "First", Logistics, required 100, and `second_task`,
  "Second", Security, required 100.
- Steps: assign `agent` to `first`, then to `second_task`.
- Expect: `true`, then `false`. The agent's `current_task` is `first`.

**`test_task_cannot_be_assigned_to_two_agents`** (K7, check 6)

- Setup: add the second subordinate, and task `exclusive`, "Exclusive Task",
  Logistics, required 100.
- Steps: assign `agent` to `exclusive`, then `second` to `exclusive`.
- Expect: `true`, then `false`. The `current_task` of `second` is `""`. The task
  is plain, so it accepts only one.

**`test_skill_task_uses_agent_domain_roll`** (K2, K8)

- Setup: give the agent an empty Security pool and an empty Intelligence pool,
  so that only the Logistics pool can give progress. Add `skill`, "Skill Task",
  Logistics, required 100. Set seed 1.
- Steps: assign `agent` to `skill`, then tick once.
- Expect: the assignment returns `true`, and progress is 4. The prototype test
  replaces the roll with a fixed 4; here the seed gives the 4.

**`test_missing_agent_pauses_task_without_crashing`** (K8, step 3)

- Setup: add `orphan`, "Orphaned Task", Logistics, required 100. Set its
  `assigned_subordinates` directly to `["missing"]`, an id nobody has.
- Steps: tick once.
- Expect: no error, `assigned_subordinates` is empty, and a log line contains
  `paused because its assigned subordinate is missing`.

### Other tests

All use the standard setup unless they say otherwise.

**T1 (K1, K3). Defaults.** Add a task with only id `t`, name "T" and area
Security. Expect `tasks` to hold one task with that id, name and area, progress
0, required 10, `assigned_subordinates` empty, `description` `""`,
`duration_ticks` -1, `payout_type` -1, `payout_amount` 0, `is_response` `false` and `grant`
`NONE`. `events_log` is empty. Then add one with nine arguments, the last `true`:
`is_response` is `true` and `grant` is `NONE`. Then add one with all ten, the last two `false`
and `NOBLES_FAVOUR`: `is_response` is `false`, `grant` is `NOBLES_FAVOUR` and it is not paying.

**T2 (K3). Duration sets the requirement.** Add a task with `required_progress`
99 and `duration_ticks` 5. Expect required 5 and duration 5. Then add another
task: it is last in `tasks`. Then add one with `payout_type` `BIOLOGICS` and
`payout_amount` 7: both fields hold those values.

**T3 (K4, K5). Starting tasks.** Construct a `GameState` and change nothing.
Expect three `tasks` that match both tables in K5 exactly, in that order, each with
progress 0, nobody assigned, `is_response` `false` and `grant` `NONE`:

| `id` | `required_progress` | `duration_ticks` | `payout_type` | `payout_amount` |
|---|---|---|---|---|
| `quota` | 15 | -1 | `MATERIALS` | 12 |
| `harvest` | 15 | -1 | `BIOLOGICS` | 12 |
| `audit` | 5 | 5 | -1 | 0 |

Take the four `quota` and `harvest` numbers from `Balance` in the test, so that
tuning them does not break it. `completed_tasks` and `events_log` are empty. T5 in
`subordinates.md` checks that adding them makes no draws.

**T4 (K6). Complete and percentage.** Set the fields directly:

| Progress | Required | `is_complete` | `completion_percentage` |
|---|---|---|---|
| 0 | 15 | `false` | 0.0 |
| 3 | 12 | `false` | 25.0 |
| 1 | 3 | `false` | 33.333 (within 0.001) |
| 9 | 10 | `false` | 90.0 |
| 10 | 10 | `true` | 100.0 |
| 12 | 10 | `true` | 100.0 |

**T5 (K7). Refusals.** Add the second subordinate and tasks `a` and `b`, both
Logistics, required 100. Assign `agent` to `a`. Also add `z`, required 0, and
put a task `done` in `completed_tasks` only. Each row below returns `false`, and
afterwards every `current_task`, `assigned_subordinates`, progress value,
`events_log` and the generator's `state` are the same as before.

| Subordinate | Task | Refused by |
|---|---|---|
| `nobody` | `b` | check 1 |
| `""` | `b` | check 1 |
| `second` | `nothing` | check 3, unknown task |
| `second` | `response` | check 3, there is no threat |
| `agent` | `response` | check 3, and `agent` stays on `a` |
| `second` | `done` | check 3, already completed |
| `second` | `z` | check 3, complete but still in `tasks` |
| `agent` | `b` | check 4 |
| `second` | `a` | check 6, a plain task |

Check 2 is tested in T48, and check 5 in T59.

**T6 (K7). Repeating an assignment.** Add `a`, Logistics, required 100, and set
its progress to 7. Assign `agent` to `a` twice. Both return `true`. After the
second, progress is 7, `current_task` is `a`, `assigned_subordinates` is
`["agent"]`, and `events_log` is empty. Repeat with `a` as a paying task (12
Materials): the result is the same, with `agent` in the list once.

**T7 (K7). Ids, not names.** Add `x1` and `x2`, both named "Same Name",
Logistics, required 100. Assign `agent` to `x2`. It returns `true`, `x2` is
assigned and `x1` is not. Assigning `agent` to `Same Name` returns `false`.

**T8 (K8, K9, K10). Overshoot, plain task.** Add `over`, "Over", Logistics,
required 10, and set its progress to 8. Set seed 1, assign `agent`, tick once. The roll is 4.
Expect the task in `completed_tasks` with progress 10 (not 12), `tasks` empty,
both sides released, and the task lines to be exactly:

```
Day 2: Test Administrator made 4 progress on Over
Day 2: Task 'Over' completed!
```

**T9 (K8). Exact hit.** As T8, but starting from progress 6. Same result and the
same two lines.

**T10 (K8). One short.** As T8, but starting from progress 5. Expect the task
still in `tasks` with progress 9 and `agent` still assigned, `completed_tasks`
empty, and only the first of the two lines.

**T11 (K2). A duration task ignores dice and makes no draws.** Make two states
with the standard setup, both set to seed 1. In the first, set the agent's
`need_fulfilled` to `true`, add a Logistics task with duration 5 and assign
`agent`. The second has no tasks. Tick both once. Expect progress 1, a line
saying `made 1 progress`, and the same generator `state` in both.

**T12 (K8, K9). List order, and removal after the loop.** Add the second
subordinate and these tasks, in this order:

| `id` | Name | Area | Requirement | Assigned |
|---|---|---|---|---|
| `alpha` | Alpha | Logistics | 5 | `second` |
| `beta` | Beta | Security | 100 | nobody |
| `gamma` | Gamma | Logistics | 100 | `agent` |
| `delta` | Delta | Intelligence | duration 3 | `["missing"]`, set directly |

Set seed 1 and tick once. Alpha's D10 is drawn first and gives 8, then Gamma's
D6 gives 1. Expect the first four log lines to be exactly:

```
Day 2: Second Administrator made 8 progress on Alpha
Day 2: Task 'Alpha' completed!
Day 2: Test Administrator made 1 progress on Gamma
Day 2: Task 'Delta' paused because its assigned subordinate is missing.
```

`tasks` is Beta (0), Gamma (1), Delta (0), in that order. `completed_tasks` is
Alpha with progress 5. `second` is free, `agent` is still on `gamma`, and Delta
has nobody assigned. If the log shows 9 for Alpha and 4 for Gamma, the draws
followed the order of `subordinates`.

**T13 (K8, step 1). Unassigned task.** Add a Logistics task, required 100, set
its progress to 3 and assign nobody. Tick once. Progress is still 3 and there
are no task lines.

**T14 (K8, step 3). Paused, then taken over.** Add `p`, "Paused", Logistics,
required 100, set its progress to 7 and its `assigned_subordinates` to
`["missing"]`.
Tick twice. Progress is 7, and there is exactly one task line:
`Day 2: Task 'Paused' paused because its assigned subordinate is missing.` Then
assigning `agent` to `p` returns `true`. To check that pausing makes no draws,
compare the generator's `state` after the first tick with a state that has no
tasks, as in T11.

**T15 (K8, K10). Two completions, then a new assignment.** Add the second
subordinate and two duration tasks: `one`, "One", duration 1, and `two`, "Two",
duration 1. Assign `second` to `one` and `agent` to `two`. Tick once. `tasks` is
empty and `completed_tasks` is One, Two. Add `next`, Logistics, required 100:
assigning `agent` to it returns `true`, and assigning `second` to `one` returns
`false`.

**T16 (K10). A plain task changes no resource.** Make two states with the standard setup,
both set to seed 1. In the first, add a duration task with duration 1 and assign
`agent`. The second has no tasks. Tick both once. The task completes in the
first, and all three resource amounts are the same in both.

**T17 (edge case: 0 required).** Add `z`, "Z", required 0, and `zd`, "ZD",
duration 0. Both report `is_complete` `true`, and assigning `agent` to either
returns `false`. Tick once. `tasks` and `completed_tasks` are both empty and
there are no task lines.

**T18 (edge case: percentage at 0 required).** For `z` in T17,
`completion_percentage` is 100.0. This tests the default in open question 11.

**T19 (edge case: roll of 0).** Give the agent an empty Logistics pool. Add
`e`, "Empty", Logistics, required 100, and assign `agent`. Tick once. Progress
is 0, `agent` is still assigned, and the only task line is
`Day 2: Test Administrator made 0 progress on Empty`.

**T20 (edge case: subordinate who comes back).** Assign `agent` to `a`,
Logistics, required 100. Take `agent` out of `subordinates`, tick once, and put
them back. Their `current_task` is still `a` and the task has nobody assigned.
With a second task `b` in `tasks`, assigning `agent` to `b` returns `false` and
to `a` returns `true`.

**T21 (edge case: out-of-step fields).** Add `a`, duration 5, and set its
`assigned_subordinates` directly to `["agent"]`, leaving the agent's `current_task`
as `""`. Tick once. Progress is 1.

**T22 (edge case: no unassigning).** The verifier checks by reading the code
that `GameState` has no public function that only unassigns a subordinate.

### Paying tasks and several workers

All of these use the starting-list setup, with seed 1, unless they say otherwise.
"All freed" means that every `current_task` is `""` and the task's
`assigned_subordinates` is empty.

**T23 (K5, K8, K9, K10). Foundry Quota pays.** Set `quota` to progress 11, assign
`agent`, tick once. The roll is 4, an exact hit. Expect:

- The task lines are exactly:

```
Day 2: Test Administrator made 4 progress on Foundry Quota
Day 2: Task 'Foundry Quota' completed! +12 Materials.
```

- Materials are 63: 50, plus 12, plus 1 of income.
- `quota` is at progress 0 and still first in `tasks`, which is `quota`, `harvest`,
  `audit`. `completed_tasks` is empty. All freed.

**T24 (K5, K8, K9, K10). Hydroponics Harvest pays.** Make two states. In both, set
`harvest` to progress 11 and assign `agent`. In the second, also set its
`payout_amount` to 0. Tick both once. Expect in the first:

- The task lines are exactly:

```
Day 2: Test Administrator made 4 progress on Hydroponics Harvest
Day 2: Task 'Hydroponics Harvest' completed! +12 Biologics.
```

- Biologics are 12 more than in the second state. Materials (51), Minerals (21) and
  the generator's `state` are the same in both.
- `harvest` is at progress 0 and still second in `tasks`. `completed_tasks` is empty.
  All freed.

**T25 (K8). One short of a payout.** As T23, but starting from progress 10. Expect
progress 14, `agent` still assigned, Materials 51, and only the first of the two
lines.

**T26 (K8, edge case). Progress above the requirement.** As T23, but starting from
progress 14. Expect exactly the result of T23, with the same two lines. Progress is 0,
not 3, and the first line still says 4.

**T27 (K10). The same task again.** Do T23. Then assigning `agent` to `quota` returns
`true`. Set seed 4 and tick four more times:

| After the tick to day | Roll | `quota` progress | Materials |
|---|---|---|---|
| 3 | 4 | 4 | 64 |
| 4 | 6 | 10 | 65 |
| 5 | 3 | 13 | 68 |
| 6 | 5 | 0 | 81 |

The log then holds `Day 6: Task 'Foundry Quota' completed! +12 Materials.` as well as
the line for Day 2. `agent` is free, `completed_tasks` is empty. Tick once more without
assigning anyone: progress stays 0, no task line is added, and Next is 126.

**T28 (K7, K8). Two workers, in the order assigned.** Add the second subordinate. Run it
twice, assigning in a different order each time. Every assignment returns `true`. Tick
once.

| Assigned first, then | `assigned_subordinates` | Task lines, in order | `quota` progress |
|---|---|---|---|
| `agent`, `second` | `["agent", "second"]` | Test Administrator 4, Second Administrator 9 | 13 |
| `second`, `agent` | `["second", "agent"]` | Second Administrator 8, Test Administrator 1 | 9 |

Each line has the full form, for example
`Day 2: Second Administrator made 9 progress on Foundry Quota`. Both subordinates still
have `quota` as `current_task`. If both runs give the same rolls, the turns followed the
order of `subordinates`.

**T29 (K7, K8). Three workers, over two days.** Add the second and third subordinates.
Assign `third`, `agent`, `second` to `harvest`, in that order. Each returns `true`. Tick
twice. The task lines are exactly:

```
Day 2: Third Administrator made 1 progress on Hydroponics Harvest
Day 2: Test Administrator made 1 progress on Hydroponics Harvest
Day 2: Second Administrator made 10 progress on Hydroponics Harvest
Day 3: Third Administrator made 2 progress on Hydroponics Harvest
Day 3: Test Administrator made 5 progress on Hydroponics Harvest
Day 3: Task 'Hydroponics Harvest' completed! +12 Biologics.
```

After the first tick progress is 12 and all three are assigned. After the second it is
0 and all are freed, `second` included, who took no turn that day. Next is 54.

**T30 (K8, step 4). No draw for a worker still to come.** Make two states, each with the
second subordinate and `quota` at progress 11. In the first, assign `agent` then
`second`. In the second, assign only `agent`. Tick both once. In both, the task lines are
the two in T23, Materials are 63 and progress is 0. The generator's `state` is the same
in both. All freed.

**T31 (K8, step 4). The middle worker finishes.** Add the second and third subordinates.
Set `quota` to progress 5 and assign `agent`, `second`, `third`. Tick once. The rolls are
4 and 9. The task lines are the two progress lines and one completed line, with nothing
for Third Administrator. Materials are 64 (50, plus 12 once, plus 2 of income). All freed.

**T32 (K7). The audit takes one, and a busy subordinate is refused.** Add the second
subordinate. In this order:

| Assign | Returns | Why |
|---|---|---|
| `agent` to `audit` | `true` | |
| `second` to `audit` | `false` | check 6 |
| `agent` to `quota` | `false` | check 4 |
| `second` to `quota` | `true` | |
| `second` to `harvest` | `false` | check 4 |

At the end `audit` has `["agent"]`, `quota` has `["second"]` and `harvest` has nobody.
A refusal changes nothing, as in T5.

**T33 (K8, step 3). One of several is missing.** Add the second subordinate and set the
`current_task` of both to `quota`. Set the `assigned_subordinates` of `quota` directly.
Run it three times, with `["agent", "missing", "second"]`,
`["missing", "agent", "second"]` and `["agent", "second"]`. Tick once each time. All three give the same result:
`assigned_subordinates` is `["agent", "second"]`, progress is 13, the task lines are
the rolls 4 and 9 of T28 with no paused line, and the generator's `state` is the same.

**T34 (K8, step 3). All of several are missing.** Set `quota` to progress 7 and its
`assigned_subordinates` to `["missing", "gone"]`. Tick twice. Progress is 7, nobody is
assigned, and there is exactly one task line:
`Day 2: Task 'Foundry Quota' paused because its assigned subordinate is missing.`
Materials after the first tick are 51, so nothing was paid.

**T35 (K8, K10). The audit finishes as before.** Make two states, both set to seed 3 so
that no threat forms. In the first, assign
`agent` to `audit`. In the second, nobody. Tick both five times. In the first:

- The task lines are exactly:

```
Day 2: Test Administrator made 1 progress on Test Action: Administrative Audit
Day 3: Test Administrator made 1 progress on Test Action: Administrative Audit
Day 4: Test Administrator made 1 progress on Test Action: Administrative Audit
Day 5: Test Administrator made 1 progress on Test Action: Administrative Audit
Day 6: Test Administrator made 1 progress on Test Action: Administrative Audit
Day 6: Task 'Test Action: Administrative Audit' completed!
```

- `tasks` is `quota`, `harvest`. `completed_tasks` is `audit`, with progress 5. All freed.
- All three resources and the generator's `state` are the same as in the second.
- Assigning `agent` to `audit` again returns `false`.

**T36 (K8, K10). Two payouts in one day.** Add the second subordinate. Set `quota` to
progress 11 and `harvest` to 14. Assign `second` to `harvest`, then `agent` to `quota`.
Tick once. The task lines are exactly:

```
Day 2: Test Administrator made 4 progress on Foundry Quota
Day 2: Task 'Foundry Quota' completed! +12 Materials.
Day 2: Second Administrator made 9 progress on Hydroponics Harvest
Day 2: Task 'Hydroponics Harvest' completed! +12 Biologics.
```

Materials are 64. Both tasks are at 0 and still in `tasks`. All freed.

**T37 (K2, open question 10). A paying duration task.** Use the standard setup with the
second subordinate. Add `d`, "D", Logistics, duration 3, paying 7 Minerals. Assign
`agent`, then `second`. Tick twice. Progress is 2 after the first tick. On the second,
only `agent` takes a turn, and the last task line is
`Day 3: Task 'D' completed! +7 Minerals.` Progress is 0 and all are freed.

**T38 (edge case: 0 required).** Use the standard setup. Add `zp`, "ZP", required 0,
paying 12 Materials. Assigning `agent` returns `false`. Tick once. `tasks` and
`completed_tasks` are empty, there are no task lines, and Materials are 51.

### The response task, moving, injury and the freeze

All of these use the response setup. Unless a test names another, the threat is the
small gang raid. "Quota", "harvest", "audit" and "response" are the tasks with those ids. Stage D added a task
or a line to the results of T39 to T45, T47, T49, T52 and T54. It changed no draw, no resource
value and no Next.

**T39 (K3, K4). The response task.** Do the response setup for each of its six seeds, but
stop before step 3. Expect five tasks, `quota`, `harvest`, `audit`, `response` and `informants`,
in that order. `response` has the name, description and area of K3, `is_response` `true`, progress 0,
nobody assigned, `duration_ticks` -1, `payout_type` -1 and `payout_amount` 0. It needs 12
for the three small threats and 24 for the three large ones; take both numbers from
`Balance`. The other four have `is_response` `false`. `completed_tasks` is empty.

**T40 (K7, K8, K9). One, two and three workers.** Assign the workers in the order given.
Every assignment returns `true`. Tick once.

| Threat | Assigned, in order | Rolls, in order | Response progress | Next |
|---|---|---|---|---|
| small gang raid | `agent` | 4 | 4 of 12 | 926 |
| small gang raid | `second`, `agent` | 8, 1 | 9 of 12 | 130 |
| large gang raid | `third`, `agent`, `second` | 1, 1, 10 | 12 of 24 | 52 |

There is one progress line for each roll and no other line, for example
`Day 3: Second Administrator made 8 progress on Stop the Gang Raid`. All the workers stay
on the task, in the same order. `tasks` is still the five of T39, and the other four are at 0
with nobody. Repeat the first row with the agent's Logistics and
Intelligence pools empty: the result is the same, so Security was rolled.

**T41 (K8, K9, K10). Finished, with nobody or somebody still to come.** Set the response
task's progress to the start value, assign the workers and tick once.

| Start | Assigned, in order | Rolls made | Next |
|---|---|---|---|
| 8 | `agent` | 4, an exact hit | 52 |
| 8 | `agent`, `second` | 4 | 52 |
| 10 | `agent`, `second` | 4, two of them lost | 52 |
| 0 | `third`, `agent`, `second` | 1, 1, 10 | 586 |

In the first three rows the whole log is:

```
Day 3: Test Administrator made 4 progress on Stop the Gang Raid
Day 3: Task 'Stop the Gang Raid' completed!
Day 3: The small underhive gang raid was averted.
Day 3: NEW TASK: Court the Garrison is now available.
```

In the last row it is three progress lines and the same three lines after them. In all four:

- `tasks` is `quota`, `harvest`, `audit`, `informants`, `garrison`. `completed_tasks` is empty, so the response task
  is in neither list. `threat` is `null`.
- Every `current_task` is `""`, also that of `second` in rows 2 and 3, who took no turn.
- Nothing was paid. In the first three rows resources are (101, 98, 21), and in the last
  (102, 98, 22), as Materials, Biologics and Minerals.
- Assigning `agent` to `response` now returns `false`, and to `quota` returns `true`.

**T42 (K8, K9). A riot is put down.** Small riot. Set `threat.days_left` to 0 and
`threat.riot_days` to 2, and the response task's progress to 8. Assign `agent`, then
`second`. Tick once. Next is 52, the lists and subordinates are as in T41, and the whole
log is:

```
Day 3: Test Administrator made 4 progress on Put Down the Riot
Day 3: Task 'Put Down the Riot' completed!
Day 3: The small riot was put down after 2 days.
Day 3: NEW TASK: Court the Garrison is now available.
```

**T43 (K7, K11). Moved from a paying task with another worker on it.** Set quota's progress
to 7. Assign `agent`, then `second`, to quota. Then assign `agent` to `response`: it returns
`true`. Expect at once:

- Quota has progress 7 and `["second"]`. Response has progress 0 and `["agent"]`. Harvest, the
  audit and `informants` have progress 0 and nobody, here and after the tick.
- `agent` has `response` as `current_task`, and `second` has `quota`.
- `events_log` is empty and the generator's `state` has not changed.

Tick once. Next is 130, Materials are 114, quota is at 0 with nobody on it, `second` is
free, and response is at 1 with `agent`. The whole log is:

```
Day 3: Second Administrator made 8 progress on Foundry Quota
Day 3: Task 'Foundry Quota' completed! +12 Materials.
Day 3: Test Administrator made 1 progress on Stop the Gang Raid
```

**T44 (K7, K11). Moved from a paying task held alone.** Set quota's progress to 7 and assign
`agent` to quota, then to `response`. Both return `true`. Quota has progress 7 and nobody.
Tick once. Quota is unchanged, response is at 4, harvest, the audit and `informants` are at 0
with nobody, Next is 926, and the whole log is
`Day 3: Test Administrator made 4 progress on Stop the Gang Raid`. There is no paused line.

**T45 (K7, K11). Moved from the audit.** Set the audit's progress to 3. Assign `agent` to
`audit`, then to `response`. Both return `true`, and the audit has progress 3 and nobody.
Assigning `second` to `audit` now returns `true`. Tick once. The audit is at 4 with
`second`, response is at 4 with `agent`, quota, harvest and `informants` are at 0 with nobody,
Next is 926, and the whole log is:

```
Day 3: Second Administrator made 1 progress on Test Action: Administrative Audit
Day 3: Test Administrator made 4 progress on Stop the Gang Raid
```

**T46 (K7, check 4). No way back.** Assign `agent` to `response`. Then assigning `agent` to
`quota`, to `harvest` and to `audit` each returns `false` and changes nothing, as in T5.
`agent` is still the only one on response.

**T47 (K7). Repeating an assignment to the response task.** Assign `second` to quota, then
`agent` and `second` to `response`, then `agent` to `response` again. All return `true`. The
list is `["agent", "second"]`, not `["second", "agent"]`, and quota, harvest, the audit and
`informants` have nobody. Repeating it once more leaves all the tasks, both `current_task` fields, the log and the generator's
`state` as they were.

**T48 (K7, check 2). An injured subordinate.** Set the `injured_days` of `agent` to 1.
Assigning `agent` to `quota`, to `audit` and to `response` each returns `false` and changes
nothing, as in T5. Do the same with 3: the same result. Set it back to 1 and tick once.
`injured_days` is 0, and assigning `agent` to `response` returns `true`.

**T49 (K8). A frozen day, and the day after.** Make two states. In both, set `frozen_days`
to 1, quota's progress to 7 and harvest's to 3, and assign `second` to `audit` and `third`
to `response`. In the first only, also assign `agent` to quota. Tick both once. In both:

- The whole log is:

```
Day 3: Second Administrator made 1 progress on Test Action: Administrative Audit
Day 3: Third Administrator made 1 progress on Stop the Gang Raid
```

- Quota is still at 7 and harvest at 3. The audit is at 1 and response at 1. `informants` is at
  0 with nobody.
- `frozen_days` is 0. Resources are (101, 98, 21).

The first still has `agent` on quota. The generator's `state` is the same in both, so the
only draw of task work was the D3 of `third`: a frozen paying task draws nothing.

Tick the first state again. It adds these lines, and Next is 912:

```
Day 4: Test Administrator made 2 progress on Foundry Quota
Day 4: Second Administrator made 1 progress on Test Action: Administrative Audit
Day 4: Third Administrator made 3 progress on Stop the Gang Raid
```

Quota is at 9, the audit at 2, response at 4 and `informants` at 0.

**T50 (edge case: `frozen_days` above 1).** Set `frozen_days` to 2 and quota's progress to 7,
and assign `agent` to quota. Tick three times. After Days 3, 4 and 5 `frozen_days` is 1, 0
and 0, and quota is at 7, 7 and 9. The only task line is
`Day 5: Test Administrator made 2 progress on Foundry Quota`.

**T51 (edge case: missing worker on a frozen task).** Set `frozen_days` to 1, quota's
progress to 7 and its `assigned_subordinates` to `["missing"]`. Tick once: the log is empty
and the list is still `["missing"]`. Tick again: the list is empty, progress is 7, and the
only task line is
`Day 4: Task 'Foundry Quota' paused because its assigned subordinate is missing.`

**T52 (K8, edge case). Finished on a frozen day.** Set `frozen_days` to 1 and the response
task's progress to 8. Assign `second` to quota and `agent` to `response`. Tick once. The
whole log is the four lines of T41, Next is 52, `threat` is `null` and `frozen_days` is 0.
`tasks` is `quota`, `harvest`, `audit`, `informants`, `garrison`, all at 0. `second` is still on
quota, and nobody is on the others.

**T53 (K11). A task loses a worker to injury.** Small riot. Set `threat.days_left` to 1 and
quota's progress to 2. Assign the workers to quota, set the seed and tick once. The riot
breaks out and injures `agent`. Then tick again.

| Seed | On quota | Rolls on Day 3 | Quota after Day 3 | Task lines on Day 4 | Quota after Day 4 | Next |
|---|---|---|---|---|---|---|
| 24 | `agent`, `second` | 1, 4 | 7, `["second"]` | `second` makes 4 | 11, `["second"]` | 401 |
| 7 | `agent` | 6 | 8, nobody | none | 8, nobody | 261 |

After Day 3 the `current_task` of `agent` is `""` and their `injured_days` is 3. No paused
line is ever logged.

**T54 (K4, K11). A raid strikes.** Set `threat.days_left` to 1 and the response task's
progress to 3. Assign `agent`, then `third`, to `response`. Tick once. Next is 130, `tasks` is
`quota`, `harvest`, `audit`, `informants`, `garrison`, `completed_tasks` is empty, `threat` is `null`, every
`current_task` is `""`, and the whole log is:

```
Day 3: Test Administrator made 4 progress on Stop the Gang Raid
Day 3: Third Administrator made 1 progress on Stop the Gang Raid
Day 3: The small underhive gang raid struck and took 15 Biologics.
Day 3: NEW TASK: Court the Garrison is now available.
```

### Granting tasks

These use the granting setup unless they say otherwise. Resources are written as (Materials,
Biologics, Minerals). "The banks" are `informant_days`, `soldiers_favours` and
`nobles_favours`, in that order. Logs are complete and exact.

**T55 (K1, K3, K4). Each task arrives.** Run three states, and do what the row says.

| Task | Setup | Steps | `tasks` afterwards | Resources | Next |
|---|---|---|---|---|---|
| `informants` | response setup, steps 1 and 2 only | none | `quota`, `harvest`, `audit`, `response`, `informants` | (52, 27, 20) | 588 |
| `garrison` | response setup, with `threat.days_left` 1 | tick once | `quota`, `harvest`, `audit`, `informants`, `garrison` | (101, 82, 21) | 730 |
| `nobles` | starting-list setup, with `tribute.days_until_due` 1 | tick once | `quota`, `harvest`, `audit`, `nobles` | (21, 27, 21) | 130 |

The whole logs, in the same order:

```
Day 2: THREAT: A small underhive gang raid is forming. It strikes in 3 days.
Day 2: NEW TASK: Informant Network is now available.
```

```
Day 3: The small underhive gang raid struck and took 15 Biologics.
Day 3: NEW TASK: Court the Garrison is now available.
```

```
Day 2: Imperial tribute of 30 Materials paid.
Day 2: NEW TASK: Court the Noble Houses is now available.
```

The task that arrived is last in `tasks`, `has_task` is `true` for its id, and it was `false`
before the step that brought it. Its fields are:

| `id` | `name` | `required_progress` | `grant` | `description` |
|---|---|---|---|---|
| `informants` | Informant Network | 10 | `INFORMANTS` | Build a web of informants who warn of threats sooner |
| `garrison` | Court the Garrison | 15 | `SOLDIERS_FAVOUR` | Win a favour from the soldiers of the garrison |
| `nobles` | Court the Noble Houses | 20 | `NOBLES_FAVOUR` | Win a favour from the noble houses |

All three have area Intelligence, progress 0, nobody assigned, `duration_ticks` -1,
`payout_type` -1, `payout_amount` 0 and `is_response` `false`, and are not paying. Take the three
numbers from `Balance` in the test.

**T56 (K7, K8, K9). One, two and three workers.** Do every row for `garrison` and again for
`nobles`. Empty the agent's Logistics and Security pools, so that only Intelligence can give
progress. Assign the workers in the order given. Every assignment returns `true`. Tick once.

| Assigned, in order | Rolls, in order | Progress | Resources | Next |
|---|---|---|---|---|
| `agent` | 4 | 4 | (51, 28, 21) | 52 |
| `second`, `agent` | 8, 1 | 9 | (52, 27, 20) | 588 |
| `third`, `agent`, `second` | 1, 1, 10 | 12 | (52, 28, 22) | 586 |

The log is one progress line for each roll, for example
`Day 2: Second Administrator made 8 progress on Court the Garrison`. The workers stay on the
task in the same order, and the banks are 0, 0, 0.

For `informants` the first two rows are the same. In the third row the third worker's roll
finishes it, 12 against 10. Progress is 0, all are freed, the banks are 15, 0, 0, resources and
Next are as in the table, and the log is:

```
Day 2: Third Administrator made 1 progress on Informant Network
Day 2: Test Administrator made 1 progress on Informant Network
Day 2: Second Administrator made 10 progress on Informant Network
Day 2: Task 'Informant Network' completed! Informants are active for 15 days.
```

**T57 (K8, K9, K10). Finished, with a worker still to come.** For each of the three tasks, set
its progress to 4 below what it needs, and again to 2 below. Each time, run it with `agent`
alone, and again with `agent` then `second`. Tick once. The agent rolls 4. In all four runs of
one task the result is the same:

| Task | Whole log after `Day 2: Test Administrator made 4 progress on <task name>` | Banks | `required_progress` after |
|---|---|---|---|
| `informants` | `Day 2: Task 'Informant Network' completed! Informants are active for 15 days.` | 15, 0, 0 | 10 |
| `garrison` | `Day 2: Task 'Court the Garrison' completed! +1 soldiers' favour.` | 0, 1, 0 | 15 |
| `nobles` | `Day 2: Task 'Court the Noble Houses' completed! +1 nobles' favour.` | 0, 0, 1 | 30 |

- Next is 52 every time, so `second` made no draw. Every `current_task` is `""`.
- Progress is 0, also in the runs where 2 of the 4 were lost. Resources are (51, 28, 21).
- `tasks` still holds the six tasks in the same order, and `completed_tasks` is empty.
- Assigning `agent` to the same task again returns `true`.

**T58 (K8). The nobles' rising price.** On one state, do this three times. Set the progress of
`nobles` to the start value, assign `agent` to it (returns `true`), set seed 1, tick once, and
then set `nobles_favours` back to 0.

| Day | Start | Needs | Roll | Progress after | Needs after |
|---|---|---|---|---|---|
| 2 | 16 | 20 | 4 | 0 | 30 |
| 3 | 26 | 30 | 4 | 0 | 40 |
| 4 | 36 | 40 | 4 | 0 | 50 |

Each day logs the two lines of T57 for `nobles`, with its own day number, and nothing else.
After each tick, before the reset, `nobles_favours` is 1. At the end set the progress to 15:
`completion_percentage` is 30.0.

**T59 (K7, check 5). A full bank.** Do it once with `garrison` and `soldiers_favours` as the
task and its bank, and `nobles` as the other task; and once with `nobles` and `nobles_favours`,
and `garrison` as the other task.

1. Set the bank to 2. Assigning each of the three subordinates to the task returns `false` and
   changes nothing, as in T5.
2. Assigning `agent` and then `second` to the other task returns `true` both times.
3. Set the bank to 1. Assigning `third` to the task returns `true`. Assigning `agent` to it
   returns `false`, because `agent` is busy (check 4).
4. On a new state with the bank at 1, set `injured_days` of `agent` to 1. Assigning `agent` to
   the task returns `false`, and assigning `second` returns `true`.
5. On a new state with the bank at 1, set the task's progress to 4 below what it needs, assign
   `agent` and tick once. The bank is 2, nobody is on the task, and assigning `agent` or
   `second` to it returns `false`. Assigning `agent` to `informants` returns `true`.

**T60 (K7, K8). Informant Network while informants are active.** Set `informant_days` to 5 and
the progress of `informants` to 6. Assigning `agent` to it returns `true`. Tick once: the agent
rolls 4, and `informant_days` is 15, not 19 or 20. Tick again: it is 14.

**T61 (K8). A frozen day.** Make two states. In both, set `frozen_days` to 1 and quota's progress
to 7, and assign `second` to `garrison` and `third` to `informants`. In the first only, also
assign `agent` to quota. Tick both once. In both the whole log is:

```
Day 2: Third Administrator made 1 progress on Informant Network
Day 2: Second Administrator made 9 progress on Court the Garrison
```

Quota is at 7, `informants` at 1 and `garrison` at 9. `frozen_days` is 0, resources are
(52, 27, 20) and Next is 588. The first state still has `agent` on quota.

Then, on a new state, set `frozen_days` to 1 and the progress of `nobles` to 16, and assign
`agent` to it. Tick once. The log, banks and Next are those of T57 for `nobles`.

**T62 (K11). A worker on a granting task is injured.** Use the response setup for a small riot.
Set `threat.days_left` to 1 and the progress of `informants` to 2. Assign the workers to
`informants`, set the seed and tick once. The riot breaks out and injures `agent`. Then tick
again.

| Seed | Workers | Rolls on Day 3 | `informants` after Day 3 | `informants` after Day 4 | Next |
|---|---|---|---|---|---|
| 24 | `agent`, `second` | 1, 4 | 7, `["second"]` | 0, nobody | 401 |
| 7 | `agent` | 6 | 8, nobody | 8, nobody | 261 |

After Day 3 the `current_task` of `agent` is `""`, and their `injured_days` is 3. For seed 24 the
whole log is:

```
Day 3: Test Administrator made 1 progress on Informant Network
Day 3: Second Administrator made 4 progress on Informant Network
Day 3: The small riot has broken out.
Day 3: The riot injured Test Administrator, who cannot be assigned for 3 days.
Day 4: Second Administrator made 4 progress on Informant Network
Day 4: Task 'Informant Network' completed! Informants are active for 15 days.
Day 4: The riot froze work. Paying tasks will not advance tomorrow.
```

For seed 7 the only task line is `Day 3: Test Administrator made 6 progress on Informant Network`.

**T63 (K7, K11). Moved from a granting task to the response task.** Use the response setup. Set
the progress of `informants` to 5, assign `agent` and then `second` to it, and then `agent` to
`response`. All return `true`. At once, `informants` has progress 5 and `["second"]`, and response
has 0 and `["agent"]`. The log is empty and the generator's `state` has not changed. Tick once.
Next is 130, `informants` is at 0 with nobody, response is at 4 with `agent`, and the log is:

```
Day 3: Test Administrator made 4 progress on Stop the Gang Raid
Day 3: Second Administrator made 9 progress on Informant Network
Day 3: Task 'Informant Network' completed! Informants are active for 15 days.
```

Assigning `agent` to `informants` now returns `false` (check 4). Then repeat from the start
without `second`: after the tick `informants` is at 5 with nobody, response is at 4, Next is 926,
and the first line above is the whole log.

**T64 (K8). Two granting tasks on the same day.** Set the progress of `informants` and of
`garrison` to 6. Assign `second` to `garrison`, then `agent` to `informants`. Tick once. The log is:

```
Day 2: Test Administrator made 4 progress on Informant Network
Day 2: Task 'Informant Network' completed! Informants are active for 15 days.
Day 2: Second Administrator made 9 progress on Court the Garrison
Day 2: Task 'Court the Garrison' completed! +1 soldiers' favour.
```

The banks are 15, 1, 0. Both tasks are at 0, still in the same places, and all are freed.
Resources are (52, 27, 20) and Next is 588.

**T65 (K3, K8). Worked from the next tick.** Use the response setup. Assigning `agent` to
`garrison` returns `false` (check 3). Set the response task's progress to 8, assign `agent` to
`response` and tick once. The log is the four lines of T41, so `garrison` arrived on Day 3 and has
no progress line. Assigning `agent` to `garrison` and `second` to `informants` now returns `true`.
Tick again. `informants` is at 2, `garrison` at 6 and Next is 411. The new lines are:

```
Day 4: Second Administrator made 2 progress on Informant Network
Day 4: Test Administrator made 6 progress on Court the Garrison
```

**T66 (K11). A favour finishes the response task.** Use the response setup, then add `garrison` as
in step 2 of the granting setup. Set `soldiers_favours` to 1 and assign `agent`, then `second`, to
`response`. Call `call_in_garrison()`: it returns `true`. Without a tick:

- Every `current_task` is `""`, `threat` is `null`, and `tasks` is `quota`, `harvest`, `audit`,
  `informants`, `garrison`. `completed_tasks` is empty.
- The generator's `state` has not changed. The log is:

```
Day 2: A soldiers' favour was called in. The garrison made 12 progress on Stop the Gang Raid.
Day 2: Task 'Stop the Gang Raid' completed!
Day 2: The small underhive gang raid was averted.
```

Assigning `agent` to quota returns `true`. Tick once. The only new line is
`Day 3: Test Administrator made 4 progress on Foundry Quota`, and Next is 52.

**T67 (K11). A favour does not finish it.** As T66, but with the large gang raid and the response
task's progress at 3. After the call it is at 15 of 24 with `["agent", "second"]`, `threat` is not
`null`, and the log is only the first line of T66. Assigning `agent` to quota returns `false`. Tick
once. Next is 588, all are freed, and the new lines are:

```
Day 3: Test Administrator made 4 progress on Stop the Gang Raid
Day 3: Second Administrator made 9 progress on Stop the Gang Raid
Day 3: Task 'Stop the Gang Raid' completed!
Day 3: The large underhive gang raid was averted.
```

**T68 (K3, K4). No second arrival.** Three states, each with the task that would arrive already
in `tasks`.

| Setup | Steps | Whole log | Next |
|---|---|---|---|
| response setup, then add `garrison` as in T66, its progress 5; response's progress 8 | assign `agent` to `response`, tick once | the first three lines of T41 | 52 |
| granting setup with seed 63, progress of `informants` 5 | tick once | `Day 2: THREAT: A small underhive gang raid is forming. It strikes in 3 days.` | 588 |
| granting setup, `tribute.days_until_due` 1 | tick once | `Day 2: Imperial tribute of 30 Materials paid.` | 130 |

No id is in `tasks` twice. The progress of 5 is kept in the first two. In the second, `tasks` is
the six of the granting setup and then `response`.

## What these changes touch

This is about the Stage D rules. The Stage C ones are built.

**Files in `scripts/`:**

| File | Change |
|---|---|
| `scripts/sim/sim_task.gd` | `Grant`, `grant`, and the tenth argument (K1, K3) |
| `scripts/sim/game_state.gd` | `add_task`, `has_task` and the arrivals (K3), the full bank (K7), finishing a granting task and the arrival after task work (K8, K9) |

They also need `informant_days`, `soldiers_favours`, `nobles_favours` and the new constants,
which `favours.md` owns.

**Existing tests that break.** Found by running the whole suite on a throwaway build with the
Stage D rules. All of them break because a task or an arrival line is now there. With only the new
lists and lines of this spec put in, they all pass.

| File | Method | What is new |
|---|---|---|
| `tests/test_tasks.gd` | `test_t39_the_response_task` | `informants` in the lists |
| `tests/test_tasks.gd` | `test_t40_one_two_and_three_workers` | `informants` in the lists |
| `tests/test_tasks.gd` | `test_t41_finished_with_nobody_or_somebody_still_to_come` | the arrival line, `informants` and `garrison` |
| `tests/test_tasks.gd` | `test_t42_a_riot_is_put_down` | the arrival line, `informants` and `garrison` |
| `tests/test_tasks.gd` | `test_t43_moved_from_a_shared_paying_task` | `informants` in the lists |
| `tests/test_tasks.gd` | `test_t44_moved_from_a_paying_task_held_alone` | `informants` in the lists |
| `tests/test_tasks.gd` | `test_t45_moved_from_the_audit` | `informants` in the lists |
| `tests/test_tasks.gd` | `test_t47_repeating_an_assignment_to_the_response_task` | `informants` in the lists |
| `tests/test_tasks.gd` | `test_t49_a_frozen_day_and_the_day_after` | `informants` in the lists |
| `tests/test_tasks.gd` | `test_t52_finished_on_a_frozen_day` | the arrival line, `informants` and `garrison` |
| `tests/test_tasks.gd` | `test_t54_a_raid_strikes` | the arrival line, `informants` and `garrison` |
| `tests/test_tasks.gd` | `test_a_move_from_a_task_that_is_gone` | `informants` in the lists |

- No test in `tests/test_sim_task.gd` breaks. The new argument is last and has a default.
- `test_t1_defaults` and `test_t3_starting_tasks` in `tests/test_tasks.gd`, and `test_t1_defaults`
  in `tests/test_sim_task.gd`, still pass, but T1 and T3 now ask for `grant` as well.
- Tests in other files break for the same reason. The specs those tests belong to list them.

## Open questions

The owner has not made these choices. Each has a default, so none of them blocks the
builder.

1. **Can a busy subordinate be moved to the response task?** Default: yes, at once, and to
   no other task. Stage C asks for at least 70% of threats averted when the best Security
   subordinate works the response task whenever one exists. In the planner's rough Python
   model, waiting for that subordinate to become free averted about 57%, and moving them at
   once about 80%.
2. **Does a moved subordinate go back to the old task when the threat is over?** Default:
   no. The player assigns them again, as after a payout.
3. **Should the log mention a move, or the paying tasks skipped by a freeze?** Default: no.
   The freeze has its own line, the day before (`threats.md`).
4. **Does the audit advance on a frozen day?** Default: yes. The roadmap names only paying
   tasks.
5. **Can someone be put on a paying task while work is frozen?** Default: yes. They start
   when the freeze is over.
6. **Are the three response descriptions good?** Default: the wording in K3, with no
   numbers.
7. **Do the workers after the finishing roll still roll?** Default: no. They lose that day,
   on a paying task and on the response task.
8. **Is progress above the requirement lost on a paying task?** Default: yes. It goes
   back to 0.
9. **Should the log say that one of several workers is missing?** The game never removes
   a subordinate, so this cannot happen in play. Default: no line unless nobody is left.
10. **What do several workers add to a paying duration-based task?** There is none in the
    game. Default: 1 each per day.
11. **What is the percentage of a task that requires 0?** The prototype raises a division
    error. Default: `100.0`, because the task counts as complete.
12. **Should a task that requires 0 be logged and listed as completed?** Default: no, it is
    dropped silently and never pays.
13. **Should the log report the progress actually added?** On an overshoot it reports the
    full roll. Default: keep the full roll.
14. **Should the player be able to unassign a subordinate?** Default: no, as before. Moving
    to the response task is the only way.
15. **Should a refusal say why?** Only one general message is shown, also for an injured
    subordinate. Default: keep that.
16. **Are the descriptions of the two paying tasks good?** Default: the wording in K5, with
    no numbers.
17. **Does a work freeze stop the granting tasks?** Default: no. The roadmap says that a freeze
    stops paying tasks, and a granting task is not one.
18. **Are the wording of the arrival and completed lines, and the three descriptions, good?**
    Default: the wording in K3 and K9.
19. **Where in the day does a new task arrive?** The roadmap gives only the event. Default:
    straight after the event's own line, or after all task work when a threat is averted or put
    down. It is always at the end of the list.
20. **Which refusal comes first when several apply?** Every refusal looks the same to the player.
    Default: injured, then unknown task, then busy, then a full bank.
21. **Can a busy subordinate be moved to a granting task?** Default: no. Stage C allows it only
    for the response task.
22. **Does the nobles' price ever stop rising or come down?** Default: no.
