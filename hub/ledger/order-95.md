# Order 95: Tasks tab tests for Stage D: tasks that arrive, and a garrison call that ends the threat

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/main-screen.md (M8, M9 except the messages, part D2 under "Stage D changes", T58, T59)

## Goal
Tests hold the Tasks tab to what the spec says about the three later tasks. They show up at the end of the list and in the task box without disturbing what the player chose, and a response task that a favour finishes goes away at once, with no tick. The spec expects the tab to do this already, so only tests change.

**Build, in `tests/test_tasks_tab.gd`**
- T58, tasks that arrive, with every step on one tab and in the order given.
- T59, a garrison call that ends the threat.
- The comment at the top of the file, which lists the tests it holds.

The spec already holds every expected value. If a value disagrees, look for the fault in the test first. Do not change an expected value or a seed to make a test pass. If the tab itself is wrong, do not change it; report the fault with the values you got.

Another order running at the same time changes the status panel and the main screen. Do not touch `scripts/main.gd`, `scenes/main.tscn` or the status panel files.

## Scope
Only `tests/test_tasks_tab.gd`.

## Done when
- The file covers T58: after each step the number of entries, the whole text of the new entry, and the number of choices, `selected` and `text` of the task box. After each of the first three steps Assign sends `illyana` and `harvest`. The first three entries stay those of T17, and no new entry has a `Pays:` line.
- The file covers T59: the list and both boxes before the call and after it, that `call_in_garrison()` returns `true`, that no tick is made between the call and the refresh, and that Assign still sends `korrath` and `response`.
- Every existing test in the file passes unchanged.
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner can count a test that stops on a script error as passed, so search for both and say so in the report.
