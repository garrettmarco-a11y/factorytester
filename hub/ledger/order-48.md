# Order 48: Revise the daily tick spec: the meal, famine, new recordings and the 200-game check

- Type: spec
- Maker: analyst-1

- Type: spec
- Spec: hub/specs/daily-tick.md

## Goal
`hub/specs/daily-tick.md` states the Stage B day, both ways a game can end, what replaces the parity scenarios, and the balance check over 200 games. The authority is "Stage B" in `hub/decisions.md` and `hub/roadmap.md`. The Godot game is now the authority on its own behaviour; `reference/` is only a record.

Four other spec orders run at the same time, on `tasks.md`, `resources.md`, `imperial-tribute.md` and `main-screen.md`. All five rely on the fixed names and rules below. Use them exactly.

**Fixed names, shared by all five orders**
- `Balance` (`scripts/sim/balance.gd`) holds only constants: `QUOTA_PROGRESS` 15, `QUOTA_PAYOUT` 12, `HARVEST_PROGRESS` 15, `HARVEST_PAYOUT` 12, `POPULATION` 4000, `BIOLOGICS_PER_THOUSAND` 1, `HUNGRY_DAYS_LIMIT` 3, `FIRST_TRIBUTE_DAYS` 7, `FIRST_TRIBUTE_AMOUNT` 30, `TRIBUTE_INTERVAL` 10, `TRIBUTE_GROWTH` 10. The table of them is in `resources.md`.
- `SimTask.payout_type: int` (a `ResourceStockpile.ResourceType`, default -1) and `SimTask.payout_amount: int` (default 0). A paying task is one with `payout_amount` above 0. `GameState.add_task` takes both as new last arguments with those defaults.
- `SimTask.assigned_subordinates: Array[String]` replaces `assigned_subordinate`. It holds ids in the order they were assigned.
- `Population` (`scripts/sim/population.gd`): `size`, `hungry_days`, `starved: bool`, `food_needed() -> int`, `eat(stockpile: ResourceStockpile, day: int) -> Array[String]`. `GameState.population` holds it.
- `ResourceStockpile.take_up_to(type: int, amount: int) -> int` takes what there is, up to `amount`, and returns how much it took.
- `GameState.GameOverCause { NONE, TRIBUTE, FAMINE }` and `GameState.game_over_cause()`. `is_game_over()` is `true` when the cause is not `NONE`.

**Rules owned by the other specs, needed here for the recordings**
- Starting tasks: `quota` (`Foundry Quota`, Logistics, 15 progress, pays 12 Materials), `harvest` (`Hydroponics Harvest`, Logistics, 15 progress, pays 12 Biologics), `audit` (unchanged).
- A paying task accepts several subordinates, who share its progress and roll in the order they were assigned, with one progress line each. When a roll finishes it, later workers do not roll that day, the payout is added at once, everyone on it is freed, and progress goes back to 0. It stays in `tasks` and is not added to `completed_tasks`. Its line is `Day <day>: Task '<task name>' completed! +<amount> <resource name>.` Other tasks accept one worker and finish as before.
- The meal takes 4 Biologics. If there are fewer, all are eaten, `hungry_days` goes up by 1 and the line is `Day <day>: The city went hungry. It needed <needed> Biologics and had <eaten>.` A full meal sets the count to 0. At 3, `starved` is set and a second line follows: `Day <day>: FAMINE: The city has starved.`
- The first tribute is 30 Materials on Day 8. Each payment sets the next one 10 days later and 10 larger. A miss is unchanged.

**Behaviour to specify**
- Order of a day: day, countdown, task work, removal of finished one-off tasks, income, the meal, tribute, random event. Payouts and that day's income therefore count for the meal and for tribute.
- Famine ends the day at once, as a failed tribute does: no tribute is handled, no event check is made, and the famine line is the last in the log. Later ticks change nothing and make no draws. Only one cause can ever be set.
- **Parity.** The comparison with the prototype is retired, because the rules have left it behind. Replace Scenarios A, B and C with recordings of the Godot game itself, and keep the method that checks the generator's draws first. Together the new scenarios cover: both payouts; a task assigned again after it pays; two workers on one task; the audit; the need bonus; a paid tribute and the next, larger one; hungry days followed by a full meal; an end by famine; an end by a missed tribute; and each random event that the old scenarios covered. Remove the instructions for recording from Python and say how to record from Godot.
- **The 200-game check.** Two runs of 200 games, one seed per game, with a new generator for each:
  - Nobody assigned: every game ends in famine, and the median last day is from 13 to 18.
  - The simple policy: no game ends before Day 40, and the median is past Day 80. Before each tick, assign every free subordinate. Rank them once per game by the average roll of their Logistics pool, with ties in list order. The best goes to `quota` and the second to `harvest`. The third goes to `harvest` when Biologics are below 6 times `food_needed()`, and otherwise to `quota`.
  - Stop a game that reaches Day 1000 and count it as a failure of the test.
- **Choosing the seeds.** The planner's rough Python model of these rules gave a median of 16 with nobody assigned and about 108 with the policy, but about 0.4% of policy games ended before Day 40 because of very weak dice. Measure seeds 1 to 2000 in Godot. Use the first block of 200 consecutive seeds (1 to 200, 201 to 400, and so on) that meets every line for both runs. State the block, and state openly in the spec how many of the 2000 games ended before Day 40. If no block passes, say so in the spec and the report. Do not change a balance number or pick single seeds.

## Scope
Only `hub/specs/daily-tick.md`. If another spec contradicts it, name the place in the report and leave it alone.

## Done when
- The field table, step table, draw table, G5, G8, the edge cases and the tests all describe the Stage B day, and nothing still says that only a failed tribute ends the game.
- Each changed rule cites `hub/decisions.md`.
- Tests with exact values cover: the step order, including a payout that saves the meal and one that saves the tribute on the same day; the starving day in full, with every field, the log and the draws made; ten more ticks after a famine that change nothing, `rng.state` included; a famine on the day a tribute is due; a missed tribute on a day when the city also went hungry but did not starve; and a new game after a famine.
- Every other multi-tick test, in particular T8 and T9, has been checked for a famine or a missed tribute that would now end it early, and its setup changed where needed.
- Each new scenario has its setup, draws, state after each tick and full log.
- The 200-game check gives the policy step by step, the seed block, the lowest and median last day measured for each run, and the time one full run of the check took.
- Every number was obtained by running throwaway code in Godot 4.8 that is not committed. The report says how, and names any that could not be run.
- The spec lists the methods in `tests/test_daily_tick.gd` that must change, and any other test file that runs whole ticks and breaks.
- "Open questions" lists the choices above that the owner has not made (famine ends the day at once, how the seeds were chosen, the retired parity check), each with its default.
- Only the file in scope is changed. The checks in the top-level README pass, with their output in the report.
