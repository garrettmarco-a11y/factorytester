# Order 40: Clock: start paused at Slow, and show the chosen speed while paused

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/main-screen.md (rules M3, M4 and M5, tests T1 to T13 and T24 to T28; part Q3 under "Stage Q changes")

## Goal
- A new game, at launch and after New Game, is paused with Slow chosen. Pressing Play runs the clock at Slow.
- While paused, the indicator reads `Speed: <speed> (paused)` and the chosen speed's button is disabled, the same mark as while running.
- `TickClock.Speed.NONE` is removed. `TickClock` starts with `speed` `SLOW` and `running` `false`.
- The clock panel's method becomes `refresh(clock: TickClock, game_over: bool = false) -> void`. When `game_over` is `true`, Play/Pause, Slow, Normal, Fast and Single Tick are disabled and New Game stays enabled, as in the M4 table.
- The main screen's `start(rng)` makes a new `TickClock` as well as a new game, so a confirmed New Game goes back to Slow. The open tab and the two assignment choices are still kept.

**Not in this order:** the main screen's reaction to game over, the low Materials alert and waiting messages (M13 to M15). A later order adds them and passes the real `game_over` answer. Here the main screen leaves the argument out. Do not call `is_game_over()` or `is_low_materials_alert()`: another order is adding them to the simulation at the same time.

## Scope
Only these files:
- `scripts/ui/tick_clock.gd`
- `scripts/ui/clock_panel.gd`
- `scenes/ui/clock_panel.tscn`
- `scripts/main.gd`
- `tests/test_tick_clock.gd`
- `tests/test_clock_panel.gd`
- `tests/test_main_screen.gd`

Other orders are changing the simulation, the status panel and the Events Log tab at the same time. Leave those alone.

## Done when
- `NONE` and the text `Speed: Paused` no longer appear in `scripts/`, `scenes/` or `tests/` as a speed or an indicator text. The test that chooses `NONE` while running is removed, as the spec says.
- `tests/test_tick_clock.gd` covers T1 to T10 with the spec's values.
- `tests/test_clock_panel.gd` covers every row of T12, including the two game-over rows, one panel taken from each row to every other row, and the default argument. T13 still passes.
- `tests/test_main_screen.gd` covers T24, the full T25 table and T26 as the spec now gives them. This includes New Game after Fast was chosen: the new game is paused, reads `Speed: Slow (paused)`, and then runs at Slow. T27 and T28 still pass.
- After New Game and No, the clock keeps running with its wait unchanged. The generator is never reseeded.
- The longest indicator text, `Speed: Normal (paused)`, fits in the clock panel without being cut off at the project's window size. The report says how this was checked.
- Only the files in scope are changed. The checks in the top-level README pass, with their output in the report.
