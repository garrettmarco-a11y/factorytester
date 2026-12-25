# Order 91: Daily tick tests for Stage D: T30 to T35, Scenario E, and the new columns in the recorded scenarios

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/daily-tick.md (G1, G4, G5, G8, "Informants, favours and arrivals within the day", "The recorded scenarios", "Existing tests that must change")

## Goal
`tests/test_daily_tick.gd` covers everything `daily-tick.md` asks of it for Stage D. The rules are already built (orders 84 and 86); this order adds only tests.

**Build, in `tests/test_daily_tick.gd`**
- T30 to T34, with every column, whole log and Next value given in the spec.
- T35, Scenario E: the draws table, the state table, the three calls with the values straight after each, and the whole log, as constants copied from the spec. The generator is checked first, as "What the builder writes" says, with its own failure message.
- The seven new columns of the state tables of Scenarios A to D: `informants`, `garrison`, `nobles` (with what it needs), informant days, favours, and delayed and held as one. The draws, seeds, assignments and columns that are there already do not change.
- The additions to the methods marked "no" in the table under "Existing tests that must change": T1, T6, T8 and T17.
- The helper changes listed there: `_check_new_game`, `_snapshot`, `_check_ticks`, `_check_push`, `_check_d_workers` and `_play_t8`. Some of this may have been done in order 86; add only what is missing.
- The comment at the top of the file becomes T1 to T23 and T26 to T35.

The spec already holds every expected value. If a value disagrees, look for the fault in the test first. Do not change an expected value or a seed to make a test pass, and do not change the simulation; report the disagreement with the values you got.

## Scope
Only `tests/test_daily_tick.gd`.

## Done when
- The file has tests for T30 to T35 with everything the spec gives for them. In T34 both causes are played, and the six methods are asked again after each of the ten further ticks.
- For Scenarios A to E every column of the spec's state tables is compared after every tick, and a failure names the tick and the column.
- Every call in Scenario E returns `true` and leaves `rng.state` as it was. At the end of each scenario `rng.state` equals that of the generator that made the draws by hand.
- T1, T6, T8 and T17 check what the spec's table says they gain, and `_snapshot` includes the new fields and each task's `required_progress`.
- No value that a test expected before has changed. The report says so and lists the methods and helpers that were changed.
- The report shows that the new tests can fail: with throwaway changes to the simulation that are not committed, moving the informant countdown after task work and adding `nobles` at the end of the day each make T30 fail.
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner can count a test that stops on a script error as passed, so search for both and say so in the report.
