# Order 77: Revise the tasks spec: tasks that grant informants or favours, arrive later, and refuse work while a bank is full

- Type: spec
- Maker: analyst-1

- Type: spec
- Spec: hub/specs/tasks.md

## Goal
`hub/specs/tasks.md` covers the three Stage D tasks: how they are created, arrive, are assigned, worked and finished. The authority is "Stage D" in `hub/decisions.md` and `hub/roadmap.md`.

Five other spec orders run at the same time, on `favours.md` (new), `threats.md`, `imperial-tribute.md` (with small updates to three others), `daily-tick.md` and `main-screen.md`. All six rely on the shared block below. Use it exactly.

**Shared by all six orders**
- New `Balance` constants, nine: `INFORMANT_PROGRESS` 10, `INFORMANT_DAYS` 15, `INFORMANT_WARNING_DAYS` 3, `GARRISON_PROGRESS` 15, `GARRISON_RESPONSE` 12, `NOBLES_PROGRESS` 20, `NOBLES_PROGRESS_GROWTH` 10, `FAVOUR_LIMIT` 2, `TRIBUTE_DELAY_DAYS` 5.
- New `GameState` fields, all 0 in a new game: `informant_days`, `soldiers_favours`, `nobles_favours`. Informants are active while `informant_days` is above 0.
- New `ImperialTribute` fields, all `false` in a new game: `is_delayed`, `is_held`, `alert_passed`.
- `SimTask` gains `enum Grant { NONE, INFORMANTS, SOLDIERS_FAVOUR, NOBLES_FAVOUR }` and `grant`, default `NONE`. It is a new last parameter of the constructor and of `GameState.add_task`. A task whose grant is not `NONE` is a granting task: it repeats and is shared like a paying task, but has no payout and is not paying.
- The three granting tasks, all Intelligence. `informants`, `Informant Network`, `INFORMANT_PROGRESS`, "Build a web of informants who warn of threats sooner". `garrison`, `Court the Garrison`, `GARRISON_PROGRESS`, "Win a favour from the soldiers of the garrison". `nobles`, `Court the Noble Houses`, `NOBLES_PROGRESS`, "Win a favour from the noble houses".
- Arrival: the task is added at the end of `tasks`, with the line `Day <day>: NEW TASK: <task name> is now available.`, unless `tasks` already holds that id. No other flag is stored. `informants` arrives when a threat forms, after the forming line and after the response task is added. `garrison` arrives when a threat is over (averted, put down, or a raid that struck): after a strike line at once; after an end during task work, once all work is done and finished tasks are removed. `nobles` arrives when a tribute is paid, straight after the paid line. `GameState.has_task(id) -> bool` tells whether a task is in `tasks`.
- Finishing one during task work frees all its workers, sets progress to 0 and logs one line: `Day <day>: Task 'Informant Network' completed! Informants are active for 15 days.`, `Day <day>: Task 'Court the Garrison' completed! +1 soldiers' favour.` or `Day <day>: Task 'Court the Noble Houses' completed! +1 nobles' favour.` Informants: `informant_days` is set, not added to. Nobles: the task's `required_progress` also goes up by `NOBLES_PROGRESS_GROWTH`.
- `garrison` and `nobles` refuse every assignment while that faction's favours are at `FAVOUR_LIMIT`. A work freeze does not stop granting tasks.
- `Threat.form(rng, hungry, informants_active := false)`: when `true`, `days_left` is `INFORMANT_WARNING_DAYS` higher. The draws do not change.
- Order of a day: (1) day goes up; tribute countdown, every `injured_days` above 0 and `informant_days` above 0 go down by 1; (2) task work, finished tasks removed, `garrison` arrives if a threat ended, `frozen_days` above 0 goes down by 1; (3) income; (4) meal; (5) threat step; (6) tribute; (7) random event.
- Calling in happens between ticks, uses one favour and makes no draws. Each call returns `false` and changes nothing unless its `can_` method is `true`. All three need a banked favour of the right faction and a game that is not over.
  - `call_in_garrison()` / `can_call_in_garrison()`: also needs a threat. Logs `Day <day>: A soldiers' favour was called in. The garrison made 12 progress on <task name>.` and adds `GARRISON_RESPONSE` to the response task, capped at what it needs. If that finishes it, the ordinary completed line and the averted or put-down line follow, its workers are freed, `threat` becomes `null` and the task leaves `tasks`, all at once.
  - `call_in_tribute_delay()` / `can_call_in_tribute_delay()`: also needs `is_delayed` `false`. Sets `alert_passed` if `days_until_due` is 3 or less, then adds `TRIBUTE_DELAY_DAYS` to `days_until_due` and sets `is_delayed`. Logs `Day <day>: A nobles' favour was called in. The tribute is due 5 days later.`
  - `call_in_tribute_hold()` / `can_call_in_tribute_hold()`: also needs `is_held` `false`. Sets `is_held`. Logs `Day <day>: A nobles' favour was called in. The next tribute paid will not make the amount grow.`
- Paying a tribute: the amount grows unless `is_held`; then `is_delayed`, `is_held` and `alert_passed` become `false`. The low Materials alert is never given while `alert_passed` is `true`.
- The numbers in these lines come from `Balance`, not from literals.

**Behaviour to specify**
- K1 to K3: the new field, the new kind of task beside paying, response and plain, and the new parameter. A task has at most one of a payout, `is_response` and a grant.
- K4 and K5: the starting list is unchanged. The new tasks are added later, never leave `tasks` and never enter `completed_tasks`.
- K7: any number of subordinates may share a granting task. The refusal while the bank is full has its place among the checks. A busy subordinate is still refused, and an injured one is always refused. Say why nobody can be on a faction's task while its bank is full.
- K8 to K10: working a granting task, the finishing roll, what the workers after it do, the reset to 0, the finished lines, the nobles' rising price, and frozen days.
- K11: a garrison call that finishes the response task frees its workers between ticks. `favours.md` owns calling in; this spec only says what it means for tasks.
- Edge cases, including: progress lost above the requirement; an injury to a worker on a granting task; moving a worker from a granting task to the response task, with progress kept; two granting tasks finished on the same day; and a task that arrives being worked no earlier than the next tick.

## Scope
Only `hub/specs/tasks.md`. If another spec contradicts it, name the place in the report and leave it alone.

## Done when
- Every changed rule cites "Stage D" in `hub/decisions.md` or the roadmap, or is marked as a default.
- There are tests with exact values for: the fields of each granting task; one and several workers on each; the finishing roll with a worker still to come; each finished line; the nobles' task at 20, 30 and 40; each faction's refusal at 2 favours and acceptance at 1; `Informant Network` accepted while informants are active; a frozen day on which a granting task advances and a paying task does not; and each edge case above.
- Every existing test in the spec that runs whole ticks has been checked for a line or a task that now arrives. Changed logs and lists are given in full. The report says which tests changed, and confirms or corrects the expectation that no draw, resource value or `Next` value changes.
- Every seeded value was obtained by running throwaway code in Godot 4.8 that is not committed, with these rules in place. The report says how, and names any value that could not be run.
- The spec lists, by file and method, the existing tests in `tests/test_tasks.gd` and `tests/test_sim_task.gd` that break.
- "Open questions" lists each choice the owner has not made with its default, including that a freeze does not stop granting tasks.
- Only the file in scope is changed. The checks in the top-level README pass, with their output in the report.
