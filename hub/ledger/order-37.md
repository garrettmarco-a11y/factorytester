# Order 37: Simulation: a failed tribute ends the game, and the low Materials question

- Type: code
- Maker: builder-1

- Type: code
- Specs: hub/specs/imperial-tribute.md and hub/specs/daily-tick.md

## Goal
The simulation follows the Stage Q rules for a failed tribute, and can answer whether the low Materials alert is due. The authority is `imperial-tribute.md` (R1 to R10) and `daily-tick.md` (G1 to G8). Both differ from `reference/` on purpose; see "Changes from the prototype" in `hub/decisions.md`.

- Add `ImperialTribute.failed: bool`, `false` at the start. `handle` sets it to `true` on a miss and no longer resets `days_until_due`. Remove the 7-day grace period and its constant.
- Add `ImperialTribute.is_low_materials_alert(stockpile: ResourceStockpile) -> bool` (R10). It changes nothing and makes no draws.
- Add `GameState.is_game_over() -> bool`, which returns `tribute.failed`. Do not add a second flag.
- `advance_tick` returns at once if the game is already over. If the tribute fails, the tick ends straight after the missed line, with no random event check and no event draws.
- `assign_subordinate_to_task`, the missed line's text, payment, the amount and the order of steps on every other day stay as they are.

The interface is not part of this order. Until a later order changes it, the screen does not react to the end of the game. That is expected.

## Scope
Only these files:
- `scripts/sim/imperial_tribute.gd`
- `scripts/sim/game_state.gd`
- `tests/test_imperial_tribute.gd`
- `tests/test_daily_tick.gd`

Other orders are changing `scripts/ui/`, `scripts/main.gd` and their tests at the same time. Leave those alone.

## Done when
- `tests/test_imperial_tribute.gd` covers T1 to T6 and T8 to T14 of `imperial-tribute.md` with the spec's exact values. T7 is checked by reading the code.
- `tests/test_daily_tick.gd` covers T1 to T17 of `daily-tick.md` with the spec's exact values. This includes Scenario B cut off at the failure and followed by ten ticks that change nothing, and the new Scenario C.
- The methods listed under "Existing tests that must change" in both specs are changed as described there. No other existing check is weakened or removed.
- After a miss, ten more calls to `advance_tick` leave the day, countdown, tasks, subordinates, resources, log and `rng.state` unchanged.
- With 29 Materials at the tribute check the game is over and nothing is taken. With 30 the tribute is paid and the game goes on.
- Nothing in `scripts/sim/` still sets the countdown to 7 after a miss.
- Every class in `scripts/sim/` still extends `RefCounted` and uses no node or scene.
- Only the files in scope are changed. The checks in the top-level README pass, with their output in the report.
