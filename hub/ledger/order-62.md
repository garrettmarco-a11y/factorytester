# Order 62: Revise the tasks spec: response tasks, moving a busy subordinate, and the work freeze

- Type: spec
- Maker: analyst-1

- Type: spec
- Spec: hub/specs/tasks.md

## Goal
`hub/specs/tasks.md` states the Stage C rules for tasks, so that a builder can change `scripts/sim/` and its tests from it. The authority is "Stage C" in `hub/decisions.md` and `hub/roadmap.md`.

Five other spec orders run at the same time, on `threats.md` (new), `random-events.md` (with `resources.md` and `imperial-tribute.md`), `subordinates.md`, `daily-tick.md` and `main-screen.md`. All six rely on the shared block below. Use it exactly.

**Shared by all six orders**
- `Threat` (`scripts/sim/threat.gd`): `enum Kind { GANG_RAID, BANDIT_RAID, RIOT }`, `kind`, `is_large`, `days_left`, `riot_days`. `GameState.threat` holds it, or `null`.
- `GameState.frozen_days: int` (0 for none). `Subordinate.injured_days: int` (0 for uninjured).
- `SimTask.is_response: bool` (default `false`). The response task has the id `response`, is a Security task, is added at the end of `tasks`, takes any number of workers, pays nothing, and is never added to `completed_tasks`. Its names are `Stop the Gang Raid`, `Stop the Bandit Raid` and `Put Down the Riot`. It needs `Balance.RESPONSE_PROGRESS_SMALL` (12) or `Balance.RESPONSE_PROGRESS_LARGE` (24).
- Order of a day: (1) day goes up, tribute countdown and every `injured_days` above 0 go down by 1; (2) task work, including the response task, then finished tasks are removed, then `frozen_days` above 0 goes down by 1; (3) income; (4) the meal; (5) the threat step, where threats form, strike and riot; (6) tribute; (7) random event.
- Finishing the response task writes the ordinary `Day <day>: Task '<name>' completed!` line, then a second line owned by `threats.md`: `Day <day>: The <size> <threat> was averted.`, or for a riot that had broken out, `Day <day>: The <size> riot was put down after <n> days.` (`1 day` for one). It sets `GameState.threat` to `null`.

**Behaviour to specify**
- **Creation and removal.** The threat step adds the response task when a threat forms. It leaves `tasks` when it is finished or when a raid strikes; either way everyone on it is freed. Write a short description for each of the three. Say how `is_response` is set, without changing the order or defaults of the present `add_task` arguments.
- **Work.** Workers on the response task roll their Security dice in the order they were assigned and share its progress, exactly as on a paying task, and workers after the finishing roll make no roll.
- **Assigning.** An injured subordinate is refused for every task. The response task accepts any number of subordinates.
- **Moving.** Assigning a busy, uninjured subordinate to the response task takes them off their present task and puts them on it, and returns `true`. The task they left keeps its progress and its other workers. A busy subordinate is still refused for any other task, including one who is on the response task. There is still no function that only unassigns.
  Reason: Stage C asks for at least 70% of threats averted when the best Security subordinate works the response task whenever one exists. In the planner's rough Python model, waiting for that subordinate to become free averted about 57%, and moving them at once about 80%. List this as an open question with this default.
- **Freeze.** While `frozen_days` is above 0 at task work, paying tasks are skipped: no rolls, no draws, no log lines, and their workers stay on them. The audit, which does not pay, and the response task still advance.
- **Injury.** `threats.md` decides who is injured. Here, say what happens to a task that loses a worker that way: progress and the other workers stay, and with nobody left it waits without a log line.

## Scope
Only `hub/specs/tasks.md`. If another spec contradicts it, name the place in the report and leave it alone.

## Done when
- K1 to K10, the edge cases and "What the player sees" describe the rules above with the shared names. Nothing still says that there are only two kinds of task, that a busy subordinate is always refused, or that a subordinate leaves a task only when it finishes, except where old behaviour is described as replaced.
- The checks in K7 are listed again in the order they are made, with the injured check in its place.
- Each changed rule cites `hub/decisions.md` or the roadmap.
- Tests with exact steps and values cover: one, two and three workers on a response task; a finishing roll with a worker still to come; moving someone from a paying task with another worker on it, from a paying task they held alone, and from the audit; a refused move from the response task to a paying task; repeating an assignment to the response task; an injured subordinate refused for all three kinds of task; a frozen day with all three kinds of task worked, with the draws made; the day after a freeze; and the finished response task missing from both `tasks` and `completed_tasks`.
- The five prototype tests keep their names and their meaning.
- Whole-day seeded tests in this file have values that include the threat step, or a setup that keeps a threat from getting in the way. When no threat exists, that step draws `randf()` against 0.08, or 0.24 on a hungry day.
- Every seeded value was obtained by running throwaway code in Godot 4.8 that is not committed. The report says how, and names any value that could not be run.
- The spec lists, by file and method, the existing tests its changes break.
- "Open questions" lists the choices the owner has not made, each with its default.
- Only the file in scope is changed. The checks in the top-level README pass, with their output in the report.
