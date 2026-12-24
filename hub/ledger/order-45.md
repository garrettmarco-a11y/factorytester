# Order 45: Revise the tasks spec: paying tasks that repeat, and several workers on one task

- Type: spec
- Maker: analyst-1

- Type: spec
- Spec: hub/specs/tasks.md

## Goal
`hub/specs/tasks.md` states the Stage B rules for tasks, so that a builder can change `scripts/sim/` and its tests from it. The authority is "Stage B" in `hub/decisions.md` and `hub/roadmap.md`. The Godot game is now the authority on its own behaviour; `reference/` is only a record.

Four other spec orders run at the same time, on `resources.md`, `imperial-tribute.md`, `daily-tick.md` and `main-screen.md`. All five rely on the fixed names below. Use them exactly.

**Fixed names, shared by all five orders**
- `Balance` (`scripts/sim/balance.gd`) holds only constants: `QUOTA_PROGRESS` 15, `QUOTA_PAYOUT` 12, `HARVEST_PROGRESS` 15, `HARVEST_PAYOUT` 12, `POPULATION` 4000, `BIOLOGICS_PER_THOUSAND` 1, `HUNGRY_DAYS_LIMIT` 3, `FIRST_TRIBUTE_DAYS` 7, `FIRST_TRIBUTE_AMOUNT` 30, `TRIBUTE_INTERVAL` 10, `TRIBUTE_GROWTH` 10.
- `SimTask.payout_type: int` (a `ResourceStockpile.ResourceType`, default -1) and `SimTask.payout_amount: int` (default 0). A paying task is one with `payout_amount` above 0. `GameState.add_task` takes both as new last arguments with those defaults.
- `SimTask.assigned_subordinates: Array[String]` replaces `assigned_subordinate`. It holds ids in the order they were assigned.
- `Population` (`scripts/sim/population.gd`): `size`, `hungry_days`, `starved: bool`, `food_needed() -> int`, `eat(stockpile: ResourceStockpile, day: int) -> Array[String]`. `GameState.population` holds it.
- `ResourceStockpile.take_up_to(type: int, amount: int) -> int` takes what there is, up to `amount`, and returns how much it took.
- `GameState.GameOverCause { NONE, TRIBUTE, FAMINE }` and `GameState.game_over_cause()`. `is_game_over()` is `true` when the cause is not `NONE`.
- Order of a day: day and countdown, task work, income, the meal, tribute, random event. A famine or a failed tribute ends the day at once.

**Behaviour to specify**
- Starting tasks, in this order: `quota`, `Foundry Quota`, Logistics, pays Materials; `harvest`, `Hydroponics Harvest`, Logistics, pays Biologics; `audit`, unchanged. Progress and payouts come from `Balance`. Write a short description for the two new tasks. `mining`, `patrol` and `nobles` are gone.
- A paying task accepts any number of subordinates. A subordinate still has one task at a time. A task that does not pay still accepts only one, so the prototype test `test_task_cannot_be_assigned_to_two_agents` still holds. Reason: the acceptance policy in the roadmap puts a third subordinate on a task that another already holds. List this as an open question with this default.
- Workers on one task share its progress. Each day they roll in the order of `assigned_subordinates`, with one progress line each. When a roll finishes the task, the workers after it do not roll that day.
- Finishing a paying task adds the payout to the stockpile at once, frees everyone on it, and sets progress to 0. The task keeps its place in `tasks` and is not added to `completed_tasks`. Progress above the requirement is lost.
- Its log line is `Day <day>: Task '<task name>' completed! +<amount> <resource name>.` Example: `Day 4: Task 'Foundry Quota' completed! +12 Materials.`
- A task that does not pay finishes as it does now, with the same log line.
- Say what happens when one of several workers is missing from `subordinates`, and when the last one is.

## Scope
Only `hub/specs/tasks.md`. If another spec contradicts it, name the place in the report and leave it alone.

## Done when
- The spec uses the fixed names with the meanings above, and no rule or test still says that there are four starting tasks, that finishing a task never changes a resource, or that every task has at most one worker, except where old behaviour is described as replaced.
- Each changed rule cites `hub/decisions.md` or, for several workers, the roadmap's acceptance policy.
- There are tests with exact steps and expected values for: the starting list; each payout, with its log line, stockpile, progress and freed worker; assigning the same task again after it pays; two and three workers on one task; a finishing roll with a worker still to come, showing that no draw is made for that worker; progress above the requirement; a second worker refused on the audit; a busy subordinate refused; a missing worker among several; and the audit finishing as before.
- Four of the five prototype tests keep their meaning with at most the field name changed, and the spec says how `test_missing_agent_pauses_task_without_crashing` reads with the new field.
- Every seeded value was obtained by running throwaway code in Godot 4.8 that is not committed. The report says how, and names any value that could not be run.
- The spec lists every existing test method that its changes break, by file, and every file in `scripts/` that uses `assigned_subordinate` or a removed task id.
- "Open questions" no longer holds answered questions, and lists the choices above that the owner has not made, each with its default.
- Only the file in scope is changed. The checks in the top-level README pass, with their output in the report.
