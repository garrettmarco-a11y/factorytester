# Order 57: The 200-game balance check: famine when idle, a long game with simple play

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/daily-tick.md ("The 200-game check": "One game", T24, T25 and "How the seeds were chosen")

## Goal
A headless test plays 200 seeded games with nobody assigned and 200 with the simple policy, and shows that the balance numbers give the game the owner asked for. This is an acceptance line of Stage B in `hub/roadmap.md`. The simulation it measures is already merged, so this order adds a test and changes no game code.

**Build** `tests/test_balance.gd`
- Play one game exactly as "One game" says: a new generator for each game, seeded once before `GameState.new(rng)`. The last day is `day` when `is_game_over()` becomes `true`.
- A game that reaches Day 1000 fails the test, and the message names the seed.
- The policy ranks the three subordinates once, by the average of their Logistics dice, with ties in list order. Before each tick it assigns whoever is free, in rank order. Rank 3 goes to `harvest` when Biologics are below 6 x `population.food_needed()`, and to `quota` otherwise. Every assignment must return `true`.
- T24: seeds 201 to 400 for both runs. The median is the average of the 100th and 101st last days in sorted order.
- T25: the exact last days for seeds 201 to 210, both runs.

If T24 or T25 fails, look for the fault in the test's policy first. Do not change `scripts/`, `Balance`, the seeds, the limits or the expected days to make it pass. If the fault is not in the test, report the measured numbers.

Another code order runs at the same time and changes the status panel, `scripts/main.gd` and their tests. Do not touch those files.

## Scope
Only this file, with the `.uid` file Godot makes for it:
- `tests/test_balance.gd` (new)

## Done when
- T24 asserts that all 200 idle games end with `FAMINE` and a median last day from 13 to 18. For the policy it asserts a lowest last day of 40 or more and a median above 80.
- T24 does not assert the rows marked "Measured" in the spec.
- A T24 failure message gives the run, its lowest, median and highest last day, and the seed of the lowest.
- T25 checks all 20 last days in its table.
- The report gives, for both runs, the lowest, median and highest last day and how the games ended, next to the spec's measured values. It also gives the time the new tests take.
- The report shows that the test can fail: with a throwaway change that is not committed, for example a policy that never assigns rank 2, at least one of T24 and T25 fails.
- The test loads no scene and uses no random function other than the generator given to each `GameState`.
- A comment in the test says that seeds 201 to 400 are the block chosen in the spec, and that about 1 game in 220 over 2000 seeds ends before Day 40.
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner counts a test that stops on a script error as passed, so search for both and say so in the report.
