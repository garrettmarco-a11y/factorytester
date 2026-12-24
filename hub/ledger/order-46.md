# Order 46: Revise the resources spec: population, the daily meal and hungry days

- Type: spec
- Maker: analyst-1

- Type: spec
- Specs: hub/specs/resources.md, and test T7 in hub/specs/random-events.md

## Goal
`hub/specs/resources.md` states the Stage B rules for population, food and famine, and lists the balance numbers, so that a builder can write them from it. The authority is "Stage B" in `hub/decisions.md` and `hub/roadmap.md`. The Godot game is now the authority on its own behaviour; `reference/` is only a record.

Four other spec orders run at the same time, on `tasks.md`, `imperial-tribute.md`, `daily-tick.md` and `main-screen.md`. All five rely on the fixed names below. Use them exactly.

**Fixed names, shared by all five orders**
- `Balance` (`scripts/sim/balance.gd`) holds only constants: `QUOTA_PROGRESS` 15, `QUOTA_PAYOUT` 12, `HARVEST_PROGRESS` 15, `HARVEST_PAYOUT` 12, `POPULATION` 4000, `BIOLOGICS_PER_THOUSAND` 1, `HUNGRY_DAYS_LIMIT` 3, `FIRST_TRIBUTE_DAYS` 7, `FIRST_TRIBUTE_AMOUNT` 30, `TRIBUTE_INTERVAL` 10, `TRIBUTE_GROWTH` 10.
- `SimTask.payout_type: int` (a `ResourceStockpile.ResourceType`, default -1) and `SimTask.payout_amount: int` (default 0). A paying task is one with `payout_amount` above 0.
- `SimTask.assigned_subordinates: Array[String]` replaces `assigned_subordinate`.
- `Population` (`scripts/sim/population.gd`, extends `RefCounted`): `size: int`, `hungry_days: int`, `starved: bool`, `food_needed() -> int`, `eat(stockpile: ResourceStockpile, day: int) -> Array[String]`. `GameState.population` holds it.
- `ResourceStockpile.take_up_to(type: int, amount: int) -> int` takes what there is, up to `amount`, and returns how much it took.
- `GameState.GameOverCause { NONE, TRIBUTE, FAMINE }` and `GameState.game_over_cause()`. `is_game_over()` is `true` when the cause is not `NONE`.
- Order of a day: day and countdown, task work, income, the meal, tribute, random event. A famine or a failed tribute ends the day at once.

**Behaviour to specify**
- `Balance` is the one home of the Stage B numbers. This spec holds the table of all eleven constants, with a meaning for each. No other script repeats one of these numbers.
- A new game has `size` 4000, `hungry_days` 0 and `starved` `false`. The size never changes in this stage. `food_needed()` is 1 Biologics for each 1,000 people, so 4.
- `eat` with enough Biologics takes `food_needed()`, sets `hungry_days` to 0 and returns no lines. Holding exactly the amount needed is enough.
- `eat` with too few takes all that is left, adds 1 to `hungry_days` and returns the line `Day <day>: The city went hungry. It needed <needed> Biologics and had <eaten>.`
- When `hungry_days` reaches `HUNGRY_DAYS_LIMIT`, `starved` becomes `true` and `eat` returns a second line after that one: `Day <day>: FAMINE: The city has starved.` Nothing sets `starved` back.
- `eat` makes no random draws.
- Starting stock and daily income do not change. `subtract` still refuses a loss larger than the stock, so random events work as before.
- Test T7 in `random-events.md` runs whole days, so its Biologics now include the meal. Update that test and nothing else in the file.

## Scope
Only `hub/specs/resources.md` and `hub/specs/random-events.md`. If another spec contradicts them, name the place in the report and leave it alone.

## Done when
- The spec uses the fixed names with the meanings above and holds the table of all eleven constants.
- Each new rule cites `hub/decisions.md`.
- There are tests with exact expected values for: a new `Population`; `food_needed()` at 4,000; `take_up_to` below, at and above the stock and at 0; a meal with 5, 4, 3 and 0 Biologics, giving stock, count, flag and lines; one and two hungry days followed by a full meal, which sets the count to 0; three hungry days in a row; and hungry days that are not in a row, which do not end the game.
- A check by reading the code says that each Stage B number appears as a constant in `balance.gd` only.
- T7 in `random-events.md` has values for all six seeds that include the meal. The rest of that file is unchanged.
- Every seeded value was obtained by running throwaway code in Godot 4.8 that is not committed. The report says how, and names any value that could not be run.
- The specs list the existing test methods, by file, that these changes break.
- "Open questions" lists the choices above that the owner has not made (the two log lines, and taking what is left with `take_up_to`), each with its default.
- Only the files in scope are changed. The checks in the top-level README pass, with their output in the report.
