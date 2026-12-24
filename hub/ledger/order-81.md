# Order 81: Revise the main screen spec: tasks that appear, informants and banked favours, and buttons to call favours in

- Type: spec
- Maker: analyst-1

- Type: spec
- Spec: hub/specs/main-screen.md

## Goal
`hub/specs/main-screen.md` states what the player sees and does in Stage D, so that builders can change the screen and its tests from it. The authority is "Stage D" in `hub/decisions.md` and `hub/roadmap.md`.

Five other spec orders run at the same time, on `favours.md` (new), `tasks.md`, `threats.md`, `imperial-tribute.md` (with small updates to three others) and `daily-tick.md`. All six rely on the shared block below. Use it exactly.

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
1. **Informants** in the status panel: whether they are active and for how many days, with `1 day` for one. Nothing is shown before `Informant Network` has arrived.
2. **Favours** in the status panel: the number banked for each faction and the most that can be banked, from the moment that faction's task has arrived. Before that, neither the line nor its buttons are visible. The screen also shows when a hold is waiting.
3. **Three buttons**, one for each way of calling a favour in. Each is shown with its faction's line and enabled exactly when its `can_` method is `true`; the screen does not work the condition out itself. The panel emits a signal and `scripts/main.gd` makes the call, then everything refreshes. One press uses one favour, with no question first and no message after: the log and the panel show the result. Pressing one does not touch the clock.
4. **M1**: the screen now changes the game through six calls, the present three and the three `call_in_` methods.
5. **Tasks tab.** How the new tasks appear in the list and the task box, what their entries show, the nobles' rising requirement, and that the player's chosen task stays chosen when a task arrives. After a garrison call that ends the threat, the response task is gone at once from the list and the box.
6. **Assigning.** When a faction's task is refused because its bank is full, the message says so. An injured subordinate's message comes first. Every other refusal keeps the present text. The screen reads the state for the wording only, after the simulation has refused.
7. **Log.** Arrival and call-in lines are shown as they are. An arrival opens no window and does not stop the clock.
8. **Alert.** After a delay the low Materials alert follows `is_low_materials_alert` as before, which gives it at most once per tribute.
9. **Game over and New Game.** The three buttons are disabled after game over. A new game shows no informants line, no favours and no buttons.

Give exact texts and node names for every new line and button. The panel must not cover the tabs or push them off the window at its default size when every line and button is showing.

## Scope
Only `hub/specs/main-screen.md`. If another spec contradicts it, name the place in the report and leave it alone.

## Done when
- Each new or changed rule cites `hub/decisions.md` or the roadmap, or is marked as a default.
- Headless tests with exact texts cover: the status panel for each new line before arrival, at 0, at 1 and at the most; each button hidden, disabled and enabled, for each reason; each button pressed, with the state, the whole log and the refreshed display after it; a garrison call that ends a threat while its task is chosen in the box; a full bank refused; the alert after a delay at 3 days or fewer and at 4 or more; and all of it after game over and after New Game.
- Every existing test in the spec that runs whole ticks has been checked for a line or task that now arrives, and corrected in full where needed.
- "Parts that can be built separately" has a Stage D section that splits the work into parts, names the files each part changes, and says which parts need the simulation to be merged first.
- The checks that need a running scene tree, what a person must look at, and the walkthrough cover the new lines and buttons.
- Every seeded value was obtained by running throwaway code in Godot 4.8 that is not committed, with these rules in place. The report says how, and names any value that could not be run.
- The spec lists, by file and method, the existing tests in `tests/test_main_screen.gd`, `tests/test_status_panel.gd` and `tests/test_tasks_tab.gd` that break.
- "Open questions" lists each choice the owner has not made with its default, including: no question before a favour is used, no pause when a task arrives, and the wording.
- Only the file in scope is changed. The checks in the top-level README pass, with their output in the report.
