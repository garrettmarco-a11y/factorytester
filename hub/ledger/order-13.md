# Order 13: Simulation: resource stockpile and daily generation

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/resources.md

## Goal
The `ResourceStockpile` class exists in `scripts/sim/resource_stockpile.gd` and does everything in `hub/specs/resources.md`, rules R1 to R6 and the edge cases. Use the names under "Class shape" in the spec as written, and take the default for each open question.

- Declare `class_name ResourceStockpile` and extend `RefCounted`. Later simulation classes refer to it by that name.
- The spec gives each type a display name but no function for reading it. Add `static func type_name(type: int) -> String`, returning `Materials`, `Biologics` or `Minerals`, and `""` for an unknown type.
- `generate_daily(rng)` uses only the `RandomNumberGenerator` passed to it. No global random functions, and the stockpile does not keep a generator.
- `add` and `subtract` take no generator.
- No node, scene tree, timer or signal.

This is one of the first simulation orders. `DicePool` is being built at the same time in another order. Do not create it, or `Subordinate`, `SimTask`, `ImperialTribute`, `RandomEvents` or `GameState`, not even as stubs. Do not add production, consumption, caps or any other economy rule; `hub/decisions.md` lists the economy as undecided.

## Scope
Only these files, plus the `.uid` file Godot makes for each:
- `scripts/sim/resource_stockpile.gd`
- `tests/test_resource_stockpile.gd`

Do not change `tests/run_tests.gd`, `project.godot`, or the placeholder `Counter` script, scene and test.

## Done when
- `tests/test_resource_stockpile.gd` covers T1 to T7, T9 and T10 in the spec with the inputs and expected results given there. Each test method or failure message names the spec test it covers.
- T8 is not written. It needs `GameState`, which does not exist yet, and belongs to a later order. The report says so.
- T1 checks the display names through `type_name`, and `type_name(99)` returns `""`.
- T5 checks the seeded results and the next `randi_range(1, 1000)`, so a missed or extra draw fails.
- T6 runs every seed from 1 to 100 and compares the three increases and the generator's `state` with draws made by hand on a second generator.
- Subtracting exactly the stock returns `true` and leaves 0. Subtracting one more returns `false` and changes nothing.
- Behaviour agrees with `Resources` and the resource generation lines of `GameState.advance_tick` in `reference/grimdark_system_admin.py`.
- No file outside the scope is changed.
- The checks in the top-level README pass, including the existing `Counter` tests, and their output is in the report.
