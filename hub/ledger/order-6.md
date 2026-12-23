# Order 6: Spec: resources and daily generation

- Type: spec
- Maker: analyst-1

- Type: spec

## Goal
`hub/specs/resources.md` states exactly how the three stockpiles start, change and grow each day.

Read from `reference/grimdark_system_admin.py`: `ResourceType`, `Resources` (including `add` and `subtract`), the resource generation lines in `GameState.advance_tick`.

Cover:
- Materials, Biologics and Minerals, and their starting amounts of 50, 30 and 20.
- Adding, and subtracting: a subtraction larger than the stock is refused whole, changes nothing and reports failure; an exact match succeeds and leaves 0.
- Daily generation, with ranges and draw order: Materials 1 to 3, Biologics 1 to 2, Minerals 0 to 2. It writes no log line.
- Edge cases: there is no upper limit, and negative amounts are not checked for.

Leave to other specs: the place of generation within the day (`daily-tick.md`), tribute payment (`imperial-tribute.md`), event effects (`random-events.md`). Do not propose production, consumption or an economy; `hub/decisions.md` lists that as undecided.

## Shared conventions (the same in every Stage P spec)
- Simulation classes are `RefCounted`, in `scripts/sim/`: `DicePool`, `Subordinate`, `SimTask`, `ResourceStockpile`, `ImperialTribute`, `RandomEvents`, `GameState`.
- One `RandomNumberGenerator` is passed in. Python `random.randint(a, b)` becomes `rng.randi_range(a, b)`; `random.random()` becomes `rng.randf()`; `random.choice(items)` becomes one `rng.randi_range(0, items.size() - 1)` used as an index.
- Subordinates, tasks and events have an internal id separate from the display name. Logic uses ids; log and screen text use display names.
- Describe only what the prototype does. Oddities and possible improvements go under "Open questions", not in the rules.
- Other specs are being written at the same time. Refer to them by file name and do not restate their rules.

## Scope
`hub/specs/resources.md` only.

## Done when
- The file has sections for what the player sees, rules, edge cases, how to test, and open questions.
- Every rule cites the prototype function it came from and agrees with it.
- The three generation draws are listed in order.
- Every rule has at least one test with concrete input and expected result, including subtracting exactly the stock and one more than the stock.
- No other file is changed, and the checks in the top-level README pass.
