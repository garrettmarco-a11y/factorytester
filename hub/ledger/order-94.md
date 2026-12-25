# Order 94: Imperial tribute tests for Stage D: delays and holds over whole days, and the alert after a delay

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/imperial-tribute.md (R3 to R5, R7, R9 to R12, "Whole-tick tests", "Calls in whole days", T21 to T28)

## Goal
`tests/test_imperial_tribute.gd` covers the Stage D tests of `imperial-tribute.md` that call favours in between whole days. The calls are now built (order 86); this order adds only tests.

**Build, in `tests/test_imperial_tribute.gd`**
- T21, a delayed tribute is paid on its new day.
- T22, the low Materials alert after a delay.
- T23, a held payment and the ones after it.
- T24 and T25, hold and delay together, and each twice in a row.
- T26, a delayed or held tribute missed.
- T27, `Court the Noble Houses` arrives once.
- T28, starving with a delayed and held tribute due.
- The comment at the top of the file, which lists the tests it holds.

Use the setup and the seeds under "Whole-tick tests" and "Calls in whole days", and the helpers already in the file where they fit. The spec already holds every expected value. If a value disagrees, look for the fault in the test first. Do not change an expected value or a seed to make a test pass, and do not change the simulation; report the disagreement with the values you got.

## Scope
Only `tests/test_imperial_tribute.gd`.

## Done when
- The file has a test for each of T21 to T28, with every row and every log line given in the spec, and for every seed the spec asks for.
- T22 checks on which days `is_low_materials_alert` is `true` for every row of its table, so that an alert that is missing after a delay, or given on an extra day, makes it fail.
- Every existing test in the file passes with its expected values unchanged. The comment at the top says T1 to T6 and T8 to T28.
- The report shows that the new tests can fail: with a throwaway change to the simulation that is not committed, leaving `is_held` set after a payment makes T23 fail.
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner can count a test that stops on a script error as passed, so search for both and say so in the report.
