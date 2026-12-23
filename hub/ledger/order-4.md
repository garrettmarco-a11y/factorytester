# Order 4: Spec: subordinates and needs

- Type: spec
- Maker: analyst-1

- Type: spec

## Goal
`hub/specs/subordinates.md` states exactly what a subordinate is, how the starting three are generated, and how needs affect rolls.

Read from `reference/grimdark_system_admin.py`: `GovernanceArea`, `Subordinate` (including `get_stat` and `roll_for_area`), `GameState._generate_starting_subordinates`.

Cover:
- The three governance areas. This spec owns that definition.
- The fields of a subordinate and their starting values, plus an internal id for each starting subordinate.
- Which three names are used and in what order, and that the other two names in the list are unused.
- Generation, with the exact draw order for each subordinate: three first dice (logistics, security, intelligence); then, for each area in that order, a `< 0.3` check followed at once by the extra die if it passes; then the need, chosen from six equally likely entries, one of which is no need.
- The roll for an area: the pool's roll plus a single +2 if the need is fulfilled. The bonus is per roll, not per die. The code checks only the fulfilled flag, not whether a need exists.
- Nothing in the prototype ever fulfils a need. Record that as an open question and do not invent a way to do it.

Leave to other specs: how a pool rolls and displays (`dice-pools.md`), assignment and release (`tasks.md`), screen layout (`main-screen.md`).

## Shared conventions (the same in every Stage P spec)
- Simulation classes are `RefCounted`, in `scripts/sim/`: `DicePool`, `Subordinate`, `SimTask`, `ResourceStockpile`, `ImperialTribute`, `RandomEvents`, `GameState`.
- One `RandomNumberGenerator` is passed in. Python `random.randint(a, b)` becomes `rng.randi_range(a, b)`; `random.random()` becomes `rng.randf()`; `random.choice(items)` becomes one `rng.randi_range(0, items.size() - 1)` used as an index.
- Subordinates, tasks and events have an internal id separate from the display name. Logic uses ids; log and screen text use display names.
- Describe only what the prototype does. Oddities and possible improvements go under "Open questions", not in the rules.
- Other specs are being written at the same time. Refer to them by file name and do not restate their rules.

## Scope
`hub/specs/subordinates.md` only.

## Done when
- The file has sections for what the player sees, rules, edge cases, how to test, and open questions.
- Every rule cites the prototype function it came from and agrees with it.
- The generation draws are listed in order, including the conditional ones, and the index order of the dice and needs lists is given.
- Every rule has at least one test with concrete input and expected result, including a roll with and without the need bonus.
- No other file is changed, and the checks in the top-level README pass.
