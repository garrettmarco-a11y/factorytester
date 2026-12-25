# Order 92: Task tests for Stage D: arrivals, injury and moves on the new tasks, and favours that finish a response task

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/tasks.md (K1, K3, K4, K7, K8, K11, T55, T62, T63, T65 to T68)

## Goal
`tests/test_tasks.gd` covers the tests of `tasks.md` that had to wait until the three tasks could arrive and favours could be called in. Both are now built (order 86); this order adds only tests.

**Build, in `tests/test_tasks.gd`**
- T55, each task arrives.
- T62, a worker on a granting task is injured.
- T63, moved from a granting task to the response task.
- T65, a new task is worked from the next tick.
- T66 and T67, a favour finishes the response task, and one that does not.
- T68, no second arrival.
- The comment at the top of the file, which lists the tests it holds.

Use the setups the spec names, and the helpers already in the file where they fit. The spec already holds every expected value. If a value disagrees, look for the fault in the test first. Do not change an expected value or a seed to make a test pass, and do not change the simulation; report the disagreement with the values you got.

## Scope
Only `tests/test_tasks.gd`.

## Done when
- The file has a test for each of T55, T62, T63 and T65 to T68, with every row, whole log and Next value given in the spec.
- Every existing test in the file passes with its expected values unchanged, and the five prototype tests keep their names.
- T1 to T68 of `tasks.md` are now all in the file, apart from T22, which is checked by reading. The comment at the top says so.
- The report shows that the new tests can fail: with a throwaway change to the simulation that is not committed, letting a task arrive a second time makes T68 fail.
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner can count a test that stops on a script error as passed, so search for both and say so in the report.
