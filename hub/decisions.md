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

## Not yet decided

- The long-term food and resource economy, including production and consumption rates.
- How population, contentment, security and ideology interact.
- Exact consequences and cadence of Imperial tribute.
- Saves and loading.
- Whether a hidden AGI is part of the game and how it is revealed.

An idea listed under "Long-term ideas" in `hub/gdd.md` is not an approved
mechanic until the owner promotes it into the current stage with acceptance lines.
