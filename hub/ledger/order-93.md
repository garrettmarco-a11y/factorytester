# Order 93: Threat tests for Stage D: longer warnings, where the garrison task arrives, and garrison calls

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/threats.md (H1 to H9, T23 to T31)

## Goal
`tests/test_threats.gd` covers the Stage D tests of `threats.md` that had to wait until the new tasks could arrive and the garrison could be called in. Both are now built (order 86); this order adds only tests.

**Build, in `tests/test_threats.gd`**
- T23 to T25, the countdown with informants, their last days, and the first and second threats.
- T26 and T27, where the arrival of `garrison` falls, and a threat averted and a new one formed on the same day with informants active.
- T28 to T30, the garrison averts a raid, puts down a riot, and falls short.
- T31, garrison calls over the 50 long games of T19, with the two totals the spec gives.
- The comment at the top of the file, which lists the tests it holds.

Use the setups the spec names, and the helpers already in the file where they fit. The spec already holds every expected value. If a value disagrees, look for the fault in the test first. Do not change an expected value or a seed to make a test pass, and do not change the simulation; report the disagreement with the values you got.

## Scope
Only `tests/test_threats.gd`.

## Done when
- The file has a test for each of T23 to T31, with every row, whole log and Next value given in the spec.
- T31 makes the checks of T19 on `tasks` after every tick and straight after every call, and compares the number of calls made and the number that ended the threat with the spec.
- Every existing test in the file passes with its expected values unchanged. The comment at the top says T1 to T31.
- The report shows that the new tests can fail: with a throwaway change to the simulation that is not committed, giving informants no effect on the warning makes at least one of T23 to T25 fail.
- The report says how long T31 takes.
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner can count a test that stops on a script error as passed, so search for both and say so in the report.
