# Tasks

A task is a piece of work in one governance area. The player assigns a
subordinate to it, it advances once per day, and when it is finished the
subordinate is free again.

Source: `reference/grimdark_system_admin.py`. Each rule names the function or
class it was read from.

Related specs:

- `dice-pools.md` and `subordinates.md`: the roll, the need bonus, the
  governance areas and the subordinate's fields.
- `daily-tick.md`: where task work falls within the day.
- `main-screen.md`: screen layout and wording.

## What the player sees

- A new game starts with four active tasks and nobody assigned.
  (`GDSAGui._initialize_game_tasks`)
- Each active task shows its name, area, progress, required progress, percentage
  and description, and who is assigned if anyone is. (`GDSAGui._update_tasks`)
- The player picks a subordinate and a task and presses Assign. A message says
  whether it worked. If it was refused, the message does not say why.
  (`GDSAGui._assign_task`)
- The choices include every subordinate and every active task, even busy
  subordinates and taken tasks. (`GDSAGui._update_comboboxes`)
- Each day the log says how much progress each assigned subordinate made, and
  when a task completes. (`GameState.advance_tick`)
- A completed task leaves the active list. The completed list is not shown
  anywhere; the log is the only record the player sees. (`GDSAGui._update_tasks`)
- The player cannot unassign a subordinate, cancel a task or create a task.

## Rules

### K1. Fields

`SimTask` extends `RefCounted` and lives in `scripts/sim/sim_task.gd`. (`Task`)

| Field | Type in Godot | Default | Meaning |
|---|---|---|---|
| `id` | `String` | set at creation | Internal id. New; see below. |
| `name` | `String` | set at creation | Display name |
| `area` | `Subordinate.GovernanceArea` | set at creation | Which pool is rolled |
| `progress` | `int` | `0` | Progress so far |
| `required_progress` | `int` | `10` | Progress needed |
| `assigned_subordinate` | `String` | `""`, meaning nobody | The subordinate's id |
| `description` | `String` | `""` | Text shown to the player |
| `duration_ticks` | `int` | `-1`, meaning skill-based | Days needed, for a duration-based task |

Differences from the prototype:

- The prototype identifies tasks and subordinates by name. Here `id`,
  `assigned_subordinate` and the subordinate's `current_task` all hold ids.
- The prototype uses `None` for "nobody" and "no duration". A GDScript `String`
  or `int` cannot be null, so `""` and `-1` stand for it.

### K2. Two kinds of task

(`Task`, `GameState.add_task`, `GameState.advance_tick`)

| Kind | `duration_ticks` | Progress per tick | Random draws |
|---|---|---|---|
| Skill-based | `-1` | The assigned subordinate's `roll_for_area` for the task's `area` | Those of the roll |
| Duration-based | 0 or more | Exactly 1 | None |

A duration-based task never calls `roll_for_area`, so dice and the need bonus
have no effect on it.

### K3. Creating a task

`GameState.add_task(id, name, area, required_progress = 10, description = "",
duration_ticks = -1)` creates a task and appends it to the end of `tasks`.
(`GameState.add_task`)

- If a duration is given, `required_progress` is set to the duration, and any
  `required_progress` passed in is ignored.
- The new task has progress 0 and nobody assigned.
- Nothing is logged and no draws are made.
- `id` is the only new parameter. The caller must give each task a different id.

### K4. Lists

`GameState` holds `tasks` (active) and `completed_tasks`. Both start empty in
the prototype, and in Godot `tasks` is then filled by K5.
(`GameState.__init__`)

### K5. The starting tasks

Four tasks, in this order. (`GDSAGui._initialize_game_tasks`)

| `id` | `name` | Area | Kind | Required |
|---|---|---|---|---|
| `mining` | Improve Mining Operations | Logistics | skill | 15 |
| `patrol` | Security Patrol Schedule | Security | skill | 12 |
| `nobles` | Noble Relations | Intelligence | skill | 20 |
| `audit` | Test Action: Administrative Audit | Intelligence | duration | 5 |

