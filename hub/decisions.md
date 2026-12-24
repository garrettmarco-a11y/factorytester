# Decisions and open questions

## Working decisions

- **Engine:** Godot 4.8, GDScript. This replaces the earlier decision to continue in Python/Tkinter (owner, 2026-12-23). The Python prototype is kept in `reference/` as the authority for existing behaviour.
- **Development style:** a small complete playable loop, then systems added in stages.
- **Time model:** one tick is about one local day.
- **Governance domains:** Logistics, Security, Intelligence.
- **Task model:** agents work on assigned tasks over several ticks; completion reports the outcome and frees the agent.
- **Test action:** `Test Action: Administrative Audit`, a duration-based five-tick task.
- **Simulation and interface are separate.** Rules live in `scripts/sim/` and never need a scene. Interface code calls the simulation and shows the result; it does not implement rules.
- **Randomness is injected.** One `RandomNumberGenerator` is passed into the simulation.
- **Display names and internal ids are distinct** wherever behaviour depends on identity.
- **Dependencies:** no addons without a concrete need.

## Changes from the prototype

Decided by the owner on 2026-12-23, after the first run of the Godot build. On
these points this file overrides `reference/` and any spec written before it.
The spec is revised first, then the code.

- **Default speed.** A new game starts paused with Slow already chosen, so pressing Play starts the clock at Slow.
- **A chosen speed is visible while paused.** The indicator reads `Speed: <speed> (paused)` and the chosen speed's button is marked as chosen.
- **The whole log can be read.** The Events Log shows every entry, not the latest 50, and can be scrolled back to the first. While the player has scrolled up, the view stays where it is; it follows the newest entry only when it is already at the end.
- **A failed tribute ends the game.** For early tests, missing an Imperial tribute is game over: the simulation stops advancing, the clock stops, a message says the tribute failed, and only New Game works. The log and the tabs stay readable. This replaces the prototype's 7-day grace period.
- **Low Materials alert.** When the tribute countdown reaches 3 days and Materials are below the amount due, a pop-up says so and the clock pauses. It appears once per tribute.
- **Grammar.** One day left reads `1 day`, not `1 days`.

## Stage B

Decided by the owner on 2026-12-23. These are new rules, not ports. From this
stage on the Godot game is the authority on its own behaviour, and `reference/`
is kept only as a record of where it came from.

- **Tasks pay out and repeat.** Finishing a paying task adds its payout to the stockpile, writes a log line, frees the subordinate and resets the task to 0%, still in the list.
- **Two paying tasks, both Logistics.** `Foundry Quota`: 15 progress, pays 12 Materials. `Hydroponics Harvest`: 15 progress, pays 12 Biologics. Any subordinate may work them, rolling Logistics dice.
- **Several subordinates may work the same paying task** (owner, 2026-12-24). They roll in the order they were assigned and share the task's progress; all are freed when it pays. A task that does not pay still takes one subordinate.
- **The starting task list** is those two and `Test Action: Administrative Audit`. `Improve Mining Operations`, `Security Patrol Schedule` and `Noble Relations` are left out until the stages that give them a purpose.
- **The population eats.** Population is 4,000 and does not change in this stage. It eats 1 Biologics per 1,000 people each day, after the day's income and before tribute.
- **Famine.** A day when Biologics cannot cover the meal is a hungry day: the rest is eaten and the log says so. Three hungry days in a row end the game. A day of full rations clears the count.
- **Tribute climbs.** The first is 30 Materials on Day 8. Each paid tribute sets the next one 10 days later and 10 Materials larger. A failed tribute still ends the game.
- **No win condition yet.** The measure of a game is the day it ended.
- **Balance numbers live in one script** as named constants, so the owner can tune them after playing. The starting values came from simulation: doing nothing ends in famine about Day 16, and simple sensible play lasts about 120 days.

## Stage C

Decided by the owner on 2026-12-24.

