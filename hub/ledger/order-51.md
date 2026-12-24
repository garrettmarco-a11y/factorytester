# Order 51: Balance numbers, population and the daily meal, as classes the day does not use yet

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/resources.md

## Goal
The Stage B balance numbers, the population and the meal exist in `scripts/sim/` and are tested on their own. A later order makes `GameState` use them, so the game plays exactly as before when this order is done.

Another code order runs at the same time and changes `game_state.gd`, `sim_task.gd`, the Tasks tab and their tests. Do not touch those files, even where the spec says that `GameState` holds a `Population`.

**Build**
- `scripts/sim/balance.gd`: `class_name Balance`, with exactly the eleven constants in R7 and nothing else. Include the ones that nothing uses yet.
- `scripts/sim/population.gd`: `class_name Population`, extends `RefCounted`, with the members under "Class shape" and rules R8, R9, R11 and R12.
- `ResourceStockpile.take_up_to(type: int, amount: int) -> int`: rule R10 and its edge cases. `add`, `subtract`, `generate_daily`, the starting amounts and the income ranges do not change.

**Left for the later order, because they need whole days**
- `GameState.population`, the meal inside `advance_tick`, and `game_over_cause()`.
- The new values of T8 in `tests/test_resource_stockpile.gd`, the part of T13 about a new `GameState`, and T18.
- The part of T19 about other scripts. `imperial_tribute.gd` still holds its own numbers until then.

## Scope
Only these files, with the `.uid` files Godot makes for the new ones:
- `scripts/sim/balance.gd` (new)
- `scripts/sim/population.gd` (new)
- `scripts/sim/resource_stockpile.gd`
- `tests/test_population.gd` (new)
- `tests/test_resource_stockpile.gd`

## Done when
- `Balance` holds the eleven constants with the names and values in R7, and nothing else.
- `tests/test_resource_stockpile.gd` covers T11 and T12, every row, and T9 with the added `take_up_to` call. T1 to T8 and T10 still pass, with T8 unchanged.
- `tests/test_population.gd` covers T13 (without the `GameState` part), T14, T15, T16 and T17, with every row and the exact log lines.
- `population.gd` takes its numbers from `Balance` and repeats none of them in code or comments. The 1000 that R9 allows is the only exception.
- `take_up_to`, `food_needed` and `eat` take no generator and use no random function. `Population` does not write to a log; it returns its lines.
- No file outside the scope is changed, and no existing test in another file changes its result.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner counts a test that stops on a script error as passed, so search for both and say so in the report.
