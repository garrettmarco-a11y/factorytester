# Order 65: Revise the main screen spec: the threat and its countdown, response tasks, and injured subordinates

- Type: spec
- Maker: analyst-1

- Type: spec
- Spec: hub/specs/main-screen.md

## Goal
`hub/specs/main-screen.md` states what the player sees and does in Stage C, so that builders can change the screen and its tests from it. The authority is "Stage C" in `hub/decisions.md` and `hub/roadmap.md`.

Five other spec orders run at the same time, on `threats.md` (new), `random-events.md` (with `resources.md` and `imperial-tribute.md`), `tasks.md`, `subordinates.md` and `daily-tick.md`. All six rely on the shared block below. Use it exactly.

**Shared by all six orders**
- `Threat` (`scripts/sim/threat.gd`, extends `RefCounted`): `enum Kind { GANG_RAID, BANDIT_RAID, RIOT }`, `kind`, `is_large: bool`, `days_left: int`, `riot_days: int` (0 until a riot breaks out, then 1 on that day). `GameState.threat` holds it, or `null`.
- `GameState.frozen_days: int` (0 for none). `Subordinate.injured_days: int` (0 for uninjured).
- `SimTask.is_response: bool` (default `false`). The response task has the id `response`, is a Security task, is added at the end of `tasks`, takes any number of workers, pays nothing, and is never added to `completed_tasks`. Its names are `Stop the Gang Raid`, `Stop the Bandit Raid` and `Put Down the Riot`. It needs 12 progress for a small threat and 24 for a large one.
- Order of a day: (1) day goes up, tribute countdown and every `injured_days` above 0 go down by 1; (2) task work, including the response task, then finished tasks are removed, then `frozen_days` above 0 goes down by 1; (3) income; (4) the meal; (5) the threat step; (6) tribute; (7) random event. A famine or a failed tribute still ends the day at once.

**Rules owned by the other specs, needed here for the seeded tests**
- With no threat, the threat step draws `randf()` below 0.08, or 0.24 when `population.hungry_days` is above 0. If it passes: `randf()` below 0.5 (0.75 when hungry) for a riot; for a raid only, `randf()` below 0.5 for the gang, otherwise bandits; `randf()` below 0.3 for large. A small threat starts with `days_left` 3, a large one with 4.
- With a threat, `days_left` goes down by 1, and at 0 it strikes. A raid takes 15 or 30, or what there is (Biologics for the gang, Materials for the bandits); then it and its task are gone, its workers are free, and no forming check is made that day. A riot breaks out with its first effect that day, then has one effect a day until its task is finished: one `randf()`, food below 0.5, freeze below 0.85, otherwise injury. Food destroyed is 6 or 10, plus 2 for each earlier riot day, or what there is. A freeze sets `frozen_days` to 1. An injury picks an uninjured subordinate with one `randi_range` in list order, takes them off their task and sets `injured_days` to 3.
- While `frozen_days` is above 0 at task work, paying tasks are skipped. The audit and the response task still advance.
- Assigning a busy subordinate to the response task moves them off their current task and returns `true`. Every other assignment of a busy subordinate is refused, and an injured one is always refused.
- Finishing the response task removes the threat and frees its workers. That day's threat step makes the ordinary forming check.
- Log lines, each starting `Day <day>: `. `<threat>` is `underhive gang raid`, `outland bandit raid` or `riot`: `THREAT: A <size> <threat> is forming. It strikes in <n> days.`; after the ordinary task completed line, `The <size> <threat> was averted.` or `The <size> riot was put down after <n> days.` (`1 day` for one); `The <size> <threat> struck and took <taken> <resource name>.`; `The <size> riot has broken out.` followed by the effect; `The riot destroyed <taken> Biologics.`; `The riot froze work. Paying tasks will not advance tomorrow.`; `The riot injured <name>, who cannot be assigned for 3 days.`
- Random events are now three, in this order: `asteroid_mining`, `merchant_convoy`, `heretic_cell`, chosen with `randi_range(0, 2)`.

**Behaviour to specify**
1. **Threat line** in the status panel, below the hunger line, with the `[!]` mark. Before the strike it shows kind, size and days until it strikes, with `1 day` for one. During a riot it shows the size and how many days the riot has lasted. With no threat it is empty but keeps its place, as the hunger line does.
2. **Freeze line.** While `frozen_days` is above 0, the panel says that paying tasks will not advance on the next day. Otherwise it is empty and keeps its place.
3. **Tasks tab.** The response task's entry, and what the list and the two boxes show after it goes away.
4. **Assigning.** The success message is unchanged, also when a busy subordinate is moved. When the refused subordinate is injured, the message says so and for how many days; every other refusal keeps the present text. The screen reads `injured_days` for the wording only. Whether the assignment is accepted is still the simulation's answer.
5. **Subordinates tab.** An injured subordinate is marked, with the days left, in the place where a current task would show. They stay among the choices in the box.
6. **Log.** Threat lines are shown as they are.
7. **No pop-up and no pause for a threat.** The roadmap asks only for the log and the screen. List this as an open question with this default.

Give exact texts and node names. Give no advice or forecast to the player.

## Scope
Only `hub/specs/main-screen.md`. If another spec contradicts it, name the place in the report and leave it alone.

## Done when
- The report says which rule and test cover each Stage C acceptance line that concerns the interface.
- Exact texts are given for every new or changed line and message, and tests compare them whole.
- Tests with exact steps and values cover: the status panel with no threat, with each kind and size, at 1 day left, and on riot days 1 and 2; the freeze line on and off; a threat that forms, seen in the panel, the task list and the log on the same tick; moving a busy subordinate to the response task, seen in both tabs; two workers on it; a threat averted; a raid that strikes; an injured subordinate in the Subordinates tab for 3, 2, 1 and 0 days; the refusal message for an injured subordinate and for a busy one; game over with a threat open; and New Game clearing all of it.
- Every existing test is checked against the new day, and its values, seed or setup revised where a threat or the new draws change it. No test or walkthrough step still relies on `food_riots` or `equipment_malfunction`.
- Values that depend on a seed were obtained by running throwaway code in Godot 4.8 that is not committed. The report says how, and names any that could not be run.
- The walkthrough for a person covers seeing a threat, answering it, ignoring one, and an injured subordinate. It says what to do if no threat has formed yet.
- "Parts that can be built separately" has a table of the Stage C changes: each part with its rules, files, the existing tests it breaks, and what must be merged first. Parts meant to be built side by side share no file.
- The screen still holds no rules, and M1's three calls stay the only ones that change the game.
- "Open questions" lists the choices the owner has not made, each with its default.
- Only the file in scope is changed. The checks in the top-level README pass, with their output in the report.
