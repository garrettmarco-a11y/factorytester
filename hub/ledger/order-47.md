# Order 47: Revise the tribute spec: due every 10 days and 10 Materials larger each time

- Type: spec
- Maker: analyst-1

- Type: spec
- Spec: hub/specs/imperial-tribute.md

## Goal
`hub/specs/imperial-tribute.md` states the Stage B tribute, so that a builder can change `scripts/sim/imperial_tribute.gd` and its tests from it. The authority is "Tribute climbs" under "Stage B" in `hub/decisions.md`, and `hub/roadmap.md`. The Godot game is now the authority on its own behaviour; `reference/` is only a record.

Four other spec orders run at the same time, on `tasks.md`, `resources.md`, `daily-tick.md` and `main-screen.md`. All five rely on the fixed names below. Use them exactly.

**Fixed names, shared by all five orders**
- `Balance` (`scripts/sim/balance.gd`) holds only constants: `QUOTA_PROGRESS` 15, `QUOTA_PAYOUT` 12, `HARVEST_PROGRESS` 15, `HARVEST_PAYOUT` 12, `POPULATION` 4000, `BIOLOGICS_PER_THOUSAND` 1, `HUNGRY_DAYS_LIMIT` 3, `FIRST_TRIBUTE_DAYS` 7, `FIRST_TRIBUTE_AMOUNT` 30, `TRIBUTE_INTERVAL` 10, `TRIBUTE_GROWTH` 10. The table of them is in `resources.md`.
- `Population` (`scripts/sim/population.gd`): `size`, `hungry_days`, `starved: bool`, `food_needed() -> int`, `eat(stockpile: ResourceStockpile, day: int) -> Array[String]`. `GameState.population` holds it.
- `GameState.GameOverCause { NONE, TRIBUTE, FAMINE }` and `GameState.game_over_cause()`. `is_game_over()` is `true` when the cause is not `NONE`. The cause is `TRIBUTE` when `tribute.failed` is `true`.
- Order of a day: day and countdown, task work, income, the meal, tribute, random event. A famine or a failed tribute ends the day at once.

**Behaviour to specify**
- A new game starts with `days_until_due` 7 and `amount` 30, both from `Balance`, so the first tribute is handled on Day 8.
- Paying takes the full `amount` and logs the existing paid line with the amount just paid. Then `days_until_due` becomes 10 and `amount` grows by 10. Tributes that are all paid fall on Days 8, 18, 28 and 38, for 30, 40, 50 and 60 Materials.
- A miss is unchanged: nothing is taken, the line is the same, `failed` is set, and neither the countdown nor `amount` changes.
- The low Materials alert keeps its rule. It is judged against the current `amount` and comes at most once per tribute.
- On a day when the city starves, tribute is not handled, because the day has already ended.
- No random draws, as before.

## Scope
Only `hub/specs/imperial-tribute.md`. If another spec contradicts it, name the place in the report and leave it alone.

## Done when
- No rule, table or test still says that a payment sets the countdown to 30, that the amount never changes, or that the game is over only through a tribute, except where old behaviour is described as replaced.
- Each changed rule cites `hub/decisions.md`.
- T1 to T14 are revised where they change. Tests with exact values cover: paying at exactly the amount and missing at one below it, for the first tribute and for a later one; the paid line naming the old amount and not the new one; days and amounts of the first four tributes; a miss leaving `amount` unchanged; and the alert once per tribute at two different amounts, with one Material too few and with exactly enough.
- Tests that run whole ticks also keep the city fed, by setting Biologics before each tick, so that no famine ends them early. The spec says so.
- Every value for a changed whole-tick test was obtained by running throwaway code in Godot 4.8 that is not committed. The report says how, and names any value that could not be run.
- The spec lists the methods in `tests/test_imperial_tribute.gd` that must change in the code order, and what changes in each.
- "Open questions" no longer asks about the cadence, and every question left has a default.
- Only the file in scope is changed. The checks in the top-level README pass, with their output in the report.
