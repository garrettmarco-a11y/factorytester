# Order 67: Threat numbers, the Threat class and injury, as classes the day does not use yet, and the Subordinates tab that shows an injury

- Type: code
- Maker: builder-1

- Type: code
- Specs: hub/specs/threats.md ("Class shape", "The balance numbers", H2), hub/specs/subordinates.md (S2, S8), hub/specs/main-screen.md (M7; part C2 under "Stage C changes")

## Goal
The twenty Stage C numbers, the `Threat` class with its forming check, and a subordinate's injury and recovery exist in `scripts/sim/` and are tested on their own. The Subordinates tab shows an injury. A later order makes `GameState` use them, so no threat forms and nobody is injured in play when this order is done, and the game plays exactly as before.

Another code order runs at the same time. It changes `game_state.gd`, `sim_task.gd`, the Tasks tab and their tests. Do not touch those files, even where a spec says that `GameState` holds a `Threat`.

**Build**
- `scripts/sim/balance.gd`: add exactly the twenty constants in the table in `threats.md`, with a comment for each. The eleven present ones do not change. Correct the comment at the top, which speaks only of Stage B.
- `scripts/sim/threat.gd` (new): `class_name Threat`, extends `RefCounted`, with the members under "Class shape". `form` follows H2: the draws in that order, every comparison "below", and no draw after a failed first one. It writes no log line and adds no task.
- `scripts/sim/subordinate.gd`: `injured_days`, the read-only `is_injured`, `injure()` and `recover_one_day()` (S2 and S8). The constructor and the draws of `generate_starting` do not change. `injure()` does not clear `current_task`.
- `scripts/ui/subordinates_tab.gd`: the first line of an entry shows `<name> (Injured: <n> <unit>)` while `injured_days` is above 0, in place of a current task (M7).

**Left for the later order, because it needs whole days**
- `GameState.threat`, the threat step, its log lines, and the daily call of `recover_one_day()`.
- The refusal to assign an injured subordinate.
- T4 to T21 of `threats.md`, and T16 to T18 of `subordinates.md`.

The specs already hold every expected value. If a value disagrees, look for the fault in the code or the test first. Do not change an expected value to make a test pass; report the disagreement.

## Scope
Only these files, with the `.uid` files Godot makes for the new ones:
- `scripts/sim/balance.gd`
- `scripts/sim/threat.gd` (new)
- `scripts/sim/subordinate.gd`
- `scripts/ui/subordinates_tab.gd`
- `tests/test_threats.gd` (new)
- `tests/test_subordinate.gd`
- `tests/test_subordinates_tab.gd`

## Done when
- `Balance` holds the eleven Stage B constants unchanged and the twenty in `threats.md`, with those names and values, and nothing else.
- `tests/test_threats.gd` covers T1, T2 and T3 of `threats.md`: every row of both T2 tables, with the "Next" value where one is given, and the exact counts of T3 over seeds 1 to 10000, fed and hungry.
- `tests/test_subordinate.gd` covers T11 to T15 of `subordinates.md` with every step. T1 to T9 still pass with their values unchanged.
- `tests/test_subordinates_tab.gd` covers T47 of `main-screen.md`: all four rows on one tab, the case where a test sets both an injury and a task, and that a refresh does not change `injured_days`. The other tests of the tab pass unchanged.
- By reading: no script in `scripts/` other than `balance.gd` repeats one of the twenty numbers with that meaning, in code or in a comment. `threat.gd`, `subordinate.gd` and `subordinates_tab.gd` use no random function except on the generator passed in.
- The report gives the time that T3 takes.
- No file outside the scope is changed, and no existing test in another file changes its result.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner counts a test that stops on a script error as passed, so search for both and say so in the report.
