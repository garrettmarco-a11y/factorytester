# Order 60: Spec: threats (raids and riots that form, count down and strike)

- Type: spec
- Maker: analyst-1

- Type: spec
- Spec: hub/specs/threats.md (new)

## Goal
`hub/specs/threats.md` states the Stage C rules for raids and riots, so that a builder can write them and their tests from it. The authority is "Stage C" in `hub/decisions.md` and `hub/roadmap.md`. These are new rules, not ports.

Five other spec orders run at the same time, on `random-events.md` (with `resources.md` and `imperial-tribute.md`), `tasks.md`, `subordinates.md`, `daily-tick.md` and `main-screen.md`. All six rely on the shared block below. Use it exactly.

**Shared by all six orders**
- `Threat` (`scripts/sim/threat.gd`, extends `RefCounted`): `enum Kind { GANG_RAID, BANDIT_RAID, RIOT }`, `kind`, `is_large: bool`, `days_left: int`, `riot_days: int` (0 until a riot breaks out, then 1 on that day). Static `form(rng, hungry: bool) -> Threat` makes the daily check and returns `null` if nothing forms.
- `GameState.threat: Threat` (`null` for none), `GameState.frozen_days: int` (0 for none), `Subordinate.injured_days: int` (0 for uninjured).
- `SimTask.is_response: bool` (default `false`). The response task has the id `response`, is a Security task, is added at the end of `tasks`, takes any number of workers, pays nothing, and is never added to `completed_tasks`. Its names are `Stop the Gang Raid`, `Stop the Bandit Raid` and `Put Down the Riot`.
- New `Balance` constants: `THREAT_CHANCE` 0.08, `THREAT_CHANCE_HUNGRY` 0.24, `RIOT_SHARE` 0.5, `RIOT_SHARE_HUNGRY` 0.75, `GANG_SHARE` 0.5, `LARGE_SHARE` 0.3, `WARNING_DAYS_SMALL` 3, `WARNING_DAYS_LARGE` 4, `RESPONSE_PROGRESS_SMALL` 12, `RESPONSE_PROGRESS_LARGE` 24, `RAID_LOSS_SMALL` 15, `RAID_LOSS_LARGE` 30, `RIOT_FOOD_SHARE` 0.5, `RIOT_FREEZE_SHARE` 0.35, `RIOT_INJURY_SHARE` 0.15, `RIOT_FOOD_SMALL` 6, `RIOT_FOOD_LARGE` 10, `RIOT_FOOD_GROWTH` 2, `FREEZE_DAYS` 1, `INJURY_DAYS` 3. Their table is in `threats.md`.
- Order of a day: (1) day goes up, tribute countdown and every `injured_days` above 0 go down by 1; (2) task work, including the response task, then finished tasks are removed, then `frozen_days` above 0 goes down by 1; (3) income; (4) the meal; (5) the threat step; (6) tribute; (7) random event. A famine or a failed tribute still ends the day at once.
- The threat step: if a threat exists, it counts down, strikes or riots. If none exists, `Threat.form` is called, with `hungry` true when `population.hungry_days` is above 0.
- While `frozen_days` is above 0 at task work, paying tasks are skipped: no rolls, no draws, no log lines, and their workers stay on them. The audit and the response task still advance.
- Assigning a busy subordinate to the response task moves them off their current task, whose progress stays. Every other assignment of a busy subordinate is still refused. An injured subordinate is refused everywhere.

**Behaviour to specify**
- **Forming.** Draws, in this order: `randf()` below the chance; `randf()` below the riot share for a riot; for a raid only, `randf()` below `GANG_SHARE` for the gang; `randf()` below `LARGE_SHARE` for large. When nothing forms, only the first draw is made. The response task appears in the same step.
- **Countdown.** A new threat shows 3 or 4 days. Each later threat step takes 1 off, and it strikes in the step that reaches 0. A small threat announced on Day 5 strikes on Day 8, after that day's task work, so the workers have three days of work.
- **Averted.** Finishing the response task before the strike removes the threat during task work and frees everyone on it. That day's threat step then finds no threat and makes the ordinary forming check.
- **Raid strikes.** It takes its loss with `take_up_to`: Biologics for the gang, Materials for the bandits. The threat and its task are removed and the workers freed. No forming check is made that day.
- **Riot.** On the strike day it breaks out, `riot_days` becomes 1, and the first effect happens at once. Each later threat step adds 1 and has one effect. One `randf()` chooses: food, then freeze, then injury, by their shares. Food destroyed is the base plus `RIOT_FOOD_GROWTH` for each earlier day, taken with `take_up_to`. A freeze sets `frozen_days` to `FREEZE_DAYS`, so the next day's work is lost. An injury picks one uninjured subordinate with one `randi_range` over them in list order, takes them off their task and sets `injured_days`.
- If a test state has nobody uninjured, the injury day destroys food instead, with no extra draw. Say whether normal play can reach this.
- The riot ends only when its response task is finished. Progress made before the outbreak counts.
- **Log lines**, each starting `Day <day>: `. `<size>` is `small` or `large`, and `<threat>` is `underhive gang raid`, `outland bandit raid` or `riot`:
  - `THREAT: A <size> <threat> is forming. It strikes in <n> days.`
  - after the ordinary `Task '<name>' completed!` line: `The <size> <threat> was averted.`, or for a riot that had broken out, `The <size> riot was put down after <n> days.` (`1 day` for one)
  - `The <size> <threat> struck and took <taken> <resource name>.`
  - `The <size> riot has broken out.`, followed by that day's effect line
  - `The riot destroyed <taken> Biologics.`
  - `The riot froze work. Paying tasks will not advance tomorrow.`
  - `The riot injured <name>, who cannot be assigned for 3 days.` (the number from `Balance`)

## Scope
Only `hub/specs/threats.md`. If another spec contradicts it, name the place in the report and leave it alone.

## Done when
- The spec uses the shared names and holds the table of all twenty constants, with a meaning for each. It says that no other script repeats one of these numbers.
- Each rule cites `hub/decisions.md` or the Stage C lines in `hub/roadmap.md`, and the report maps each Stage C acceptance line about threats to a rule and a test.
- A draw table covers every path through the threat step.
- Tests with exact steps, seeds and values cover: every kind and size forming, on fed and hungry days; the odds over a fixed range of seeds; the countdown for both sizes; averting on the last possible day; both raids with more than, exactly and less than the loss in stock, and with none; a riot of several days with each effect; food destroyed on riot days 1, 2 and 3 for both sizes; an injury to someone on the response task and to someone on a paying task; a freeze, the day it covers and the day after; putting a riot down; no second threat while one exists; and a check on the day a threat is averted.
- Every seeded value was obtained by running throwaway code in Godot 4.8 that is not committed. The report says how, and names any value that could not be run.
- "Open questions" lists the choices the owner has not made, each with its default: the place of the threat step in the day, the first riot effect on the strike day, a new threat on the day one is averted, no check on the day a raid strikes, moving busy subordinates to a response task, and the wording.
- Nothing out of scope for Stage C is specified.
- Only the file in scope is changed. The checks in the top-level README pass, with their output in the report.