| `id` | `description` |
|---|---|
| `mining` | Increase mineral extraction efficiency |
| `patrol` | Organize patrols to maintain order |
| `nobles` | Gather intelligence on local noble houses |
| `audit` | Development test: completes after exactly five simulation ticks. |

Only the last description ends with a full stop.

The prototype's interface adds these tasks straight after it creates a
`GameState`, both at launch and for a new game (`GDSAGui.__init__`,
`GDSAGui._new_game`). In Godot, `GameState` adds them itself, as part of its
construction. This makes no draws.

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
4. The task's `assigned_subordinate` is set, and is a different subordinate.

A refusal returns `false` and changes nothing.

Otherwise the subordinate's `current_task` is set to the task's id, the task's
`assigned_subordinate` is set to the subordinate's id, and it returns `true`.

- Repeating an existing assignment passes every check, returns `true` and
  changes nothing.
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
2. Look for the assigned subordinate in `subordinates`. If they are not there,
   clear the task's `assigned_subordinate`, log the paused line (K9), and go on
   to the next task. Progress is kept and no draws are made, for either kind of
   task.
3. Get the amount: 1 for a duration-based task, otherwise the roll (K2).
4. Set `progress` to `progress + amount`, but no higher than
   `required_progress`. Anything above is lost.
5. Log the progress line (K9), with the amount from step 3 before the cap.
6. If the task is now complete:
   1. Append it to `completed_tasks`.
   2. Set the subordinate's `current_task` to `""`.
   3. Set the task's `assigned_subordinate` to `""`.
   4. Log the completed line (K9).

After every task has been processed, remove all complete tasks from `tasks`. The
others keep their order. Do not remove tasks during the loop, as that would skip
the task after the removed one.

### K9. Log lines

Each is appended to `events_log`. `<day>` is the new day number. Names are
display names, never ids. (`GameState.advance_tick`)

| Line | Exact text |
|---|---|
| Progress | `Day <day>: <subordinate name> made <amount> progress on <task name>` |
| Completed | `Day <day>: Task '<task name>' completed!` |
| Paused | `Day <day>: Task '<task name>' paused because its assigned subordinate is missing.` |

- The progress line has no quotes round the task name and no full stop. The
  other two have single quotes round it.
- A task's lines stay together: progress, then completed. Both come before any
  line from the next task in the list.
- The progress line gives the amount before the cap. A task at 8/10 that gets a
  4 logs `made 4 progress`, although progress rose by only 2.

### K10. After completion

(`GameState.advance_tick`)

- The task stays in `completed_tasks`, in order of completion, with `progress`
  equal to `required_progress` and nobody assigned. It is never changed again.
- The subordinate can be given a new task before the next tick.
- Completing a task has no other effect. In particular it does not change any
  resource, whatever its description says.

## Edge cases

- **No unassigning.** The prototype has no function for it. A subordinate leaves
  a task only when it completes. (`GameState`, `GDSAGui`)
- **Task that requires 0 progress**, or has a duration of 0:
  - It is complete as soon as it is created. (`Task.is_complete`)
  - It cannot be assigned. (`GameState.assign_subordinate_to_task`)
  - The next tick removes it from `tasks`. There is no log line, and it is not
    added to `completed_tasks`. (`GameState.advance_tick`)
  - Its percentage divides by zero, which is an error in the prototype.
    (`Task.completion_percentage`) See open question 1 for Godot.
  - None of the starting tasks is like this.
- **Roll of 0.** An empty pool without the need bonus rolls 0. The line
  `made 0 progress` is still logged and the task stays assigned.
  (`GameState.advance_tick`)
- **Paused task.** It stays in `tasks` with its progress, and any free
  subordinate can take it. On later ticks it is skipped as unassigned, so the
  paused line appears once. (`GameState.advance_tick`)
