# Order 64: Revise the daily tick spec: the threat step, new recordings and the Stage C balance check

- Type: spec
- Maker: analyst-1

- Type: spec
- Spec: hub/specs/daily-tick.md

## Goal
`hub/specs/daily-tick.md` states the Stage C day, holds new recorded scenarios, and defines the Stage C balance check over 200 games. The authority is "Stage C" in `hub/decisions.md` and `hub/roadmap.md`.

Five other spec orders run at the same time, on `threats.md` (new), `random-events.md` (with `resources.md` and `imperial-tribute.md`), `tasks.md`, `subordinates.md` and `main-screen.md`. All six rely on the shared block below. Use it exactly.

**Shared by all six orders**
- `Threat` (`scripts/sim/threat.gd`, extends `RefCounted`): `enum Kind { GANG_RAID, BANDIT_RAID, RIOT }`, `kind`, `is_large: bool`, `days_left: int`, `riot_days: int` (0 until a riot breaks out, then 1 on that day). Static `form(rng, hungry: bool) -> Threat` returns `null` if nothing forms.
- `GameState.threat: Threat` (`null` for none), `GameState.frozen_days: int`, `Subordinate.injured_days: int`.
- `SimTask.is_response: bool` (default `false`). The response task has the id `response`, is a Security task, is added at the end of `tasks`, takes any number of workers, pays nothing, and is never added to `completed_tasks`. Its names are `Stop the Gang Raid`, `Stop the Bandit Raid` and `Put Down the Riot`.
- New `Balance` constants: `THREAT_CHANCE` 0.08, `THREAT_CHANCE_HUNGRY` 0.24, `RIOT_SHARE` 0.5, `RIOT_SHARE_HUNGRY` 0.75, `GANG_SHARE` 0.5, `LARGE_SHARE` 0.3, `WARNING_DAYS_SMALL` 3, `WARNING_DAYS_LARGE` 4, `RESPONSE_PROGRESS_SMALL` 12, `RESPONSE_PROGRESS_LARGE` 24, `RAID_LOSS_SMALL` 15, `RAID_LOSS_LARGE` 30, `RIOT_FOOD_SHARE` 0.5, `RIOT_FREEZE_SHARE` 0.35, `RIOT_INJURY_SHARE` 0.15, `RIOT_FOOD_SMALL` 6, `RIOT_FOOD_LARGE` 10, `RIOT_FOOD_GROWTH` 2, `FREEZE_DAYS` 1, `INJURY_DAYS` 3.
- Order of a day: (1) day goes up, tribute countdown and every `injured_days` above 0 go down by 1; (2) task work, including the response task, then finished tasks are removed, then `frozen_days` above 0 goes down by 1; (3) income; (4) the meal; (5) the threat step; (6) tribute; (7) random event. A famine or a failed tribute still ends the day at once.

**Rules owned by the other specs, needed here for the recordings**
- The threat step with no threat makes the forming check. `hungry` is true when `population.hungry_days` is above 0. Draws: `randf()` below the chance; `randf()` below the riot share; for a raid only, `randf()` below `GANG_SHARE` for the gang; `randf()` below `LARGE_SHARE`. If the first fails, no other draw is made.
- With a threat, `days_left` goes down by 1, and at 0 it strikes. A raid takes its loss, or what there is (Biologics for the gang, Materials for the bandits); then it and its task are gone, its workers are free, and no forming check is made that day. A riot breaks out with its first effect that same day, then has one effect in each later threat step until its task is finished.
- Riot effect: one `randf()`; food below 0.5, freeze below 0.85, otherwise injury. Food destroyed is 6 or 10, plus 2 for each earlier riot day, or what there is. A freeze sets `frozen_days` to 1. An injury picks an uninjured subordinate with one `randi_range` in list order, takes them off their task and sets `injured_days` to 3.
- Finishing the response task removes the threat and frees its workers during task work. That day's threat step makes the ordinary forming check.
- While `frozen_days` is above 0 at task work, paying tasks are skipped with no draws and no log lines. The audit and the response task still advance.
- Assigning a busy subordinate to the response task moves them off their current task, whose progress stays. Every other assignment of a busy subordinate is refused, and an injured one is always refused.
- Log lines, each starting `Day <day>: `. `<threat>` is `underhive gang raid`, `outland bandit raid` or `riot`: `THREAT: A <size> <threat> is forming. It strikes in <n> days.`; after the ordinary task completed line, `The <size> <threat> was averted.` or `The <size> riot was put down after <n> days.` (`1 day` for one); `The <size> <threat> struck and took <taken> <resource name>.`; `The <size> riot has broken out.` followed by the effect; `The riot destroyed <taken> Biologics.`; `The riot froze work. Paying tasks will not advance tomorrow.`; `The riot injured <name>, who cannot be assigned for 3 days.`
- Random events are now three, in this order: `asteroid_mining`, `merchant_convoy`, `heretic_cell`, chosen with `randi_range(0, 2)`. The check is still `randf()` below 0.1.

