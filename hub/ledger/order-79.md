# Order 79: Revise the Imperial tribute spec: delaying a tribute and holding the next demand, and check three other specs for lines that now appear

- Type: spec
- Maker: analyst-1

- Type: spec
- Specs: hub/specs/imperial-tribute.md, with small updates to hub/specs/resources.md, hub/specs/random-events.md and hub/specs/subordinates.md

## Goal
`hub/specs/imperial-tribute.md` states how a nobles' favour delays a tribute or holds the next demand, and the whole-day tests in all four specs are right under the Stage D rules. The authority is "Stage D" in `hub/decisions.md` and `hub/roadmap.md`.

Five other spec orders run at the same time, on `favours.md` (new), `tasks.md`, `threats.md`, `daily-tick.md` and `main-screen.md`. All six rely on the shared block below. Use it exactly.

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
- "Class shape": the three fields, and the methods of `ImperialTribute` that delay and hold. They change the tribute only. `GameState` checks the favours, uses one up and writes the log line, as `favours.md` says.
- R4 and R7: a held payment leaves the amount as it is, and growth starts again from that amount with the payment after it. The next countdown is still `TRIBUTE_INTERVAL` from the day of payment, also after a delay.
- R5: a miss changes none of the three fields. A held or delayed tribute can still be missed.
- R9: the counter can now be above 10.
- R10: the alert comes at most once per tribute, as `hub/decisions.md` says. If the countdown had already reached 3 when the delay was called in, the alert has been judged and is not judged again. If not, it is judged when the countdown reaches 3 after the delay.
- Edge cases, including: a delay with 1, 3, 4 and 10 days left; a hold and a delay on the same tribute, in both orders; two held payments in a row, from two favours; and a second delay for the same tribute refused, then accepted for the next.
- In `resources.md`, `random-events.md` and `subordinates.md`, change only what Stage D makes wrong: whole-day logs and task lists that gain a line or a task, and wording about what `Balance` holds. Their rules do not change.

## Scope
Only `hub/specs/imperial-tribute.md`, `hub/specs/resources.md`, `hub/specs/random-events.md` and `hub/specs/subordinates.md`. If another spec contradicts them, name the place in the report and leave it alone.

## Done when
- Every changed rule cites "Stage D" in `hub/decisions.md` or the roadmap, or is marked as a default.
- There are tests with exact values for: a delayed tribute paid on its new day and the date of the one after; a held payment and the amounts of the next two; hold and delay together; each edge case above; the alert once only after a delay at 3 days or fewer, and at its new time after a delay at 4 or more; a delayed tribute missed; and `Court the Noble Houses` arriving after the first payment, with its line straight after the paid line, and not after the second.
- The report lists every whole-day test in the four files and says whether it changed. It confirms or corrects the expectation that no draw, resource value or `Next` value changes.
- Every seeded value was obtained by running throwaway code in Godot 4.8 that is not committed, with these rules in place. The report says how, and names any value that could not be run.
- The specs list, by file and method, the existing tests of these four areas in `tests/` that break.
- "Open questions" lists each choice the owner has not made with its default, including the alert after a delay.
- Only the files in scope are changed. The checks in the top-level README pass, with their output in the report.
