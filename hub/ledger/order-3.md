# Order 3: Spec: dice pools and rolls

- Type: spec
- Maker: analyst-1

- Type: spec

## Goal
`hub/specs/dice-pools.md` states exactly how dice pools behave in the prototype, so a builder can write `DicePool` without reading the Python.

Read from `reference/grimdark_system_admin.py`: `DiceType`, `DicePool.roll`, `DicePool.__str__`.

Cover:
- The die types D3, D6 and D10, and the range of each.
- A roll is one draw per die, in pool order, summed. An empty pool rolls 0 and makes no draws.
- The display text: grouped by die type, smallest die first, count shown only above 1, joined with `+` (for example `2D6+D10`), and `0` for an empty pool.

Leave to other specs: how starting pools are generated and the need bonus (`subordinates.md`).

## Shared conventions (the same in every Stage P spec)
- Simulation classes are `RefCounted`, in `scripts/sim/`: `DicePool`, `Subordinate`, `SimTask`, `ResourceStockpile`, `ImperialTribute`, `RandomEvents`, `GameState`.
- One `RandomNumberGenerator` is passed in. Python `random.randint(a, b)` becomes `rng.randi_range(a, b)`; `random.random()` becomes `rng.randf()`; `random.choice(items)` becomes one `rng.randi_range(0, items.size() - 1)` used as an index.
- Subordinates, tasks and events have an internal id separate from the display name. Logic uses ids; log and screen text use display names.
- Describe only what the prototype does. Oddities and possible improvements go under "Open questions", not in the rules.
- Other specs are being written at the same time. Refer to them by file name and do not restate their rules.

## Scope
`hub/specs/dice-pools.md` only.

## Done when
- The file has sections for what the player sees, rules, edge cases, how to test, and open questions.
- Every rule cites the prototype function it came from and agrees with it.
- The random draws are listed in order.
- Every rule has at least one test with concrete input and expected result, including the empty pool and the display text of a mixed pool given out of order.
- No other file is changed, and the checks in the top-level README pass.
