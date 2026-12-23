# Order 9: Spec: random events

- Type: spec
- Maker: analyst-1

- Type: spec

## Goal
`hub/specs/random-events.md` states exactly when random events happen, which ones exist and what each does.

Read from `reference/grimdark_system_admin.py`: the event check at the end of `GameState.advance_tick`, `GameState._generate_random_event`.

Cover:
- One check per tick: an event happens when the draw is below 0.1.
- The five events in list order, equally likely, each with an internal id, its exact log text and its effect: asteroid mining adds 3 to 8 Minerals; food riots take 5 to 10 Biologics; equipment malfunction takes 3 to 7 Materials; the merchant convoy and the heretic cell only write their log line.
- The prototype chooses the effect by searching the event text. In Godot the effect is tied to the event id, with the same results.
- A loss larger than the stock is refused whole, so nothing is taken. The amount is still drawn, and no extra log line is written.
- The draw order: the check, the choice of event, then the amount for the three events that have one.

These are placeholder events. Do not add events, change odds or suggest balance.

Leave to other specs: the place of the check within the day (`daily-tick.md`), stockpile rules (`resources.md`).

## Shared conventions (the same in every Stage P spec)
- Simulation classes are `RefCounted`, in `scripts/sim/`: `DicePool`, `Subordinate`, `SimTask`, `ResourceStockpile`, `ImperialTribute`, `RandomEvents`, `GameState`.
- One `RandomNumberGenerator` is passed in. Python `random.randint(a, b)` becomes `rng.randi_range(a, b)`; `random.random()` becomes `rng.randf()`; `random.choice(items)` becomes one `rng.randi_range(0, items.size() - 1)` used as an index.
- Subordinates, tasks and events have an internal id separate from the display name. Logic uses ids; log and screen text use display names.
- Describe only what the prototype does. Oddities and possible improvements go under "Open questions", not in the rules.
- Other specs are being written at the same time. Refer to them by file name and do not restate their rules.

## Scope
`hub/specs/random-events.md` only.

## Done when
- The file has sections for what the player sees, rules, edge cases, how to test, and open questions.
- Every rule cites the prototype function it came from and agrees with it, and log text matches the prototype word for word.
- The random draws are listed in order for each of the five events and for a day with no event.
- Every event has a test with concrete starting stock and expected result, and both loss events also have one where the stock is too small.
- The tests can reach a chosen event without waiting for a lucky roll.
- No other file is changed, and the checks in the top-level README pass.
