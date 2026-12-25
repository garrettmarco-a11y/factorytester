# Order 90: The Stage D balance check: 200 games each for the informants and the nobles policies

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/daily-tick.md ("The balance check", T24, T25, and the table for `tests/test_balance.gd` under "Existing tests that must change")

## Goal
The Stage D acceptance line "Over 200 games with fixed seeds" is checked by tests. Two runs join the three of Stage C, on the same seeds 1 to 200: informants, and nobles. Only tests change.

**Build, in `tests/test_balance.gd`**
- Run 4, informants, and run 5, nobles, exactly as "One game" describes them. This includes the exception for rank 3, when its conditions are looked at, that answering a threat comes before the ordinary assignments, and that in the nobles run the hold is called in before anything else.
- Every assignment and every call that a policy makes must return `true`. If one does not, the test fails and names the run, the seed and the day.
- Two new T24 methods. Informants: at least 85% of threats averted, compared in whole numbers. Nobles: a median last day at least 30 days later than the median of "threats answered", which the test measures itself on the same seeds. Do not write the number 98 as the baseline.
- In both, every game must end before Day 1000.
- Failure messages give what the spec lists, with the median of the baseline for the nobles run.
- Two more rows in `LAST_DAYS` for T25.
- Correct the comments that these changes make untrue.

Do not change `Balance`, a policy, a limit or the seeds to make a run pass. If a run fails or a last day differs from T25, look for the fault in the policy code first. If the difference remains, report it with the measured values.

## Scope
Only `tests/test_balance.gd`.

## Done when
- `tests/test_balance.gd` checks T24 for all five runs and T25 for all five rows of ten seeds.
- The report gives the measured lowest, median and highest last day, the numbers of famines and missed tributes, and the threats formed and averted, for the informants and the nobles runs. It compares them with the measured rows in the spec's T24 tables and names any difference.
- The three Stage C methods keep their limits, and the three rows of T25 that were there before are unchanged and pass.
- By reading: the conditions for rank 3 use `has_task`, `informant_days` below 3 or `nobles_favours` below 2, and Biologics of at least 6 x `population.food_needed()`. The informants run calls in no favour. The nobles run calls in only holds, and only when `can_call_in_tribute_hold()` is `true`.
- The report says how long the whole test run takes before and after.
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner can count a test that stops on a script error as passed, so search for both and say so in the report.
