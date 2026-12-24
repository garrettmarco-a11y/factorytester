# Order 80: Revise the daily tick spec: informants, arrivals and favours in the day, new recordings and the Stage D balance check

- Type: spec
- Maker: analyst-1

- Type: spec
- Spec: hub/specs/daily-tick.md

## Goal
`hub/specs/daily-tick.md` states the Stage D day, holds recorded scenarios that are right under it, and defines the Stage D balance check over 200 games. The authority is "Stage D" in `hub/decisions.md` and `hub/roadmap.md`.

Five other spec orders run at the same time, on `favours.md` (new), `tasks.md`, `threats.md`, `imperial-tribute.md` (with small updates to three others) and `main-screen.md`. All six rely on the shared block below. Use it exactly.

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
- The field, step and draw tables, G4 to G6, G8 and the edge cases for the Stage D day, and what follows from the order: informants finished today already warn of a threat that forms today; a favour earned today cannot be used before today's strike or tribute; and calls in between ticks belong to the day shown.
- **Scenarios.** Correct scenarios A to D for the lines and tasks that now arrive. Add one new scenario, a full new game that covers: all three arrivals, informants finished and a threat announced with the longer warning, a favour of each faction earned, and all three ways of calling one in. Its calls in are listed with the tick they come before. If one game cannot hold all this in 40 ticks or fewer, use two scenarios with a state of their own.
- **The Stage D balance check.** Runs of 200 games, one seed per game:
  - The three Stage C runs stay, with their limits. The new tasks have no workers in them and so make no draws, so their results are expected to stay exactly the same. Confirm it.
  - Informants: the "threats answered" policy, except that when the subordinate ranked third for Logistics is free and uninjured, `Informant Network` has arrived, `informant_days` is below 3 and Biologics are at least 6 days of food, they are assigned to `informants` instead of their usual task. At least 85% of threats are averted, counted as in Stage C.
  - Nobles: the "threats answered" policy, except that under the same conditions, with `nobles_favours` below 2 in place of the one on `informant_days` and with `Court the Noble Houses` arrived, they are assigned to `nobles`. Before each tick, if a hold can be called in, it is. This run does not work `Informant Network`. The median last day is at least 30 days later than in the "threats answered" run on the same seeds.
  - Answering a threat always comes first, as in Stage C. A game that reaches Day 1000 fails the test.
- **Seeds.** Measure seeds 1 to 2000 in Godot in blocks of 200 for all five runs, and show the table for all ten. Use the first block that meets every line for all runs. If no block passes, say so clearly in the spec and at the top of the report, with the measured values. Do not change a balance number, a policy or a limit, or pick single seeds, to make it pass. The owner's figures in `hub/decisions.md`, Stage D, came from a different model; explain any large difference.

## Scope
Only `hub/specs/daily-tick.md`. If another spec contradicts it, name the place in the report and leave it alone.

## Done when
- Each changed rule cites `hub/decisions.md` or the roadmap, or is marked as a default.
- Tests with exact values cover the step order, including: informants finished on the day a threat forms; a nobles' favour earned on the day a tribute is due; a threat averted in task work and a tribute paid on the same day, with both arrivals in order; a famine on a day a threat was averted; ten more ticks and one of each call in after a game over that change nothing, `rng.state` included; and a new game after that, with no favours, no informants and only the three starting tasks.
- Every other multi-tick test has been checked for a line or task that now arrives, and corrected in full where needed.
- Each scenario has its setup, draws, calls in, state after each tick (informant days, both favours, amount due, held and delayed included) and full log.
- The balance check gives each policy step by step, the seed block, the measured lowest, median and highest last day, how the games ended, the share averted, exact last days for ten seeds in each run, and the time it takes.
- Every number was obtained by running throwaway code in Godot 4.8 that is not committed. The report says how, and names any that could not be run.
- The spec lists the methods in `tests/test_daily_tick.gd` and `tests/test_balance.gd` that must change, and any other test that runs whole ticks and breaks.
- "Open questions" lists the choices the owner has not made, each with its default.
- Only the file in scope is changed. The checks in the top-level README pass, with their output in the report.
