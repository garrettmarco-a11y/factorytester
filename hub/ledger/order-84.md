# Order 84: Stage D numbers and classes, and what finishing a granting task gives: informants, banked favours and the full bank

- Type: code
- Maker: builder-1

- Type: code
- Specs: hub/specs/favours.md ("Names", F3 to F5, F9), hub/specs/tasks.md (K1 to K3, K7 to K10), hub/specs/threats.md ("Class shape", H2), hub/specs/imperial-tribute.md ("Class shape", R1, R4, R5, R7, R10 to R12)

## Goal
The simulation knows the nine Stage D numbers, granting tasks, the informant count, the two banks of favours, the longer warning, and a tribute that can be delayed or held. Nothing in the game adds a granting task or calls a favour in yet: a later order does both. So a new game plays exactly as before when this order is done, and no existing test should break.

A spec order runs at the same time. It removes a field called `alert_passed` from `favours.md` and `daily-tick.md`. **Do not build `alert_passed`.** Where a spec still names it, follow `imperial-tribute.md`, which says that there is no such field.

**Build**
- `scripts/sim/balance.gd`: add exactly the nine constants in the table in `favours.md`, with a comment for each. The present ones do not change. Correct the comment at the top.
- `scripts/sim/sim_task.gd`: `enum Grant { NONE, INFORMANTS, SOLDIERS_FAVOUR, NOBLES_FAVOUR }` and `grant`, set by a new tenth and last constructor argument that defaults to `NONE` (K1, K3). A granting task is not paying.
- `scripts/sim/threat.gd`: the third parameter of `form`, `informants_active: bool = false` (H2). The draws do not change.
- `scripts/sim/imperial_tribute.gd`: `is_delayed`, `is_held`, `delay()` and `hold()` (R11, R12). A payment does not raise the amount while `is_held` is `true`, and then clears both fields (R4). A miss changes neither (R5). `is_low_materials_alert` stays as it is. Replace the comments that are no longer true.
- `scripts/sim/game_state.gd`:
  - `informant_days`, `soldiers_favours` and `nobles_favours`, all 0 in a new game.
  - `add_task` gains the same new last argument. `has_task(id: String) -> bool` looks only at `tasks`.
  - `informant_days` above 0 goes down by 1 at the start of the day, before task work.
  - Assigning (K7): a granting task takes any number of workers. The full-bank check, number 5, has its place in that order and refuses everyone, also someone already on the task.
  - Task work (K8): a granting task goes on during a work freeze. Finishing one frees everyone on it, sets its progress to 0, gives what it grants and logs its one completed line (K9). The nobles' task then needs `NOBLES_PROGRESS_GROWTH` more.
  - The threat step passes `informant_days > 0` to `Threat.form`.
- The numbers in the log lines come from `Balance`, with `1 day` for one.
- Correct any other comment these changes make untrue.

**Left for the later order. Do not build these**
- The arrival of `informants`, `garrison` and `nobles`, and the `NEW TASK` lines.
- The three `call_in_` methods and their `can_` methods.
- Anything in `scripts/ui/`, `scripts/main.gd` or `scenes/`.
- Every test in the specs that needs an arrival or a call and is not listed below.

The specs already hold every expected value. If a value disagrees, look for the fault in the code or the test first. Do not change an expected value or a seed to make a test pass; report the disagreement.

## Scope
Only these files, with the `.uid` file Godot makes for the new one:
- `scripts/sim/balance.gd`
- `scripts/sim/sim_task.gd`
- `scripts/sim/threat.gd`
- `scripts/sim/imperial_tribute.gd`
- `scripts/sim/game_state.gd`
- `tests/test_favours.gd` (new)
- `tests/test_sim_task.gd`
- `tests/test_tasks.gd`
- `tests/test_threats.gd`
- `tests/test_imperial_tribute.gd`

## Done when
- `Balance` holds its thirty-one present constants unchanged and the nine new ones, with the names and values in `favours.md`, and nothing else.
- `tests/test_favours.gd` covers T1, T10 to T13, T16 to T18 and T20 of `favours.md`, with every row, whole log and Next value given there. It also checks that in a new game the three new `GameState` fields are 0, `is_delayed` and `is_held` are `false`, every starting task has `grant` `NONE`, and `has_task` is `true` for `quota` and `false` for `informants`, `garrison`, `nobles` and `""`. That is T2 without the calls.
- `tests/test_tasks.gd` covers the additions to T1 and T3 of `tasks.md`, and T56 to T61 and T64 with every row.
- `tests/test_sim_task.gd` checks the default of `grant` and that the constructor sets it.
- `tests/test_threats.gd` covers T22 of `threats.md`, every row.
- `tests/test_imperial_tribute.gd` covers T17 to T20 of `imperial-tribute.md`, and T1 with the two new fields and `TRIBUTE_DELAY_DAYS`.
- Every existing test passes with its expected values unchanged, including the recorded scenarios in `tests/test_daily_tick.gd` and the runs in `tests/test_balance.gd`. The five prototype tests keep their names.
- By reading: no script in `scripts/` other than `balance.gd` repeats one of the nine numbers with its meaning, in code or in a comment. `SimTask`, `Threat` and `ImperialTribute` do not refer to `GameState`. Nothing in `scripts/` adds a granting task, or calls `delay()` or `hold()`. The name `alert_passed` appears nowhere in `scripts/` or `tests/`.
- No file outside the scope is changed.
- The checks in the top-level README pass, with their output in the report. The test output has no `FAIL` and no `SCRIPT ERROR`: the runner counts a test that stops on a script error as passed, so search for both and say so in the report.
