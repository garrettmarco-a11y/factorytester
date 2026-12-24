# Tasks

A task is a piece of work in one governance area. The player assigns
subordinates to it and it advances once per day. When it is finished, everyone on
it is free again. A **paying** task then adds its payout to the stockpile and
starts again from 0. A task that does not pay is over for good.

**Authority.** The Godot game is the authority on its own behaviour. The rules
marked "Stage B" are new and come from "Stage B" in `hub/decisions.md`; several
workers on one task comes from the acceptance policy under "Stage B" in
`hub/roadmap.md`. The other rules came from `reference/grimdark_system_admin.py`,
which is now only a record. The function names in brackets say where each of those
rules was read.

Related specs:

- `dice-pools.md` and `subordinates.md`: the roll, the need bonus, the
  governance areas and the subordinate's fields.
- `resources.md`: the stockpile that a payout goes into.
- `daily-tick.md`: where task work falls within the day.
- `main-screen.md`: screen layout and wording.

## What the player sees

- A new game starts with three active tasks and nobody assigned: Foundry Quota,
  Hydroponics Harvest and Test Action: Administrative Audit. (Stage B)
- Each active task shows its name, area, progress, required progress, percentage
  and description, and who is assigned if anyone is. (`GDSAGui._update_tasks`)
- The player picks a subordinate and a task and presses Assign. A message says
  whether it worked. If it was refused, the message does not say why.
  (`GDSAGui._assign_task`)
- Several subordinates can work on the same paying task. The audit takes only
  one. (Stage B)
- The choices include every subordinate and every active task, even busy
  subordinates and taken tasks. (`GDSAGui._update_comboboxes`)
- Each day the log says how much progress each subordinate made, and when a task
  completes. For a paying task, that line also names the payout. (Stage B)
- A finished paying task stays in the list at 0%, with nobody assigned, ready to
  be assigned again. Nobody goes back to it by themselves. (Stage B)
- A finished task that does not pay leaves the active list. The completed list is
  not shown anywhere; the log is the only record the player sees.
  (`GDSAGui._update_tasks`)
- The player cannot unassign a subordinate, cancel a task or create a task.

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

- A **paying** task is one with `payout_amount` above 0. Nothing else decides it.
  (Stage B, "Tasks pay out and repeat")
- `assigned_subordinates` replaces `assigned_subordinate`, which held one id. The
  old field is removed, not kept beside the new one. An id is never in the list
  twice. (Roadmap, Stage B acceptance policy)
- Tasks and subordinates have ids as well as names. `assigned_subordinates` and
  the subordinate's `current_task` hold ids. (`hub/decisions.md`, "Display names
  and internal ids are distinct")
- `duration_ticks` and `payout_type` use `-1` for "none", because a GDScript `int`
  cannot be null.

### K2. Two kinds of task

(`Task`, `GameState.add_task`, `GameState.advance_tick`)

| Kind | `duration_ticks` | Progress per worker per tick | Random draws |
|---|---|---|---|
| Skill-based | `-1` | That worker's `roll_for_area` for the task's `area` | Those of the roll |
| Duration-based | 0 or more | Exactly 1 | None |

A duration-based task never calls `roll_for_area`, so dice and the need bonus
have no effect on it.

Either kind can pay or not pay. In a new game the two paying tasks are
skill-based and the audit is duration-based.

### K3. Creating a task

`GameState.add_task(id, name, area, required_progress = 10, description = "",
duration_ticks = -1, payout_type = -1, payout_amount = 0)` creates a task and
appends it to the end of `tasks`. (`GameState.add_task`; the last two arguments are
Stage B) `SimTask.new` takes the same arguments in the same order.

- If a duration is given, `required_progress` is set to the duration, and any
  `required_progress` passed in is ignored.
- The new task has progress 0 and nobody assigned.
- Nothing is logged and no draws are made.
- The caller must give each task a different id, and must give a paying task a
  valid `payout_type`. Neither is checked.

### K4. Lists

