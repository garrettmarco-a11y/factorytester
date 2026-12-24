# Tasks

A task is a piece of work in one governance area. The player assigns
subordinates to it and it advances once per day. When it is finished, everyone on
it is free again. There are three kinds:

- A **paying** task then adds its payout to the stockpile and starts again from 0.
- The **response task** exists only while a threat does. Finishing it ends the threat.
- A **plain** task does neither, and is over for good. The audit is the only one.

**Authority.** The Godot game is the authority on its own behaviour. Rules marked
"Stage B" or "Stage C" come from that section of `hub/decisions.md`, followed by the
entry's name. "Roadmap, Stage C" means the acceptance lines under "Stage C" in
`hub/roadmap.md`, followed by the line's first words. The other rules came from
`reference/grimdark_system_admin.py`, which is now only a record. The function names
in brackets say where each of those rules was read. A rule marked "default" is a
choice listed under "Open questions".

Related specs:

- `threats.md`: when a threat forms and strikes, who is injured, when work freezes,
  the log lines of all of these, and the table of Stage C constants.
- `dice-pools.md` and `subordinates.md`: the roll, the need bonus, the
  governance areas and the subordinate's fields, `injured_days` included.
- `resources.md`: the stockpile that a payout goes into.
- `daily-tick.md`: where task work falls within the day.
- `main-screen.md`: screen layout and wording.

## What the player sees

