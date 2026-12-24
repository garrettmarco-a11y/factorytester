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
