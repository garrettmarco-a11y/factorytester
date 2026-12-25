# Order 83: Correct the Stage D specs: the low Materials alert is given again after a delay, and `alert_passed` is gone

- Type: spec
- Maker: analyst-1

- Type: spec
- Specs: hub/specs/favours.md, hub/specs/daily-tick.md, hub/specs/main-screen.md, hub/specs/imperial-tribute.md

## Goal
All four specs say the same thing about the low Materials alert after a delay. The authority is `hub/decisions.md`, Stage D, "The low Materials alert is given again after a delay", and the roadmap line "After a tribute is delayed". The rule is already written out correctly in `imperial-tribute.md` (R10 to R12) and in `main-screen.md` (M14, T65).

`ImperialTribute` gains two fields in Stage D, `is_delayed` and `is_held`, and two methods, `delay()` and `hold()`. There is no `alert_passed`. `favours.md` and `daily-tick.md` were written before that was settled and still use it.

A code order runs at the same time and builds the two fields and two methods as `imperial-tribute.md` has them. Do not change those names or that behaviour.

**Correct in `favours.md`**
- "Names", ImperialTribute: two new fields, not three. Point to `imperial-tribute.md` for `delay()` and `hold()`.
- F7: remove the step that sets `alert_passed`. The call takes the favour, calls `tribute.delay()` and logs its line. Say that the alert is judged again when the countdown reaches 3 after the delay, and point to R10.
- F8: the call uses `tribute.hold()`.
- The edge cases for a delay on the last day, with 4 or more days left, and with exactly 3 days left.
- The "Refused" convention, which counts six fields of `tribute`. There are five.
- Every test that names `alert_passed`: T2, T19, T29, T30, T32 and T33. T31 gets new expected answers, because the alert now comes again after a delay at 3 days or fewer.
- Open question 11 is settled by the owner. So are open question 4 (favours do not expire) and open question 1 (a freeze does not stop Intelligence tasks). Remove all three from the open list, and cite the decision where a rule calls one of them a default. Keep every reference to an open question pointing at the right one.

**Correct in the others**
- `daily-tick.md`: G1 and its notes, T1, T34 (which also counts six fields), the note on the state tables, and open question 3. Check any other place that counts the fields of `tribute`.
- `main-screen.md`: only the sentence in M1 that says the screen never reads `tribute.alert_passed`.
- `imperial-tribute.md`: only the paragraph "There is no `alert_passed`", which says that other specs may still name the field until they are corrected.

Change no other rule, number, seed or log.

## Scope
Only `hub/specs/favours.md`, `hub/specs/daily-tick.md`, `hub/specs/main-screen.md` and `hub/specs/imperial-tribute.md`.

## Done when
- No rule, field table, test or setup in `hub/specs/` uses `alert_passed`. It may be named only where `imperial-tribute.md` explains that the field was left out.
- F7 and its edge cases agree with R10 and R11 of `imperial-tribute.md` and with M14 and T65 of `main-screen.md`. The report compares the three for delays called in with 4, 3 and 1 days left.
- T31 of `favours.md` gives exact answers for 4, 3 and 1 days left, before the call, straight after it and while ticking on. It includes a case where Materials were enough the first time and short the second time.
- The changed values in T31, and T19, T29, T30, T32 and T33 without the field, were run in Godot 4.8 with throwaway code that is not committed. The report says how and confirms that no Next value, resource value or log line changed.
- Every reference to an open question in the four files still points at the right one.
- Only the files in scope are changed. The checks in the top-level README pass, with their output in the report.
