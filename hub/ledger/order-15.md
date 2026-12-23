# Order 15: Simulation: subordinates, needs and the starting three

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/subordinates.md

## Goal
The `Subordinate` class exists in `scripts/sim/subordinate.gd` and does everything in `hub/specs/subordinates.md`, rules S1 to S7 and the edge cases. Use the spec's names as written and take the default for each open question.

- Declare `class_name Subordinate` and extend `RefCounted`. Later simulation classes refer to it by that name.
- Declare `enum GovernanceArea { LOGISTICS, SECURITY, INTELLIGENCE }` inside it.
- Constructor: `Subordinate.new(id, name, logistics, security, intelligence, need = "")`. The three pools are `DicePool` objects, kept as given and not copied.
- `get_stat(area: int) -> DicePool` and `roll_for_area(area: int, rng: RandomNumberGenerator) -> int`.
- The spec gives each area a display name but no function for reading it. Add `static func area_name(area: int) -> String`, returning `Logistics`, `Security` or `Intelligence`, and `""` for an unknown area.
- The spec says `GameState` creates the starting three. `GameState` does not exist yet, so put the generation here as `static func generate_starting(rng: RandomNumberGenerator) -> Array[Subordinate]`. A later order makes `GameState` call it. It makes exactly the draws in S5, in that order, and no others.
- All randomness uses only the `RandomNumberGenerator` passed in. No global random functions, and the subordinate does not keep a generator.
- No node, scene tree, timer or signal.
- Add no way for the game to fulfil a need. Only tests set `need_fulfilled`.

`DicePool` is already merged; use it and do not change it. `ImperialTribute`, `RandomEvents`, `SimTask` and `TickClock` are being built at the same time in other orders. Do not create them or `GameState`, not even as stubs.

## Scope
Only these files, plus the `.uid` file Godot makes for each:
- `scripts/sim/subordinate.gd`
- `tests/test_subordinate.gd`

## Done when
- `tests/test_subordinate.gd` covers T1 to T9 in the spec with the inputs and expected results given there. Each test method or failure message names the spec test it covers.
- Where T3, T4 and T5 say to construct `GameState` with a seed, the tests call `Subordinate.generate_starting(rng)` with a generator with that seed. The expected values are the same. The report says this was done.
- T4 checks all four seeds (1, 2, 8 and 20): every pool in stored order, and every need.
- T5 checks the next `randi_range(1, 1000)` for all four seeds, so a missed or extra draw fails.
- T1 checks the display names through `area_name`, and `area_name(99)` returns `""`.
- T7 shows the bonus is +2 per roll and not per die, and is given when the flag is set with no need.
- T10 is checked by reading: the second-die comparison is `< 0.3`, not `<=`.
- Behaviour agrees with `Subordinate` and `GameState._generate_starting_subordinates` in `reference/grimdark_system_admin.py`.
- No file outside the scope is changed.
- The checks in the top-level README pass, including all existing tests, and their output is in the report.
