# Order 70: The threat step: threats form, count down, strike and riot within the day, injured subordinates are refused, and two random events are retired

- Type: code
- Maker: builder-1

- Type: code
- Specs: hub/specs/threats.md (all), hub/specs/daily-tick.md (G1 to G8, the draw table, the scenarios, the balance check, "Existing tests that must change"), hub/specs/tasks.md (K7 check 2, K8, K9), hub/specs/subordinates.md (S8), hub/specs/random-events.md (all). For test values only: hub/specs/main-screen.md, hub/specs/imperial-tribute.md, hub/specs/resources.md

## Goal
The Stage C day runs in the simulation. Threats form, are announced, count down, are averted or strike. Riots last until put down. Injured subordinates cannot be assigned. The `food_riots` and `equipment_malfunction` events no longer occur.

Already merged, to be used and not rebuilt: `Threat` with `form`, the twenty constants in `Balance`, `Subordinate.injure()` and `recover_one_day()`, `SimTask.is_response`, moving a busy subordinate to the response task, and `GameState.frozen_days` with its daily decrease and the skipping of paying tasks.

The threat step and the shorter event list are in one order on purpose: the values in the specs hold only when both are in.

**Build**
- `scripts/sim/game_state.gd`:
  - `threat: Threat`, `null` in a new game.
  - The order of the day in G4 of `daily-tick.md`. Every `injured_days` above 0 goes down by 1 in step 2, before task work. The threat step comes after the meal and before tribute. A famine still ends the day before the threat step.
  - The threat step, H1 to H8 of `threats.md`, with the draws in the order of its draw table and no others.
  - Finishing the response task: the averted or put-down line straight after the completed line, then `threat` becomes `null` (K8, step 5.5).
  - A strike by a raid removes the response task and frees everyone on it. An injury takes the subordinate off their task.
  - K7, check 2: an injured subordinate is refused every task.
  - The log lines of H9, word for word, with `1 day` for one.
- `scripts/sim/threat.gd`: may gain small read-only helpers, such as the words for its size and kind. The members and draws it has do not change.
- `scripts/sim/random_events.gd`: the three remaining events, in the order in `random-events.md`. Remove the ids, texts and effects of the two retired ones.
- Correct any comment these changes make untrue.

**Update the tests that break.** The specs hold the new values:

| File | What changes | Values in |
|---|---|---|
| `tests/test_threats.gd` | Gains T4 to T21 | `threats.md` |
| `tests/test_random_events.gd` | T1 to T7 as revised | `random-events.md` |
| `tests/test_daily_tick.gd` | T1 to T23 as revised, scenarios A, B and C recorded again, and the helpers listed there | `daily-tick.md` |
| `tests/test_balance.gd` | T24 and T25: three runs, seeds 1 to 200 and 1 to 10 | `daily-tick.md` |
| `tests/test_tasks.gd` | The four methods under "Existing tests that break". `_response_state` becomes the spec's "Response setup", where a real threat forms. T41 replaces `test_a_finished_response_task` | `tasks.md` |
| `tests/test_imperial_tribute.gd` | `test_t14_judged_when_the_tick_is_complete` | `imperial-tribute.md`, T14 |
| `tests/test_population.gd` | `test_t18_whole_days` | `resources.md`, T18 |
| `tests/test_main_screen.gd` | Only the 15 methods listed under "Existing test methods that break when the simulation changes" | `main-screen.md` |

T40, T43 to T47 and T49 to T51 of `tasks.md` keep their expected values with the real setup.

The specs' lists of breaking tests came from a throwaway build made before orders 67 and 68. If another test breaks, find out why. If its spec gives a new value, use that. If not, report the test with the value you got and the reason it changed.

If a value disagrees with a spec, look for the fault in the code or the test first. Do not change an expected value, a seed or a balance number to make a test pass; report the disagreement.

**Left for a later order. Do not build these**
- Anything in `scripts/ui/`, `scripts/main.gd` or `scenes/`: the threat and freeze lines, and the message for an injured subordinate. Until then an injured subordinate gets the ordinary refusal message, and that is expected.
- In `tests/test_main_screen.gd`: T49 to T54, and any check of `%ThreatLabel` or `%FreezeLabel`, which do not exist yet.
- T26 to T29 of `daily-tick.md` (T29 is scenario D), T39, T42, T48 and T52 to T54 of `tasks.md`, and T16 to T18 of `subordinates.md`.

## Scope
Only these files:
- `scripts/sim/game_state.gd`
- `scripts/sim/threat.gd`
- `scripts/sim/random_events.gd`
- `tests/test_threats.gd`
- `tests/test_random_events.gd`
- `tests/test_daily_tick.gd`
- `tests/test_balance.gd`
- `tests/test_tasks.gd`
- `tests/test_imperial_tribute.gd`
- `tests/test_population.gd`
- `tests/test_main_screen.gd`

## Done when
- `tests/test_threats.gd` covers T1 to T21 of `threats.md`, with every row, whole log and "Next" value given there.
- `tests/test_random_events.gd` covers T1 to T7 of `random-events.md`. No script in `scripts/` contains `food_riots` or `equipment_malfunction`.
- `tests/test_daily_tick.gd` covers T1 to T23 of `daily-tick.md`. Scenarios A, B and C compare every column of their state tables, threat, frozen and injured included, and end with the whole log and `rng.state`.
- `tests/test_balance.gd` plays the three runs of T24 over seeds 1 to 200 and meets every line: nobody assigned, a median from 13 to 18; threats ignored, a median from 25 to 60 and more than 100 famines; threats answered, a median above 80 and at least 70% of threats averted. T25 matches all thirty last days. The report gives the measured medians, the famines, the share averted and the time taken.
- The other tests in the table above pass with the values in their specs. The five prototype tests keep their names.
- By reading: every draw uses the generator held by `GameState`. No balance number is written out in `scripts/sim/` outside `balance.gd`, in code or in a comment. `scripts/sim/balance.gd` is unchanged.
- By reading or by a throwaway test: after any tick, `tasks` holds exactly one response task if `threat` is set and none if it is `null`, and nobody's `current_task` names a response task that is gone.
- The report lists every existing test method whose expected values or seed changed, with the spec section that gives the new ones, and any disagreement found.
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner counts a test that stops on a script error as passed, so search for both and say so in the report.