`GameState` holds `tasks` (active) and `completed_tasks`. In a new game `tasks`
is filled by K5 and `completed_tasks` is empty. A paying task is never added to
`completed_tasks`. (`GameState.__init__`; Stage B, "Tasks pay out and repeat")

### K5. The starting tasks

Three tasks, in this order. (Stage B, "Two paying tasks, both Logistics" and "The
starting task list")

| `id` | `name` | Area | Kind | Required | Pays |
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
- This list replaces the four tasks of the prototype. `mining`, `patrol` and
  `nobles` are removed; `audit` is unchanged.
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
2. No task in `tasks` has that id and is not complete. This covers an unknown
   id, a task already moved to `completed_tasks`, and a complete task still in
   `tasks`.
3. The subordinate's `current_task` is set, and is a different task.
4. The task does not pay, and its `assigned_subordinates` holds a different
   subordinate.

A refusal returns `false` and changes nothing.

Otherwise the subordinate's `current_task` is set to the task's id, the
subordinate's id is added to the end of the task's `assigned_subordinates` unless
it is already there, and it returns `true`.

- A paying task accepts any number of subordinates. (Roadmap, Stage B acceptance
  policy: it puts a third subordinate on a task that another already holds.) See
  open question 1.
- A task that does not pay accepts one, as before.
- A subordinate still has one task at a time.
- Repeating an existing assignment passes every check, returns `true` and
  changes nothing. The subordinate keeps their place in the list.
- An assignment never changes progress, never logs anything and makes no draws,
  whether it succeeds or is refused.
- Any subordinate may take a task in any area.

### K8. One tick of task work

(`GameState.advance_tick`)

The day number has already gone up when task work starts, so the log lines of
the first tick of a game say `Day 2`.

Go through `tasks` in list order, not in the order of `subordinates`. For each
task:

1. If nobody is assigned, or the task is already complete, skip it. No log line,
   no draws, no change.
2. Remove from `assigned_subordinates` every id that nobody in `subordinates` has.
   The others keep their order.
   - If someone is left, go on with them. Nothing is logged about the missing.
   - If nobody is left, log the paused line (K9) once, however many were missing,
     and go on to the next task. Progress is kept and no draws are made, for
     either kind of task.
3. Each worker takes a turn, in the order of `assigned_subordinates`:
   1. Get the amount: 1 for a duration-based task, otherwise the worker's roll (K2).
   2. Set `progress` to `progress + amount`, but no higher than
      `required_progress`. Anything above is lost.
   3. Log the progress line (K9), with the amount before the cap.
   4. If the task is now complete, stop. The workers after this one take no turn
      today: no roll, no draws, no log line.
4. If the task is complete, finish it:
   1. Set the `current_task` of everyone in `assigned_subordinates` to `""`,
      including those who took no turn today.
   2. Empty `assigned_subordinates`.
   3. If the task pays, add `payout_amount` of `payout_type` to `resources` and set
      `progress` to 0. If it does not, append it to `completed_tasks`.
   4. Log the completed line (K9).

After every task has been processed, remove all complete tasks from `tasks`. The
others keep their order. A paying task that has just been finished is at 0, so it
is not complete and keeps its place. Do not remove tasks during the loop, as that
would skip the task after the removed one.

Where this comes from: several workers sharing one task's progress follows from the
roadmap's Stage B acceptance policy. The payout, the release and the reset to 0 are
"Tasks pay out and repeat" in `hub/decisions.md`. The rest is
`GameState.advance_tick`.

### K9. Log lines

Each is appended to `events_log`. `<day>` is the new day number. Names are
display names, never ids. (`GameState.advance_tick`)

| Line | Exact text |
|---|---|
| Progress | `Day <day>: <subordinate name> made <amount> progress on <task name>` |
| Completed, does not pay | `Day <day>: Task '<task name>' completed!` |
| Completed, pays | `Day <day>: Task '<task name>' completed! +<amount> <resource name>.` |
| Paused | `Day <day>: Task '<task name>' paused because its assigned subordinate is missing.` |

- The payout in the paying line is the task's `payout_amount` and the name from
  `ResourceStockpile.type_name`. Example:
  `Day 4: Task 'Foundry Quota' completed! +12 Materials.` (Stage B, "Tasks pay out
  and repeat")
- The progress line has no quotes round the task name and no full stop. The
  others have single quotes round it.
- There is one progress line for each worker who took a turn, in turn order.
  (Roadmap, Stage B acceptance policy)
- A task's lines stay together: its progress lines, then completed. They come
  before any line from the next task in the list.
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

**A task that does not pay** (`GameState.advance_tick`):

- It stays in `completed_tasks`, in order of completion, with `progress` equal to
  `required_progress` and nobody assigned. It is never changed again.
- It changes no resource.

In both cases, everyone who was on it can be given a new task before the next tick.

## Edge cases

- **No unassigning.** There is no function for it. A subordinate leaves a task only
  when it is finished. (`GameState`, `GDSAGui`)
- **Progress above the requirement.** It is lost. A paying task goes back to
  exactly 0 and does not carry the extra over. (Stage B, "resets the task to 0%")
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
  - None of the starting tasks is like this.
- **Roll of 0.** An empty pool without the need bonus rolls 0. The line
  `made 0 progress` is still logged and the task stays assigned.
  (`GameState.advance_tick`)
- **Paused task.** It stays in `tasks` with its progress, and any free
  subordinate can take it. On later ticks it is skipped as unassigned, so the
  paused line appears once. (`GameState.advance_tick`)
- **Missing subordinate who comes back.** Dropping them from a task does not touch
  the missing subordinate's `current_task`. If they were put back in `subordinates`,
  they could be assigned only to that same task. The game never removes
  subordinates, so this does not happen in play. (`GameState.advance_tick`,
  `GameState.assign_subordinate_to_task`)
- **Out-of-step fields.** The tick reads only the task's
  `assigned_subordinates`. It does not check that the subordinate's
  `current_task` agrees. (`GameState.advance_tick`)
- **Finished task still selected.** The task choice on screen can still hold a
  task that has since been finished. If it pays, assigning to it works. If not, it
  is refused by K7, check 2. (`GDSAGui._assign_task`)
- **Several completions in one tick.** Each is handled in list order, with its own
  payout. Those that do not pay are removed together at the end.
  (`GameState.advance_tick`)

## How to test

Tests go in `tests/test_tasks.gd`. They need no scene.

**Standard setup.** Construct a `GameState`. Replace `subordinates` with one
subordinate: id `agent`, name "Test Administrator", each pool one D6, no need.
Empty `tasks`, `completed_tasks` and `events_log`. In tests that roll, set the
state's generator to `seed = 1` after this setup, because construction makes
draws.

**Second subordinate**, where a test asks for one: id `second`, name
"Second Administrator", each pool one D10.

**Third subordinate**, where a test asks for one: id `third`, name
"Third Administrator", each pool one D3.

**Starting-list setup**, where a test asks for it: the standard setup, but keep the
three starting tasks in `tasks`. Set `required_progress` to 15 and `payout_amount` to
12 on `quota` and `harvest`, so that tuning `Balance` does not break the test; T3 is
the one that checks `Balance`. Set any starting progress a test asks for directly.

**Other systems.** A tick also draws for resources, feeds the population, and may
log tribute, hunger or an event (`daily-tick.md`). These come after task work, so the first lines a tick
adds are the task lines. "Task lines" below means lines containing
`progress on`, `completed!` or `paused because`. Tests need not turn the other
systems off.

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
setup. None of their tasks pays. Four keep their meaning: the first changes only the
field name, and the next three change nothing. The fifth is the same rule with a list
of one missing worker.

**`test_duration_task_completes_on_fifth_tick_and_releases_agent`** (K2, K7, K8, K10)

- Setup: add task `five`, "Five Tick Test", Intelligence, `duration_ticks` 5.
- Steps: assign `agent` to `five`, then tick five times.
- Expect: the assignment returns `true`. After each of ticks 1 to 4,
  `completed_tasks` is empty, `tasks` has one task, its progress is 1, 2, 3, 4
  in turn, and the agent's `current_task` is `five`. After tick 5,
  `completed_tasks` holds only "Five Tick Test", `tasks` is empty, the agent's
  `current_task` is `""`, the task's `assigned_subordinates` is empty, and a log
  line contains `completed!`.

**`test_busy_agent_cannot_be_assigned_to_second_task`** (K7, check 3)

- Setup: add `first`, "First", Logistics, required 100, and `second_task`,
  "Second", Security, required 100.
- Steps: assign `agent` to `first`, then to `second_task`.
- Expect: `true`, then `false`. The agent's `current_task` is `first`.

**`test_task_cannot_be_assigned_to_two_agents`** (K7, check 4)

- Setup: add the second subordinate, and task `exclusive`, "Exclusive Task",
  Logistics, required 100.
- Steps: assign `agent` to `exclusive`, then `second` to `exclusive`.
- Expect: `true`, then `false`. The `current_task` of `second` is `""`. The task
  does not pay, so it still accepts only one.

**`test_skill_task_uses_agent_domain_roll`** (K2, K8)

- Setup: give the agent an empty Security pool and an empty Intelligence pool,
  so that only the Logistics pool can give progress. Add `skill`, "Skill Task",
  Logistics, required 100. Set seed 1.
- Steps: assign `agent` to `skill`, then tick once.
- Expect: the assignment returns `true`, and progress is 4. The prototype test
  replaces the roll with a fixed 4; here the seed gives the 4.

**`test_missing_agent_pauses_task_without_crashing`** (K8, step 2)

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
`duration_ticks` -1, `payout_type` -1 and `payout_amount` 0. `events_log` is empty.

**T2 (K3). Duration sets the requirement.** Add a task with `required_progress`
99 and `duration_ticks` 5. Expect required 5 and duration 5. Then add another
task: it is last in `tasks`. Then add one with `payout_type` `BIOLOGICS` and
`payout_amount` 7: both fields hold those values.

**T3 (K4, K5). Starting tasks.** Construct a `GameState` and change nothing.
Expect three `tasks` that match both tables in K5 exactly, in that order, each with
progress 0 and nobody assigned:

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
| `second` | `nothing` | check 2, unknown task |
| `second` | `done` | check 2, already completed |
| `second` | `z` | check 2, complete but still in `tasks` |
| `agent` | `b` | check 3 |
| `second` | `a` | check 4, does not pay |

**T6 (K7). Repeating an assignment.** Add `a`, Logistics, required 100, and set
its progress to 7. Assign `agent` to `a` twice. Both return `true`. After the
second, progress is 7, `current_task` is `a`, `assigned_subordinates` is
`["agent"]`, and `events_log` is empty. Repeat with `a` as a paying task (12
Materials): the result is the same, with `agent` in the list once.

**T7 (K7). Ids, not names.** Add `x1` and `x2`, both named "Same Name",
Logistics, required 100. Assign `agent` to `x2`. It returns `true`, `x2` is
assigned and `x1` is not. Assigning `agent` to `Same Name` returns `false`.

**T8 (K8, K9, K10). Overshoot, does not pay.** Add `over`, "Over", Logistics,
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

**T14 (K8, step 2). Paused, then taken over.** Add `p`, "Paused", Logistics,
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

**T16 (K10). A task that does not pay changes no resource.** Make two states with the standard setup,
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
that `GameState` has no function to unassign a subordinate.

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
`true`. Tick four more times:

| After the tick to day | Roll | `quota` progress | Materials |
|---|---|---|---|
| 3 | 2 | 2 | 66 |
| 4 | 4 | 6 | 67 |
| 5 | 4 | 10 | 68 |
| 6 | 6 | 0 | 81 |

The log then holds `Day 6: Task 'Foundry Quota' completed! +12 Materials.` as well as
the line for Day 2. `agent` is free, `completed_tasks` is empty. Tick once more without
assigning anyone: progress stays 0 and no task line is added.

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
Day 3: Third Administrator made 1 progress on Hydroponics Harvest
Day 3: Test Administrator made 6 progress on Hydroponics Harvest
Day 3: Task 'Hydroponics Harvest' completed! +12 Biologics.
```

After the first tick progress is 12 and all three are assigned. After the second it is
0 and all are freed, `second` included, who took no turn that day.

**T30 (K8, step 3). No draw for a worker still to come.** Make two states, each with the
second subordinate and `quota` at progress 11. In the first, assign `agent` then
`second`. In the second, assign only `agent`. Tick both once. In both, the task lines are
the two in T23, Materials are 63 and progress is 0. The generator's `state` is the same
in both. All freed.

**T31 (K8, step 3). The middle worker finishes.** Add the second and third subordinates.
Set `quota` to progress 5 and assign `agent`, `second`, `third`. Tick once. The rolls are
4 and 9. The task lines are the two progress lines and one completed line, with nothing
for Third Administrator. Materials are 64 (50, plus 12 once, plus 2 of income). All freed.

**T32 (K7). The audit takes one, and a busy subordinate is refused.** Add the second
subordinate. In this order:

| Assign | Returns | Why |
|---|---|---|
| `agent` to `audit` | `true` | |
| `second` to `audit` | `false` | check 4 |
| `agent` to `quota` | `false` | check 3 |
| `second` to `quota` | `true` | |
| `second` to `harvest` | `false` | check 3 |

At the end `audit` has `["agent"]`, `quota` has `["second"]` and `harvest` has nobody.
A refusal changes nothing, as in T5.

**T33 (K8, step 2). One of several is missing.** Add the second subordinate and set the
`current_task` of both to `quota`. Set the `assigned_subordinates` of `quota` directly.
Run it three times, with `["agent", "missing", "second"]`,
`["missing", "agent", "second"]` and `["agent", "second"]`. Tick once each time. All three give the same result:
`assigned_subordinates` is `["agent", "second"]`, progress is 13, the task lines are
the rolls 4 and 9 of T28 with no paused line, and the generator's `state` is the same.

**T34 (K8, step 2). All of several are missing.** Set `quota` to progress 7 and its
`assigned_subordinates` to `["missing", "gone"]`. Tick twice. Progress is 7, nobody is
assigned, and there is exactly one task line:
`Day 2: Task 'Foundry Quota' paused because its assigned subordinate is missing.`
Materials after the first tick are 51, so nothing was paid.

**T35 (K8, K10). The audit finishes as before.** Make two states. In the first, assign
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

**T37 (K2, open question 7). A paying duration task.** Use the standard setup with the
second subordinate. Add `d`, "D", Logistics, duration 3, paying 7 Minerals. Assign
`agent`, then `second`. Tick twice. Progress is 2 after the first tick. On the second,
only `agent` takes a turn, and the last task line is
`Day 3: Task 'D' completed! +7 Minerals.` Progress is 0 and all are freed.

**T38 (edge case: 0 required).** Use the standard setup. Add `zp`, "ZP", required 0,
paying 12 Materials. Assigning `agent` returns `false`. Tick once. `tasks` and
`completed_tasks` are empty, there are no task lines, and Materials are 51.

## What these changes touch

**Files in `scripts/`** that use `assigned_subordinate` or a removed task id:

| File | Uses |
|---|---|
| `scripts/sim/sim_task.gd` | declares `assigned_subordinate` |
| `scripts/sim/game_state.gd` | `assigned_subordinate` in assignment and task work; creates `mining`, `patrol` and `nobles` |
| `scripts/ui/tasks_tab.gd` | `assigned_subordinate` in the "Assigned to" line; `main-screen.md` says what it shows now |

`scripts/sim/balance.gd` is new. No scene uses either.

**Existing test methods that break.** "Field" means it uses `assigned_subordinate`.
"List" means it depends on the old starting tasks, their ids or their places in the
list. Methods broken only by the other Stage B specs are not listed here.

| File | Field | List | Both |
|---|---|---|---|
| `tests/test_tasks.gd` | `test_duration_task_completes_on_fifth_tick_and_releases_agent`, `test_missing_agent_pauses_task_without_crashing`, `test_t1_defaults`, `test_t5_refusals`, `test_t6_repeating_an_assignment`, `test_t7_ids_not_names`, `test_t8_overshoot`, `test_t9_exact_hit`, `test_t10_one_short`, `test_t12_list_order_and_removal_after_the_loop`, `test_t14_paused_then_taken_over`, `test_t19_roll_of_zero`, `test_t20_subordinate_who_comes_back`, `test_t21_out_of_step_fields` | | `test_t3_starting_tasks` |
| `tests/test_sim_task.gd` | `test_t1_defaults`, `test_k3_all_arguments_of_a_skill_task` | | |
| `tests/test_daily_tick.gd` | `test_t15_nothing_changes_after_a_miss` | `test_t2_test_state_does_not_leak`, `test_t8_same_seed_same_result`, `test_t11_parity_scenario_a` | `test_t1_new_game`, `test_t17_new_game_after_game_over` |
| `tests/test_tasks_tab.gd` | `test_edge_unknown_subordinate_id` | `test_t17_new_game_list`, `test_t18_progress_and_assignment`, `test_t19_no_description`, `test_t20_choices_and_nothing_chosen`, `test_t21_assign_sends_the_chosen_ids`, `test_t21_task_only`, `test_t22_choices_survive`, `test_t22_choice_follows_its_id`, `test_t29_game_over`, `test_m9_one_signal_per_press_after_refreshes` | `test_m1_the_game_is_only_read` |
| `tests/test_main_screen.gd` | | `test_t24_launch`, `test_t26_new_game`, `test_t26_new_game_keeps_the_choices`, `test_t27_messages`, `test_t28_walkthrough`, `test_t31_alert_once_per_tribute`, `test_t32_game_over`, `test_t33_blocked_controls`, `test_t33_blocked_controls_refresh_nothing`, `test_t34_new_game_after_game_over` | |

**Do not rely on the pass count to find them.** `tests/run_tests.gd` counts a method
that stops on a script error as passed, because a method that returns `String` then
returns `""`. Many of the methods above fail in that way. Search the output for
`SCRIPT ERROR` as well as `FAIL`.

## Open questions

Each has a default, so none of them blocks the builder.

1. **May several subordinates work on one paying task?** `hub/decisions.md` does not
   say, but the roadmap's acceptance policy puts a third subordinate on a task that
   another already holds. Default: yes, any number.
2. **May several work on a task that does not pay?** Default: no, one only, as before.
   This affects only the audit.
3. **Who rolls first, and do the rest still roll after the task is finished?** Default:
   the order they were assigned, and no. A worker still to come loses that day.
4. **Is progress above the requirement lost on a paying task?** Default: yes. It goes
   back to 0.
5. **Should workers stay on a paying task after it pays?** `hub/decisions.md` says the
   subordinate is freed, so the player assigns again after every payout. Default for
   several workers: all of them are freed, including one who took no turn that day.
6. **Should the log say that one of several workers is missing?** The game never removes
   a subordinate, so this cannot happen in play. Default: no line unless nobody is left.
7. **What do several workers add to a paying duration-based task?** There is none in the
   game. Default: 1 each per day.
8. **Are the two new descriptions good?** Default: the wording in K5, with no numbers.
9. **Should the player be able to unassign a subordinate?** Default: no, as before.
10. **Should a refusal say why?** Only one general message is shown. Default: keep that.
11. **What is the percentage of a task that requires 0?** The prototype raises a division
    error. Default: `100.0`, because the task counts as complete.
12. **Should a task that requires 0 be logged and listed as completed?** Default: no, it is
    dropped silently and never pays.
13. **Should the log report the progress actually added?** On an overshoot it reports the
    full roll. Default: keep the full roll.
