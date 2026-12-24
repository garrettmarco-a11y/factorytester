# Game Design: Grimdark System Admin

## Premise

The player is a feudal space lord responsible for a troubled hive city on an alien world in a decaying interstellar empire. The player governs indirectly through a small group of administrators, strategoi, and courtiers while maintaining the fief, dealing with threats, and meeting Imperial obligations.

The intended experience is one of constrained authority: time passes slowly, actions take time, information is incomplete, and administrative decisions have consequences. As the player's position develops, new actions and information become available.

## Three domains of governance

- **Logistics:** resources, production, infrastructure, and maintenance.
- **Security:** violent threats and their suppression or containment.
- **Intelligence:** morale, information gathering, diplomacy, and relationships.

Subordinates have a dice pool for each domain. Dice pools may combine D3, D6, and D10 dice. In skill-based tasks, the assigned subordinate rolls the relevant pool each tick and adds the result to task progress. A fulfilled subordinate need currently adds a +2 bonus.

## Time and actions

A simulation tick represents approximately one local day. A tick advances ongoing work, resource generation, Imperial tribute timing, and possible random events. Tasks occupy subordinates while in progress. Completed tasks should be logged and release their assigned subordinate.

## Current implementation

The working version is the Python/Tkinter prototype in `reference/`. It is being
rebuilt in Godot 4.8 (see `hub/roadmap.md`, Stage P). The prototype includes:
- A desktop interface with play/pause and speed controls.
- A daily simulation clock.
- Three starting subordinates with generated domain dice pools and needs.
- Task assignment and skill-based task progress.
- Resource inventories for Materials, Biologics, and Minerals.
- Basic daily resource generation.
- Imperial tribute due timing and payment.
- Placeholder random events.
- A duration-based development test action, `Test Action: Administrative Audit`, which completes after five ticks and is used to verify assignment, progress, completion, and agent release.

The prototype is not a complete or balanced game. Current values and random events should not automatically be treated as final design decisions.

## Design principles

1. **Small playable loop first.** Maintain a complete, runnable game while developing.
2. **Actions over menus of disconnected systems.** New systems should connect to time, agents, resources, information, or consequences.
3. **Indirect rule.** The player acts through agents, with limited capacity and incomplete information.
4. **Progressive revelation.** New systems and information should be introduced through milestones rather than exposing every system at the start.
5. **Testable simulation.** Core rules should eventually be testable without launching the GUI.
6. **Explicit uncertainty.** Separate established behavior from proposed ideas and unresolved design choices.

## Deepening complexity

The game is built on complexity that deepens and is not all available to the
player at the start. A new game is simple. Systems, tasks and factions appear as
play calls for them.

## Long-term ideas — not current implementation commitments

The broader concept includes population contentment, food production and distribution, upkeep, production chains, security threats, orthodoxy and heresy, Imperial Senate politics, budget and tithe pressures, hidden systems, and a possible hidden AGI/narrative revelation. These belong to later milestones and should not be implemented ahead of the roadmap.

### What finishing a task may grant

The owner's intended model, to be built up over several stages. Only the first
item is approved, in Stage B.

- A one-off payout of resources. (Stage B.)
- Progress towards unlocking the sub-systems related to that task.
- Experience for the subordinate who did it.
- A lasting improvement.

### How the domains are meant to matter

- **Logistics** produces what the city and the Imperium consume.
- **Security** assignments reduce the chance of riots and raids.
- **Intelligence** tasks reveal information and improve relations.
- **Biologics** feed the population, in proportion to its size.
- **Trading** between resources will come through random events.

### Threats (direction beyond Stage C)

- **Raids come in several forms:** bandits and gangs inside the city; bandits and gangs outside it; Xeno incursions; aggression from noble houses and other high-born rivals; and more serious operatives such as spies and saboteurs.
- **Riots should hurt according to who riots and where it happens.** Bigger riots hurt more, and so do sustained ones.

### Intelligence and diplomacy (direction; Stage D builds the first part)

- Intelligence can reveal pretty much any event in advance, a threat or otherwise.
- Diplomacy is possible with any group in the game: the workers, the soldiers, the church and the nobles. Each rewards in its own way, and the reward may be only information.

## Tone

The setting is grimdark space feudalism: a vast and decaying empire, oppressive obligations, scarce resources, compromised institutions, and morally uncomfortable administrative trade-offs. The tone should emerge through systems and reports rather than requiring every feature to be elaborate.