**Behaviour to specify**
- The new field, step and draw tables, and what follows from the order: a raid can take the Materials for a tribute due that day; food destroyed is missed at the next day's meal; a payout or finished response task comes before the strike on the same day; nothing in the threat step happens on the day of a famine.
- **Scenarios.** Record A, B and C again. Together with any new scenario they cover what they cover now, apart from the retired events, and also: a threat averted, each raid striking, a riot with all three effects that is put down, a freeze, and an injury with recovery.
- **The Stage C balance check.** Runs of 200 games, one seed per game:
  - Nobody assigned: every game ends, and the median last day is still from 13 to 18.
  - Threats ignored: Stage B's simple policy, never working a response task. The median last day is from 25 to 60 and more than half the games end in famine.
  - Threats answered: the same policy, but first, before each tick, if there is a response task with nobody on it, the uninjured subordinate with the highest average Security pool (ties in list order) is assigned to it, moving them if they are busy. Then every other free, uninjured subordinate is assigned by Stage B's ranking, which is fixed once per game. The median is above 80 and at least 70% of threats are averted.
  - Averted means that the response task was finished before the strike. The share is averted threats over all threats formed in the 200 games, including any still open at the end.
  - A game that reaches Day 1000 fails the test.
  - Stage B's line that no policy game ends before Day 40 is replaced, because threats now exist. Say so.
- **Seeds.** Measure seeds 1 to 2000 in Godot in blocks of 200. Use the first block that meets every line for all runs, and show the table for all ten. If no block passes, say so in the spec and the report. Do not change a balance number or pick single seeds. The planner's rough Python model, over 4,000 games, gave medians of 15, 38 and 98, 91% famine when threats are ignored, and about 80% averted when answered. A large difference from these needs an explanation in the report.

## Scope
Only `hub/specs/daily-tick.md`. If another spec contradicts it, name the place in the report and leave it alone.

## Done when
- The field, step and draw tables, G5, G8, the edge cases and the tests all describe the Stage C day, and each changed rule cites `hub/decisions.md` or the roadmap.
- Tests with exact values cover the step order, including: a payout, a raid and a tribute on the same day, once paid and once missed; a response task finished on the strike day; a famine on a day a threat was due to strike; ten more ticks after a game over with a threat open that change nothing, `rng.state` included; and a new game after that, with no threat, freeze or injury.
- Every other multi-tick test has been checked for a threat that would now change it, and its seed or setup changed where needed.
- Each scenario has its setup, draws, state after each tick (threat, freeze and injuries included) and full log.
- The balance check gives each policy step by step, the seed block, the measured lowest, median and highest last day, how the games ended, the share averted, exact last days for ten seeds in each run, and the time it takes.
- Every number was obtained by running throwaway code in Godot 4.8 that is not committed. The report says how, and names any that could not be run.
- The spec lists the methods in `tests/test_daily_tick.gd` and `tests/test_balance.gd` that must change, and any other test that runs whole ticks and breaks.
- "Open questions" lists the choices the owner has not made, each with its default, including the place of the threat step and how averted threats are counted.
- Only the file in scope is changed. The checks in the top-level README pass, with their output in the report.