- **Missing subordinate who comes back.** Pausing a task does not touch the
  missing subordinate's `current_task`. If they were put back in `subordinates`,
  they could be assigned only to that same task. The prototype never removes
  subordinates, so this does not happen in play. (`GameState.advance_tick`,
  `GameState.assign_subordinate_to_task`)
- **Out-of-step fields.** The tick reads only the task's
  `assigned_subordinate`. It does not check that the subordinate's
  `current_task` agrees. (`GameState.advance_tick`)
- **Finished task still selected.** The task choice on screen can still hold a
  task that has since completed. Assigning to it is refused by K7, check 2.
  (`GDSAGui._assign_task`)
- **Several completions in one tick.** Each is handled in list order, and all
  are removed together at the end. (`GameState.advance_tick`)

## How to test

Tests go in `tests/test_tasks.gd`. They need no scene.

**Standard setup.** Construct a `GameState`. Replace `subordinates` with one
subordinate: id `agent`, name "Test Administrator", each pool one D6, no need.
Empty `tasks`, `completed_tasks` and `events_log`. In tests that roll, set the
state's generator to `seed = 1` after this setup, because construction makes
draws.

**Second subordinate**, where a test asks for one: id `second`, name
"Second Administrator", each pool one D10.

**Other systems.** A tick also draws for resources and may log tribute or an
event (`daily-tick.md`). These come after task work, so the first lines a tick
adds are the task lines. "Task lines" below means lines containing
`progress on`, `completed!` or `paused because`. Tests need not turn the other
systems off.

**Seed 1 in Godot 4.8 stable** gives 4 for a first `randi_range(1, 6)`, and
8 then 1 for `randi_range(1, 10)` followed by `randi_range(1, 6)`.

### The five prototype tests

Each keeps its name from `reference/test_game_state.py`. All use the standard
setup.

**`test_duration_task_completes_on_fifth_tick_and_releases_agent`** (K2, K7, K8, K10)

- Setup: add task `five`, "Five Tick Test", Intelligence, `duration_ticks` 5.
- Steps: assign `agent` to `five`, then tick five times.
- Expect: the assignment returns `true`. After each of ticks 1 to 4,
  `completed_tasks` is empty, `tasks` has one task, its progress is 1, 2, 3, 4
  in turn, and the agent's `current_task` is `five`. After tick 5,
  `completed_tasks` holds only "Five Tick Test", `tasks` is empty, the agent's
  `current_task` is `""`, the task's `assigned_subordinate` is `""`, and a log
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
- Expect: `true`, then `false`. The `current_task` of `second` is `""`.

**`test_skill_task_uses_agent_domain_roll`** (K2, K8)

- Setup: give the agent an empty Security pool and an empty Intelligence pool,
  so that only the Logistics pool can give progress. Add `skill`, "Skill Task",
  Logistics, required 100. Set seed 1.
- Steps: assign `agent` to `skill`, then tick once.
- Expect: the assignment returns `true`, and progress is 4. The prototype test
  replaces the roll with a fixed 4; here the seed gives the 4.

**`test_missing_agent_pauses_task_without_crashing`** (K8, step 2)

- Setup: add `orphan`, "Orphaned Task", Logistics, required 100. Set its
  `assigned_subordinate` directly to `missing`, an id nobody has.
- Steps: tick once.
- Expect: no error, `assigned_subordinate` is `""`, and a log line contains
  `paused because its assigned subordinate is missing`.

### Other tests

All use the standard setup unless they say otherwise.

**T1 (K1, K3). Defaults.** Add a task with only id `t`, name "T" and area
Security. Expect `tasks` to hold one task with that id, name and area, progress
0, required 10, `assigned_subordinate` `""`, `description` `""` and
`duration_ticks` -1. `events_log` is empty.

**T2 (K3). Duration sets the requirement.** Add a task with `required_progress`
99 and `duration_ticks` 5. Expect required 5 and duration 5. Then add another
task: it is last in `tasks`.

