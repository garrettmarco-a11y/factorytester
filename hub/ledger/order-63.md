# Order 63: Revise the subordinates spec: injury

- Type: spec
- Maker: analyst-1

- Type: spec
- Spec: hub/specs/subordinates.md

## Goal
`hub/specs/subordinates.md` states how a subordinate is injured and recovers, so that a builder can write it from the spec. The authority is "Stage C" in `hub/decisions.md` ("Injury is temporary") and `hub/roadmap.md`.

Five other spec orders run at the same time, on `threats.md` (new), `random-events.md` (with `resources.md` and `imperial-tribute.md`), `tasks.md`, `daily-tick.md` and `main-screen.md`. All six rely on the shared block below. Use it exactly.

**Shared by all six orders, as far as needed here**
- `Subordinate.injured_days: int`, 0 for uninjured. `Balance.INJURY_DAYS` is 3.
- Order of a day: (1) day goes up, tribute countdown and every `injured_days` above 0 go down by 1; (2) task work; (3) income; (4) the meal; (5) the threat step, where a riot may injure someone; (6) tribute; (7) random event. A famine or a failed tribute ends the day at once.
- `threats.md` owns when a riot injures someone, who is chosen and the log line `Day <day>: The riot injured <name>, who cannot be assigned for 3 days.`
- `tasks.md` owns the refusal to assign an injured subordinate, and what happens to the task they leave.

**Behaviour to specify**
- The new field, 0 in a new game. Generation makes no new draws, so the starting three are the same for every seed.
- A read-only `is_injured: bool`, `true` when `injured_days` is above 0.
- `injure() -> void` sets `injured_days` to `Balance.INJURY_DAYS`. `recover_one_day() -> void` takes 1 off when it is above 0 and does nothing at 0. Neither makes a draw or writes to a log. Taking the subordinate off their task is done by `GameState`, because the task holds their id too.
- The timeline, day by day: someone injured on Day 10 shows 3 days, then 2 after Day 11, 1 after Day 12 and 0 after Day 13. They miss the work of Days 11, 12 and 13, can be assigned once Day 13 is over, and work again on Day 14.
- Recovery writes no log line, and there is no lasting harm: pools, need and the need bonus do not change.
- An injured subordinate is never on a task. They are not chosen for a second injury while injured.

## Scope
Only `hub/specs/subordinates.md`. If another spec contradicts it, name the place in the report and leave it alone.

## Done when
- The field table, a new rule for injury, the edge cases and "What the player sees" cover the behaviour above and cite `hub/decisions.md`.
- Tests with exact values cover: a new subordinate; `injure()`; each step of recovery and one more call at 0; an injury in each of two different subordinates that overlap in time; pools and need unchanged by injury and recovery; and the Day 10 to Day 14 timeline through whole days, with the setup stated.
- T1 to T10 keep their values. The report confirms that the seeded values of T4 and T5 were run again in Godot 4.8 and still hold.
- Any new seeded value was obtained by running throwaway code in Godot 4.8 that is not committed, and the report says how.
- The spec lists any existing test method these changes break, or says that there are none.
- "Open questions" lists the choices the owner has not made, each with its default: no log line on recovery, and the day on which the count goes down.
- Only the file in scope is changed. The checks in the top-level README pass, with their output in the report.
