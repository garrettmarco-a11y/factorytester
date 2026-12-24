# Order 78: Revise the threats spec: earlier warning from informants, a garrison called in, and the tasks a threat brings

- Type: spec
- Maker: analyst-1

- Type: spec
- Spec: hub/specs/threats.md

## Goal
`hub/specs/threats.md` covers what Stage D changes about threats: 3 more days of warning while informants are active, a threat ended between ticks by the garrison, and the two tasks that arrive because of a threat. The authority is "Stage D" in `hub/decisions.md` and `hub/roadmap.md`.

Five other spec orders run at the same time, on `favours.md` (new), `tasks.md`, `imperial-tribute.md` (with small updates to three others), `daily-tick.md` and `main-screen.md`. All six rely on the shared block below. Use it exactly.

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
- "Class shape" and H2: the third parameter of `form`, and `days_left` of 6 or 7 with informants. `GameState` passes whether `informant_days` is above 0 at that moment. Whether informants run out later does not change a threat already announced.
- H2 and H9: the forming line shows the longer time, followed by the arrival of `Informant Network` when it is not there yet.
- H3: the countdown table with informants.
- H4 and H6: a threat can also end between ticks, by a garrison call. Before the strike it counts as averted, after a riot has broken out as put down, with the same lines as an end during task work. The next forming check is the next day's.
- H4 to H6: when `Court the Garrison` arrives after each way a threat can end, and where its line falls. A riot that breaks out is not over.
- H8 and the statement that a response task exists exactly when `threat` is set stay true, including straight after a call in.
- The twenty Stage C constants stay in this spec. `favours.md` owns the nine new ones. Correct any wording that says `Balance` holds only the twenty and the Stage B ones.

## Scope
Only `hub/specs/threats.md`. If another spec contradicts it, name the place in the report and leave it alone.

## Done when
- Every changed rule cites "Stage D" in `hub/decisions.md` or the roadmap, or is marked as a default.
- There are tests with exact values for: `form` with informants for a small and a large threat of every kind, with the same draws and `Next` as without; a whole countdown of 6 and of 7 days to the strike; informants with 1 day left before the tick, so that they have run out when the forming check is made, and with 2; `Informant Network` arriving with the first threat and not with the second; `Court the Garrison` arriving after an averted threat, a raid that struck and a riot put down, and not at an outbreak; a threat averted and a new one formed on the same day, with the whole order of lines; and a garrison call that averts a raid, one that puts down a riot, and one that falls short, each followed by one more tick.
- Every existing test in the spec has been checked for a line or a task that now arrives. Changed logs and lists are given in full, and tests that said `tasks` is empty are corrected. The report says which tests changed, and confirms or corrects the expectation that no draw, resource value or `Next` value changes.
- Every seeded value was obtained by running throwaway code in Godot 4.8 that is not committed, with these rules in place. The report says how, and names any value that could not be run.
- The spec lists, by method, the existing tests in `tests/test_threats.gd` that break.
- "Open questions" lists each choice the owner has not made with its default.
- Only the file in scope is changed. The checks in the top-level README pass, with their output in the report.
