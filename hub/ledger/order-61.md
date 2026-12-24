# Order 61: Revise the random events spec: two events retired, and whole-day values that shift

- Type: spec
- Maker: analyst-1

- Type: spec
- Specs: hub/specs/random-events.md, with small updates to hub/specs/resources.md and hub/specs/imperial-tribute.md

## Goal
`hub/specs/random-events.md` describes three equally likely events, and the whole-day seeded tests in these three specs hold values that are right under the Stage C day. The authority is "Stage C" in `hub/decisions.md` and `hub/roadmap.md`.

Five other spec orders run at the same time, on `threats.md` (new), `tasks.md`, `subordinates.md`, `daily-tick.md` and `main-screen.md`. All six rely on the shared block below. Use it exactly.

**Shared by all six orders, as far as needed here**
- `Threat` (`scripts/sim/threat.gd`) has a static `form(rng, hungry: bool) -> Threat`, which returns `null` if nothing forms. `GameState.threat` holds the current threat or `null`.
- Order of a day: (1) day goes up, tribute countdown and every `injured_days` above 0 go down by 1; (2) task work, removal of finished tasks, then `frozen_days` above 0 goes down by 1; (3) income; (4) the meal; (5) the threat step; (6) tribute; (7) random event. A famine or a failed tribute still ends the day at once.
- The threat step, when no threat exists, draws `randf()` and compares it with `Balance.THREAT_CHANCE` 0.08, or `Balance.THREAT_CHANCE_HUNGRY` 0.24 when `population.hungry_days` is above 0. If it passes, more draws follow, in this order: `randf()` below 0.5 (0.75 when hungry) for a riot; for a raid only, `randf()` below 0.5 for the gang, otherwise bandits; `randf()` below 0.3 for large. So every day without a threat has at least one more draw than in Stage B, between income and the event check.
- A new threat adds a task to `tasks` and the line `Day <day>: THREAT: A <size> <threat> is forming. It strikes in <n> days.`, where `<threat>` is `underhive gang raid`, `outland bandit raid` or `riot`, and `<n>` is 3 for small or 4 for large.
- The new `Balance` constants are listed in a table in `threats.md`.

**Behaviour to specify**
- `food_riots` and `equipment_malfunction` no longer exist: no ids, texts or effects. The remaining list, in draw order, is `asteroid_mining`, `merchant_convoy`, `heretic_cell`, chosen with `randi_range(0, 2)`. The 10% daily chance, texts, amounts and log lines of the three do not change.
- No event now takes from a stockpile. Remove the rule and tests about refused losses, and the open questions that only concerned them. An unknown id, including a retired one, does nothing.
- `resources.md`: R7 and its check no longer say that `Balance` holds exactly eleven constants. The eleven stay as the Stage B table, with a pointer to `threats.md` for the rest. Correct any text that relies on a retired event. No rule for income, the meal or famine changes.
- In all three files, work out again every seeded value from a test that runs whole days. Where a seed now forms a threat that gets in the way of what the test checks, choose another seed or set the state up so that the test still checks the same thing, and say so.

## Scope
Only `hub/specs/random-events.md`, `hub/specs/resources.md` and `hub/specs/imperial-tribute.md`. If another spec contradicts them, name the place in the report and leave it alone.

## Done when
- `random-events.md` names the retired events only where it describes them as replaced, and cites `hub/decisions.md` for it.
- Its event table, draw table, edge cases and tests all describe three events. There are exact seeded values for each event through `apply`, `choose` and `check`, for the amount range, for the threshold, for the odds over 1,000 seeds, and for whole days.
- A test checks that the two retired ids do nothing, write nothing and make no draw.
- The report lists every whole-day test in the three files and says whether its values changed.
- Every seeded value was obtained by running throwaway code in Godot 4.8 that is not committed, with the threat step in its place. The report says how, and names any value that could not be run.
- The specs list, by file and method, the existing tests in `tests/` that these changes break.
- Rules in `resources.md` and `imperial-tribute.md` are unchanged, apart from the R7 wording above.
- Only the files in scope are changed. The checks in the top-level README pass, with their output in the report.