- A new game starts with three active tasks and nobody assigned: Foundry Quota,
  Hydroponics Harvest and Test Action: Administrative Audit. (Stage B, "The starting
  task list")
- Each active task shows its name, area, progress, required progress, percentage
  and description, and who is assigned if anyone is. (`GDSAGui._update_tasks`)
- When a threat forms, a Security task to stop it appears at the end of the list. It
  goes when it is finished or when a raid strikes. While a riot lasts, it stays.
  (Stage C, "Threats count down", "Raids strike once and leave" and "Riots last until
  put down")
- The player picks a subordinate and a task and presses Assign. A message says
  whether it worked. If it was refused, the message does not say why.
  (`GDSAGui._assign_task`)
- Several subordinates can work on the same paying task, and on the response task.
  The audit takes only one. (Stage B, "Several subordinates may work the same paying
  task"; Stage C, "Several subordinates may share a response task")
- Assigning a busy subordinate to the response task moves them there at once. The task
  they left keeps its progress and its other workers. A busy subordinate cannot be
  given any other task. (Default, open question 1)
- An injured subordinate cannot be given any task. (Stage C, "Injury is temporary")
- The choices include every subordinate and every active task, even busy or injured
  subordinates and taken tasks. (`GDSAGui._update_comboboxes`)
- Each day the log says how much progress each subordinate made, and when a task
  completes. For a paying task, that line also names the payout. For the response
  task, the next line says how the threat ended. (Stage B, "Tasks pay out and
  repeat"; Roadmap, Stage C, "Each threat adds")
- On a day when work is frozen, the paying tasks do not move and the log has no lines
  about them. Their workers stay on them and go on the day after. The audit and the
  response task go on as usual. (Roadmap, Stage C, "A work freeze")
- A finished paying task stays in the list at 0%, with nobody assigned, ready to
  be assigned again. Nobody goes back to it by themselves. (Stage B, "Tasks pay out
  and repeat")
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

- A **paying** task is one with `payout_amount` above 0. Nothing else decides it.
  (Stage B, "Tasks pay out and repeat")
- The **response task** is the one with `is_response` `true`. Nothing else decides it:
  not its id, its name or its area. (Stage C, "Threats count down")
- An id is never in `assigned_subordinates` twice.
- Tasks and subordinates have ids as well as names. `assigned_subordinates` and
  the subordinate's `current_task` hold ids. (`hub/decisions.md`, "Display names
  and internal ids are distinct")
- `duration_ticks` and `payout_type` use `-1` for "none", because a GDScript `int`
  cannot be null.

### K2. Kinds of task

**What finishing it does.** Three kinds:

| Kind | Which | Workers | When it is finished | On a frozen day |
|---|---|---|---|---|
| Paying | `payout_amount` above 0 | any number | pays, goes back to 0 and stays in `tasks` | skipped |
| Response | `is_response` is `true` | any number | ends the threat and leaves `tasks`; not listed as completed | advances |
| Plain | neither | one | moves to `completed_tasks` | advances |

(Stage B, "Tasks pay out and repeat" and "Several subordinates may work the same paying
task"; Stage C, "Several subordinates may share a response task" and "Averting a threat
is its own reward"; Roadmap, Stage C, "A work freeze")

**How it advances.** Two ways:
(`Task`, `GameState.add_task`, `GameState.advance_tick`)

| Way | `duration_ticks` | Progress per worker per tick | Random draws |
|---|---|---|---|
| Skill-based | `-1` | That worker's `roll_for_area` for the task's `area` | Those of the roll |
| Duration-based | 0 or more | Exactly 1 | None |

A duration-based task never calls `roll_for_area`, so dice and the need bonus
have no effect on it.

A paying or plain task can advance either way. In play, the two paying tasks are
skill-based, the audit is duration-based, and the response task is skill-based and
rolls Security.

### K3. Creating a task

`GameState.add_task(id, name, area, required_progress = 10, description = "",
duration_ticks = -1, payout_type = -1, payout_amount = 0, is_response = false)`
creates a task and appends it to the end of `tasks`. (`GameState.add_task`; the two
payout arguments are Stage B, the last one is Stage C) `SimTask.new` takes the same
arguments in the same order.

- `is_response` is a new ninth argument, after all the present ones. Their order and
  defaults do not change, so no present call changes.
- If a duration is given, `required_progress` is set to the duration, and any
  `required_progress` passed in is ignored.
- The new task has progress 0 and nobody assigned.
- Nothing is logged and no draws are made.
- The caller must give each task a different id, and must give a paying task a
  valid `payout_type`. A response task must have no payout and no duration. None of
  this is checked.

**The response task.** When a threat forms, the threat step adds its task with
`add_task`, so it is last in `tasks`. (Roadmap, Stage C, "Each threat adds";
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

### K4. Lists

`GameState` holds `tasks` (active) and `completed_tasks`. In a new game `tasks`
is filled by K5 and `completed_tasks` is empty. Only a finished plain task is ever
added to `completed_tasks`. (`GameState.__init__`; Stage B, "Tasks pay out and repeat")

The response task is in `tasks` exactly while `GameState.threat` is not `null`, looked
at between ticks. It leaves in one of two ways, and everyone on it is then free:

- It is finished (K8). (Roadmap, Stage C, "Each threat adds")
- A raid strikes. The threat step removes it, and its progress is lost. (Roadmap, Stage C, "A raid that strikes"; `threats.md`, H5)

A riot that breaks out leaves the task, its progress and its workers as they are.
(Stage C, "Riots last until put down")

### K5. The starting tasks

Three tasks, in this order. (Stage B, "Two paying tasks, both Logistics" and "The
starting task list")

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
5. The task is plain, and its `assigned_subordinates` holds a different subordinate.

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

- A paying task and the response task accept any number of subordinates. (Stage B,
  "Several subordinates may work the same paying task"; Stage C, "Several subordinates
  may share a response task")
- A plain task accepts one. (Stage B, the same entry)
- A subordinate still has one task at a time.
- Any subordinate may take a task in any area.
- Check 2 applies to all three kinds of task.

**Moving.** (Default, open question 1; it serves Roadmap, Stage C, "Over 200 games",
which asks for at least 70% of threats averted)

- The task they left keeps its progress and its other workers, in their order. If
  nobody is left, it waits like any unassigned task, with no paused line. This is so
  for a paying task and for the audit.
- It works in one direction only. Someone on the response task is refused every other
  task by check 4, until the response task is finished or gone.
- They do not go back to the old task afterwards. The player assigns them again.
- There is still no function that only unassigns.

**Every assignment.**

- Repeating an existing assignment, also to the response task, passes every check,
  returns `true` and changes nothing. The subordinate keeps their place in the list.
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
   Its workers stay on it. (Roadmap, Stage C, "A work freeze")
3. Remove from `assigned_subordinates` every id that nobody in `subordinates` has.
   The others keep their order.
   - If someone is left, go on with them. Nothing is logged about the missing.
   - If nobody is left, log the paused line (K9) once, however many were missing,
     and go on to the next task. Progress is kept and no draws are made, for
     either kind of task.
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
      set `progress` to 0. If it is plain, append it to `completed_tasks`. If it is the
      response task, do neither.
   4. Log the completed line (K9).
   5. If it is the response task, log the line that says how the threat ended (K9),
      then set `GameState.threat` to `null`. (Roadmap, Stage C, "Each threat adds";
      Stage C, "Riots last until put down")

After every task has been processed:

1. Remove all complete tasks from `tasks`. The others keep their order. A paying task
   that has just been finished is at 0, so it is not complete and keeps its place. A
   finished response task goes here. Do not remove tasks during the loop, as that
   would skip the task after the removed one.
2. If `frozen_days` is above 0, take 1 off it. This comes after all the work, so the
   whole day was frozen. (Roadmap, Stage C, "A work freeze")

Income, the meal and the threat step come later in the day (`daily-tick.md`). The
threat step can add a response task, remove one, set `frozen_days` or injure someone,
so all of these count from the next day's work on.

Workers on the response task take turns by the same step 4 as on a paying task: they
roll Security in the order they were assigned and share its progress. (Stage C,
"Several subordinates may share a response task")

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
| Paused | `Day <day>: Task '<task name>' paused because its assigned subordinate is missing.` |

- The payout in the paying line is the task's `payout_amount` and the name from
  `ResourceStockpile.type_name`. Example:
  `Day 4: Task 'Foundry Quota' completed! +12 Materials.` (Stage B, "Tasks pay out
  and repeat")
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

In all three cases, everyone who was on it can be given a new task before the next
tick.

### K11. How a subordinate leaves a task

These are the only ways. In every one the subordinate's `current_task` becomes `""`, or
`response` if they were moved. (Finished: Stage B, "Tasks pay out and repeat". Moved:
default, open question 1. The last two: `threats.md`, H5 and H7)

| Way | Who leaves | The task afterwards |
|---|---|---|
| The task is finished (K8) | everyone on it | as in K10 |
| They are moved to the response task (K7) | that subordinate | keeps its progress and its other workers |
| They are injured in a riot | that subordinate | keeps its progress and its other workers |
| A raid strikes | everyone on the response task | gone, with its progress |

This replaces the earlier rule that a subordinate left a task only when it was
finished.

**A task that loses its last worker** by a move or an injury stays in `tasks` with its
progress. It waits as any unassigned task does (K8, step 1): no paused line, no draws.
Any free subordinate can take it, and so can one who moves to it if it is the response
task. (Roadmap, Stage C, "An injured subordinate"; `threats.md`, H7)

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
- **A freeze.** Only the work is skipped. Every paying task keeps its progress, its
  workers and their order, whether it is skill-based or duration-based. (Roadmap,
  Stage C, "A work freeze")
- **A missing worker on a frozen paying task.** The task is skipped before missing
  workers are looked for. They stay in the list and nothing is logged that day. (K8,
  step 2)
- **`frozen_days` above 1.** Each day of task work takes 1 off, so 2 freezes two days. The
  game sets it only to `Balance.FREEZE_DAYS`. (`threats.md`, H7)
- **The response task is finished on a frozen day.** It ends the threat as usual, and
  does not lift the freeze. (K8)
- **Progress above the requirement.** It is lost, on every kind of task. A paying task
  goes back to exactly 0 and does not carry the extra over. (Stage B, "resets the task to 0%")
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
  - The next tick removes it from `tasks`. There is no log line, no payout even if
    it is a paying task, and it is not added to `completed_tasks`.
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
  task that has since been finished. If it pays, assigning to it works. If not, it
  is refused by K7, check 3. (`GDSAGui._assign_task`)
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
   and the response task is last in `tasks`.

| Threat | Small | Large |
|---|---|---|
| gang raid | 63 | 24 |
| bandit raid | 85 | 2 |
| riot | 18 | 480 |

3. Set the resources to 100 Materials, 100 Biologics and 20 Minerals, set
   `tribute.days_until_due` to 100, and clear `events_log`.
4. Set seed 1.

The test then makes its own changes. The next tick is day 3. `threat.days_left` is 3 or
4 at this point, so nothing strikes on day 3 unless the test sets it lower.

**Other systems.** A tick also draws for resources, feeds the population, does the
threat step, and may log hunger, tribute or an event (`daily-tick.md`). These come after
task work, so the first lines a tick adds are the task lines. "Task lines" below means
lines containing `progress on`, `completed!` or `paused because`. Tests need not turn
the other systems off.

**The threat step.** While there is no threat, each day's step draws `randf()` against
0.08, or 0.24 on a hungry day, after the meal. The values below include that draw. With
these seeds:

- A large bandit raid forms on Day 3 in T14, T34 and T37. It adds a response task at the
  end of `tasks`, which changes nothing those tests check.
- In every other test no threat forms, apart from the one that the response setup makes.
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

**`test_task_cannot_be_assigned_to_two_agents`** (K7, check 5)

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
`duration_ticks` -1, `payout_type` -1, `payout_amount` 0 and `is_response` `false`.
`events_log` is empty. Then add one with all nine arguments, the last `true`:
`is_response` is `true`.

**T2 (K3). Duration sets the requirement.** Add a task with `required_progress`
99 and `duration_ticks` 5. Expect required 5 and duration 5. Then add another
task: it is last in `tasks`. Then add one with `payout_type` `BIOLOGICS` and
`payout_amount` 7: both fields hold those values.

**T3 (K4, K5). Starting tasks.** Construct a `GameState` and change nothing.
Expect three `tasks` that match both tables in K5 exactly, in that order, each with
progress 0, nobody assigned and `is_response` `false`:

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
| `second` | `a` | check 5, a plain task |

Check 2 is tested in T48.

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
| `second` to `audit` | `false` | check 5 |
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
small gang raid. "Quota", "harvest", "audit" and "response" are the tasks with those ids.

**T39 (K3, K4). The response task.** Do the response setup for each of its six seeds, but
stop before step 3. Expect four tasks, `quota`, `harvest`, `audit` and `response`, in that
order. The last has the name, description and area of K3, `is_response` `true`, progress 0,
nobody assigned, `duration_ticks` -1, `payout_type` -1 and `payout_amount` 0. It needs 12
for the three small threats and 24 for the three large ones; take both numbers from
`Balance`. The other three have `is_response` `false`. `completed_tasks` is empty.

**T40 (K7, K8, K9). One, two and three workers.** Assign the workers in the order given.
Every assignment returns `true`. Tick once.

| Threat | Assigned, in order | Rolls, in order | Response progress | Next |
|---|---|---|---|---|
| small gang raid | `agent` | 4 | 4 of 12 | 926 |
| small gang raid | `second`, `agent` | 8, 1 | 9 of 12 | 130 |
| large gang raid | `third`, `agent`, `second` | 1, 1, 10 | 12 of 24 | 52 |

There is one progress line for each roll and no other line, for example
`Day 3: Second Administrator made 8 progress on Stop the Gang Raid`. All the workers stay
on the task, in the same order. Repeat the first row with the agent's Logistics and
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
```

In the last row it is three progress lines and the same two lines after them. In all four:

- `tasks` is `quota`, `harvest`, `audit`. `completed_tasks` is empty, so the response task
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
```

**T43 (K7, K11). Moved from a paying task with another worker on it.** Set quota's progress
to 7. Assign `agent`, then `second`, to quota. Then assign `agent` to `response`: it returns
`true`. Expect at once:

- Quota has progress 7 and `["second"]`. Response has progress 0 and `["agent"]`.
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
Tick once. Quota is unchanged, response is at 4, Next is 926, and the whole log is
`Day 3: Test Administrator made 4 progress on Stop the Gang Raid`. There is no paused line.

**T45 (K7, K11). Moved from the audit.** Set the audit's progress to 3. Assign `agent` to
`audit`, then to `response`. Both return `true`, and the audit has progress 3 and nobody.
Assigning `second` to `audit` now returns `true`. Tick once. The audit is at 4 with
`second`, response is at 4 with `agent`, Next is 926, and the whole log is:

```
Day 3: Second Administrator made 1 progress on Test Action: Administrative Audit
Day 3: Test Administrator made 4 progress on Stop the Gang Raid
```

**T46 (K7, check 4). No way back.** Assign `agent` to `response`. Then assigning `agent` to
`quota`, to `harvest` and to `audit` each returns `false` and changes nothing, as in T5.
`agent` is still the only one on response.

**T47 (K7). Repeating an assignment to the response task.** Assign `second` to quota, then
`agent` and `second` to `response`, then `agent` to `response` again. All return `true`. The
list is `["agent", "second"]`, not `["second", "agent"]`, and quota has nobody. Repeating
it once more leaves both tasks, both `current_task` fields, the log and the generator's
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

- Quota is still at 7 and harvest at 3. The audit is at 1 and response at 1.
- `frozen_days` is 0. Resources are (101, 98, 21).

The first still has `agent` on quota. The generator's `state` is the same in both, so the
only draw of task work was the D3 of `third`: a frozen paying task draws nothing.

Tick the first state again. It adds these lines, and Next is 912:

```
Day 4: Test Administrator made 2 progress on Foundry Quota
Day 4: Second Administrator made 1 progress on Test Action: Administrative Audit
Day 4: Third Administrator made 3 progress on Stop the Gang Raid
```

Quota is at 9, the audit at 2 and response at 4.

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
whole log is the three lines of T41, Next is 52, `threat` is `null` and `frozen_days` is 0.
Quota is at 0 with `second` still on it.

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
`quota`, `harvest`, `audit`, `completed_tasks` is empty, `threat` is `null`, every
`current_task` is `""`, and the whole log is:

```
Day 3: Test Administrator made 4 progress on Stop the Gang Raid
Day 3: Third Administrator made 1 progress on Stop the Gang Raid
Day 3: The small underhive gang raid struck and took 15 Biologics.
```

## What these changes touch

**Files in `scripts/`:**

| File | Change |
|---|---|
| `scripts/sim/sim_task.gd` | `is_response`, and the ninth argument (K1, K3) |
| `scripts/sim/game_state.gd` | `add_task` (K3), assignment and moving (K7), task work and the freeze (K8), finishing the response task (K8 to K10) |

They also need `Threat`, `GameState.threat`, `GameState.frozen_days`,
`Subordinate.injured_days` and the new constants, which other specs own. Nothing in
`scripts/ui/` breaks.

**Existing tests that break.** Found by running the whole suite on a throwaway build with
the Stage C rules. On their own, the rules in this file break none: no test there has a
threat, a freeze or an injury. These break once the threat step runs as well:

| File | Method | Why |
|---|---|---|
| `tests/test_tasks.gd` | `test_duration_task_completes_on_fifth_tick_and_releases_agent` | A threat forms on Day 3 and adds a task. Use seed 3 |
| `tests/test_tasks.gd` | `test_t27_the_same_task_again` | The daily draw moves the later rolls. New seed and values |
| `tests/test_tasks.gd` | `test_t29_three_workers_over_two_days` | The same. New rolls on Day 3 |
| `tests/test_tasks.gd` | `test_t35_the_audit_finishes_as_before` | A threat forms on Day 3 and adds a task. Use seed 3 |
| `tests/test_balance.gd` | `test_t24_simple_policy`, `test_t25_exact_last_days` | The policy assigns an injured subordinate, which K7, check 2 now refuses, and the test stops at any refusal. `daily-tick.md` owns the new policy and values |

- `test_t1_defaults`, `test_t3_starting_tasks` and `test_t5_refusals` in
  `tests/test_tasks.gd` still pass, but T1, T3 and T5 now ask for more.
- The threat step also moves the draws in tests of other files that have nothing to do
  with tasks. The specs those tests belong to list them.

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
