# Order 76: Spec: favours and informants (tasks that appear, the informant network, earning and calling in favours)

- Type: spec
- Maker: analyst-1

- Type: spec
- Spec: hub/specs/favours.md (new)

## Goal
`hub/specs/favours.md` states the new Stage D rules, so that builders can write the simulation and its tests from it. The authority is "Stage D" in `hub/decisions.md` and `hub/roadmap.md`.

Five other spec orders run at the same time, on `tasks.md`, `threats.md`, `imperial-tribute.md` (with small updates to three others), `daily-tick.md` and `main-screen.md`. All six rely on the shared block below. Use it exactly.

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
- What the player sees; the new fields and the nine constants with their meanings; arrival; informants; banking and the limit; the rising price of a nobles' favour; and the three ways to call in, each with its conditions, effects, order of changes and exact log lines.
- This spec owns those rules. `tasks.md` owns how the tasks are assigned and worked, `threats.md` the countdown and strike, and `imperial-tribute.md` the payment. Point to them instead of repeating their rules.
- Informants cover the threat step of the day the task is finished and of the 14 days after it. A threat already announced does not get more days.
- Edge cases, including: finishing `Informant Network` again while informants are active; a threat that forms on the first and last covered day and on the day after; a favour earned on the day a tribute is due; a garrison call that falls short, exactly finishes or overshoots; a call during a riot that has broken out; a call with subordinates on the response task; delay and hold on the same tribute; a delay on the last day before the tribute; each call refused for each reason; and calls after each kind of game over.

## Scope
Only `hub/specs/favours.md`. If another spec contradicts it, name the place in the report and leave it alone.

## Done when
- Every rule cites `hub/decisions.md` or the roadmap line it comes from, or is marked as a default.
- The spec has a table that maps each Stage D acceptance line to the rule and test that cover it, or to the spec that owns it.
- There are tests for the nine constants, each arrival (once only), each finished task, both limits, the nobles' price for at least three favours in a row, informants on the first and last covered day and the day after, each call in accepted and refused for each reason, and each edge case above. They name the file `tests/test_favours.gd` and need no scene.
- Tests give setups, seeds, whole logs and end states with exact values, and check that calling in makes no draws.
- Every seeded value was obtained by running throwaway code in Godot 4.8 that is not committed, with these rules in place. The report says how, and names any value that could not be run.
- "Open questions" lists each choice the owner has not made with its default, including: that granting tasks go on during a freeze, the wording of the lines, that there is no line when informants run out, and that favours do not expire.
- Only the file in scope is changed. The checks in the top-level README pass, with their output in the report.