**T3 (K4, K5). Starting tasks.** Construct a `GameState` and change nothing.
Expect `tasks` to match both tables in K5 exactly, in that order, each with
progress 0 and nobody assigned. `duration_ticks` is -1 for the first three and 5
for `audit`. `completed_tasks` and `events_log` are empty. T5 in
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
afterwards every `current_task`, `assigned_subordinate`, progress value,
`events_log` and the generator's `state` are the same as before.

| Subordinate | Task | Refused by |
|---|---|---|
| `nobody` | `b` | check 1 |
| `""` | `b` | check 1 |
| `second` | `nothing` | check 2, unknown task |
| `second` | `done` | check 2, already completed |
| `second` | `z` | check 2, complete but still in `tasks` |
| `agent` | `b` | check 3 |
| `second` | `a` | check 4 |

**T6 (K7). Repeating an assignment.** Add `a`, Logistics, required 100, and set
its progress to 7. Assign `agent` to `a` twice. Both return `true`. After the
second, progress is 7, `current_task` is `a`, `assigned_subordinate` is `agent`,
and `events_log` is empty.

**T7 (K7). Ids, not names.** Add `x1` and `x2`, both named "Same Name",
Logistics, required 100. Assign `agent` to `x2`. It returns `true`, `x2` is
assigned and `x1` is not. Assigning `agent` to `Same Name` returns `false`.

**T8 (K8, K9, K10). Overshoot.** Add `over`, "Over", Logistics, required 10, and
set its progress to 8. Set seed 1, assign `agent`, tick once. The roll is 4.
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
| `delta` | Delta | Intelligence | duration 3 | `missing`, set directly |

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
required 100, set its progress to 7 and its `assigned_subordinate` to `missing`.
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

**T16 (K10). No effect on resources.** Make two states with the standard setup,
both set to seed 1. In the first, add a duration task with duration 1 and assign
`agent`. The second has no tasks. Tick both once. The task completes in the
first, and all three resource amounts are the same in both.

**T17 (edge case: 0 required).** Add `z`, "Z", required 0, and `zd`, "ZD",
duration 0. Both report `is_complete` `true`, and assigning `agent` to either
returns `false`. Tick once. `tasks` and `completed_tasks` are both empty and
there are no task lines.

**T18 (edge case: percentage at 0 required).** For `z` in T17,
`completion_percentage` is 100.0. This tests the default in open question 1, not
the prototype.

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
`assigned_subordinate` directly to `agent`, leaving the agent's `current_task`
as `""`. Tick once. Progress is 1.

**T22 (edge case: no unassigning).** The verifier checks by reading the code
that `GameState` has no function to unassign a subordinate.

## Open questions

Each has a default, so none of them blocks the builder.

1. **What is the percentage of a task that requires 0?** The prototype raises a
   division error, which would stop its screen from updating. Default: return
   `100.0`, because the task counts as complete. This is the one place where
   this spec departs from the prototype's behaviour.
2. **Should a task that requires 0 be logged and listed as completed?** The
   prototype silently drops it. Default: keep that.
3. **Are the internal ids acceptable?** The prototype has none. Default:
   `mining`, `patrol`, `nobles` and `audit`. The player never sees them.
4. **Should `GameState` add the starting tasks when it is constructed?** In the
   prototype a new `GameState` has no tasks until the interface adds them.
   Default: yes, so that no interface code is needed to start a game. Tests that
   want an empty list clear it.
5. **Should the player be able to unassign a subordinate?** Default: no, as in
   the prototype.
6. **Should a refusal say why?** The prototype returns only `false` and shows one
   general message. Default: keep that.
7. **Should the log report the progress actually added?** On an overshoot it
   reports the full roll. Default: keep the full roll.
8. **Should completing a task do something?** "Improve Mining Operations", for
   example, does not affect minerals. Default: no effect. Stage B in
   `hub/roadmap.md` is where the first effect is planned.
9. **Should the test action stay in the game?** "Test Action: Administrative
   Audit" describes itself as a development test, but the player sees it.
   Default: keep it.
