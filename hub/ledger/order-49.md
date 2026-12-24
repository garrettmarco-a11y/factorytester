# Order 49: Revise the main screen spec: population and food, the new tasks, and two endings

- Type: spec
- Maker: analyst-1

- Type: spec
- Spec: hub/specs/main-screen.md

## Goal
`hub/specs/main-screen.md` states what the player sees in Stage B, so that builders can change the screen and its tests from it. The authority is "Stage B" in `hub/decisions.md` and `hub/roadmap.md`. The Godot game is now the authority on its own behaviour; `reference/` is only a record.

Four other spec orders run at the same time, on `tasks.md`, `resources.md`, `imperial-tribute.md` and `daily-tick.md`. All five rely on the fixed names and rules below. Use them exactly.

**Fixed names, shared by all five orders**
- `Balance` (`scripts/sim/balance.gd`) holds only constants: `QUOTA_PROGRESS` 15, `QUOTA_PAYOUT` 12, `HARVEST_PROGRESS` 15, `HARVEST_PAYOUT` 12, `POPULATION` 4000, `BIOLOGICS_PER_THOUSAND` 1, `HUNGRY_DAYS_LIMIT` 3, `FIRST_TRIBUTE_DAYS` 7, `FIRST_TRIBUTE_AMOUNT` 30, `TRIBUTE_INTERVAL` 10, `TRIBUTE_GROWTH` 10. The table of them is in `resources.md`.
- `SimTask.payout_type: int` (a `ResourceStockpile.ResourceType`, default -1) and `SimTask.payout_amount: int` (default 0). A paying task is one with `payout_amount` above 0.
- `SimTask.assigned_subordinates: Array[String]` replaces `assigned_subordinate`. It holds ids in the order they were assigned.
- `Population` (`scripts/sim/population.gd`): `size`, `hungry_days`, `starved: bool`, `food_needed() -> int`, `eat(stockpile: ResourceStockpile, day: int) -> Array[String]`. `GameState.population` holds it.
- `GameState.GameOverCause { NONE, TRIBUTE, FAMINE }` and `GameState.game_over_cause()`. `is_game_over()` is `true` when the cause is not `NONE`.

**Rules owned by the other specs, needed here for the seeded tests**
- Order of a day: day and countdown, task work, income, the meal, tribute, random event. A famine or a failed tribute ends the day at once.
- Starting tasks: `quota` (`Foundry Quota`, Logistics, 15 progress, pays 12 Materials), `harvest` (`Hydroponics Harvest`, Logistics, 15 progress, pays 12 Biologics), `audit` (unchanged). The text of the two new descriptions is fixed by `tasks.md`; tests here compare with the task's own `description`.
- A paying task accepts several subordinates, who share its progress and roll in the order they were assigned, with one progress line each. When a roll finishes it, later workers do not roll that day, the payout is added at once, everyone on it is freed, and progress goes back to 0. It stays in the list. Its line is `Day <day>: Task '<task name>' completed! +<amount> <resource name>.` The audit accepts one worker and leaves the list when it is done.
- The meal takes 4 Biologics. If there are fewer, all are eaten, `hungry_days` goes up by 1 and the line is `Day <day>: The city went hungry. It needed <needed> Biologics and had <eaten>.` A full meal sets the count to 0. At 3, `starved` is set and a second line follows: `Day <day>: FAMINE: The city has starved.`
- The first tribute is 30 Materials on Day 8. Each payment sets the next one 10 days later and 10 larger.

**Behaviour to specify**
1. **Status panel.** Below the tribute line, a line `Population: 4,000`, with a comma between thousands, and a line for food that shows how much the population eats each day. While `hungry_days` is above 0, the panel also shows the count and the limit, with the `[!]` mark. Give exact texts and node names. The panel reads its values from the simulation and works out no rule.
2. **Task list.** The three starting tasks. A paying task's entry also shows its payout. With several workers the line reads `Assigned to: <name>, <name>`, in the order they were assigned. After a payout the task is at 0% with nobody assigned.
3. **Assigning.** Several subordinates can be assigned to a paying task, one press at a time, and the success message is the same as now. The choices in the two boxes stay after a payout, so the same pair can be assigned again with one press.
4. **Log.** Payout, hungry and famine lines are shown as they are.
5. **Game over.** The title stays `Game Over`. For a tribute the text is unchanged. For famine it is `The city starved. The game is over. Press New Game to play again.` The screen picks the text from `game_over_cause()`. Everything else in M13 and M15 holds for both endings.
6. **Low Materials alert.** The rule is unchanged; the amount it names now grows.

Give no advice or forecast to the player and add no pop-up for a hungry day: neither is in the stage.

## Scope
Only `hub/specs/main-screen.md`. If another spec contradicts it, name the place in the report and leave it alone.

## Done when
- The report says which rule and test cover each Stage B acceptance line that concerns the interface.
- No rule, test or walkthrough step still uses `Improve Mining Operations`, `Security Patrol Schedule`, `Noble Relations`, four starting tasks, a countdown of 30 days after a payment, or a single way to lose, except where old behaviour is described as replaced.
- Exact texts are given for every new or changed line and message, and tests compare them whole.
- Tests with exact steps and values cover: the status panel at launch, with 1 and 2 hungry days, and after a full meal; the task list at launch; one, two and three workers on a task; a payout seen in the list, the resources and the log, followed by assigning the same pair again; each of the two game-over messages; blocked controls and New Game after a famine; and the alert for the second tribute, at 40 Materials.
- T11 to T35 are revised wherever the meal, the new tasks or the new tribute change a value. Values that depend on a seed were obtained by running throwaway code in Godot 4.8 that is not committed. The report says how, and names any that could not be run.
- The walkthrough for a person is revised. It no longer asks the player to edit a number to see the alert or the end of the game, if ordinary play now reaches them.
- "Parts that can be built separately" has a table of the Stage B changes: each part with its rules, its files, the existing tests it breaks, and what must be merged first. Parts meant to be built side by side share no file. It names every interface file and test that uses `assigned_subordinate` or a removed task id, because those break as soon as the simulation changes.
- The screen still holds no rules, and M1's three calls stay the only ones that change the game.
- "Open questions" no longer asks whether the alert and the end of the game can be reached, and lists the new choices the owner has not made, each with its default.
- Only the file in scope is changed. The checks in the top-level README pass, with their output in the report.
