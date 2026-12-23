# Order 12: Simulation: dice pools

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/dice-pools.md

## Goal
The `DicePool` class exists in `scripts/sim/dice_pool.gd` and does everything in `hub/specs/dice-pools.md`, rules R1 to R6 and the edge cases. Use the names under "Class shape" in the spec as written, and take the default for each open question.

- Declare `class_name DicePool` and extend `RefCounted`. Later simulation classes refer to it by that name.
- `roll(rng)` uses only the `RandomNumberGenerator` passed to it. No global random functions, and the pool does not keep a generator.
- No node, scene tree, timer or signal.

This is the first of several simulation orders. `ResourceStockpile` is being built at the same time in another order. Do not create it, or `Subordinate`, `SimTask`, `ImperialTribute`, `RandomEvents` or `GameState`, not even as stubs. How starting pools are generated and the need bonus belong to a later order.

## Scope
Only these files, plus the `.uid` file Godot makes for each:
- `scripts/sim/dice_pool.gd`
- `tests/test_dice_pool.gd`

Do not change `tests/run_tests.gd`, `project.godot`, or the placeholder `Counter` script, scene and test.

## Done when
- `tests/test_dice_pool.gd` covers T1 to T13 in the spec with the inputs and expected results given there. Each test method or failure message names the spec test it covers.
- T3 and T4 run every seed from 1 to 100 and compare both the total and the generator's `state` with draws made by hand on a second generator.
- An empty pool rolls 0, leaves `rng.state` unchanged and shows `0`.
- `[D10, D6, D3, D6, D10, D6]` shows `D3+3D6+2D10`, and `dice` keeps its order after rolling and after making the text.
- Behaviour agrees with `DicePool` in `reference/grimdark_system_admin.py`.
- No file outside the scope is changed.
- The checks in the top-level README pass, including the existing `Counter` tests, and their output is in the report.
