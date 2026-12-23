# Order 8: Spec: Imperial tribute

- Type: spec
- Maker: analyst-1

- Type: spec

## Goal
`hub/specs/imperial-tribute.md` states exactly when tribute falls due and what happens when it is paid or missed.

Read from `reference/grimdark_system_admin.py`: the tribute fields in `GameState.__init__`, the tribute lines in `GameState.advance_tick`, `GameState._handle_imperial_tribute`.

Cover:
- The starting values: due in 7 days, 30 Materials.
- The counter goes down by 1 at the start of each tick and tribute is handled when it is 0 or less. The first tribute is therefore handled on the seventh tick, which is day 8.
- Payment is automatic when Materials are at least the amount due. The full amount is taken and the counter becomes 30.
- A missed payment takes nothing, logs a warning and sets the counter to 7. The amount does not grow, no debt is kept, and there is no other consequence.
- The exact text of both log lines.
- No random draws.
- After any tick the counter is above 0, so a player never sees 0 days.

`hub/decisions.md` lists the consequences and cadence of tribute as undecided. Record the prototype's behaviour only. Do not design or recommend consequences; one line under open questions pointing to that entry is enough.

Leave to other specs: the place of tribute within the day (`daily-tick.md`), stockpile rules (`resources.md`), how the countdown is shown (`main-screen.md`).

## Shared conventions (the same in every Stage P spec)
- Simulation classes are `RefCounted`, in `scripts/sim/`: `DicePool`, `Subordinate`, `SimTask`, `ResourceStockpile`, `ImperialTribute`, `RandomEvents`, `GameState`.
- One `RandomNumberGenerator` is passed in. Python `random.randint(a, b)` becomes `rng.randi_range(a, b)`; `random.random()` becomes `rng.randf()`; `random.choice(items)` becomes one `rng.randi_range(0, items.size() - 1)` used as an index.
- Subordinates, tasks and events have an internal id separate from the display name. Logic uses ids; log and screen text use display names.
- Describe only what the prototype does. Oddities and possible improvements go under "Open questions", not in the rules.
- Other specs are being written at the same time. Refer to them by file name and do not restate their rules.

## Scope
`hub/specs/imperial-tribute.md` only.

## Done when
- The file has sections for what the player sees, rules, edge cases, how to test, and open questions.
- Every rule cites the prototype function it came from and agrees with it, and log text matches the prototype word for word.
- Every rule has at least one test with concrete input and expected result, including Materials at exactly 30 and at 29 when tribute is handled, and the counter after each outcome.
- No new consequence, amount or timing is introduced.
- No other file is changed, and the checks in the top-level README pass.