- **Threats count down.** A riot or raid forms, is announced with its kind, size and days until it strikes, and is stopped by finishing a Security task before then. Response comes first; prevention such as patrols comes later.
- **One threat at a time, to start.** Later: one of each type at once, then several of the same type.
- **Raids strike once and leave.** To start there are two: an underhive gang inside the city takes Biologics, and outland bandits take Materials.
- **Riots last until put down.** Each day a riot lasts it destroys food, freezes work or injures a subordinate, chosen at random for now. Bigger riots hurt more, and so do longer ones.
- **Riots follow hunger.** A threat is three times as likely to form on a hungry day, and is then more likely to be a riot.
- **Injury is temporary.** An injured subordinate cannot be assigned for 3 days and suffers no lasting harm.
- **Several subordinates may share a response task,** as with paying tasks.
- **A busy subordinate may be moved onto a response task** (owner, 2026-12-24). They leave their current task, which keeps its progress and waits. Every other assignment of a busy subordinate is still refused.
- **Threats strike after the meal and before tribute** (owner, 2026-12-24). A bandit raid can therefore cause a missed tribute the same day.
- **Averting a threat is its own reward.** It grants nothing else.
- **The food riots and equipment malfunction random events are retired.** Threats replace them. The asteroid find, the merchant convoy and the heretic cell stay.
- **The numbers** (chances, warning days, progress needed, losses, injury days) are in `hub/roadmap.md` under Stage C and live in `scripts/sim/balance.gd`. They came from simulation: ignoring every threat ends in famine about Day 40; sending the best Security subordinate lasts about as long as Stage B does.

## Stage D

Decided by the owner on 2026-12-24.

- **Complexity deepens as the game goes on.** Systems are not all available at the start; new tasks appear when something in the game calls for them.
- **Favours, not standing.** Good relations with a faction are banked as favours and called in at a moment the player chooses. Standing levels may come later.
- **Two factions to start:** the soldiers (the garrison) and the nobles. The workers and the church come later.
- **Diplomacy uses Intelligence dice.**
- **Informants give earlier warning of threats.** Intelligence is meant to reveal any event in advance; threats are the only events worth preparing for so far.
- **The soldiers' favour** sends the garrison against the current threat.
- **The nobles' favour has two uses:** delay a tribute, or hold the next demand at the same amount. The delay is limited to once per tribute and each nobles' favour costs more than the last, because an unlimited delay let simulated games run on without end.
- **Favours do not expire** (owner, 2026-12-24). A banked favour waits until it is called in. Lapsing favours may come with relations that go wrong.
- **The low Materials alert is given again after a delay** (owner, 2026-12-24). If a tribute is delayed, the alert fires again when the new countdown reaches 3 days with Materials still below the amount due. This overrides the default in `hub/specs/favours.md`, open question 11, which gave no second warning.
- **A work freeze does not stop Intelligence tasks** (owner, 2026-12-24). It stops paying tasks only.
- **Relations cannot go wrong yet.** They will later, and favours are built with that in mind.
- **The numbers** are in `hub/roadmap.md` under Stage D and live in `scripts/sim/balance.gd`. In simulation, informants and the garrison raise the share of threats averted from about 79% to over 90% without lengthening the game; holding the tribute with nobles' favours lengthens the median game from about Day 108 to about Day 168.

## Not yet decided

- The long-term food and resource economy, including production and consumption rates.
- How population, contentment, security and ideology interact.
- Exact consequences and cadence of Imperial tribute.
- Saves and loading.
- Whether a hidden AGI is part of the game and how it is revealed.
- How a subordinate's need gets fulfilled. The owner wants a fulfilment system and will design it as its own stage. Until then nothing fulfils a need.
- Tags or filters for the log.

An idea listed under "Long-term ideas" in `hub/gdd.md` is not an approved
mechanic until the owner promotes it into the current stage with acceptance lines.
