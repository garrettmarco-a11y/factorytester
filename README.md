# Grimdark System Admin (factorytester)

A grimdark space-feudal administration simulation, being rebuilt in Godot 4.8
from a Python prototype (`reference/`). The player governs a troubled hive city
through subordinate agents, task assignments, resources, time, Imperial tribute
and events. Design: `hub/gdd.md`. Plan: `hub/roadmap.md`.

It is built by a "development factory": AI workers take orders from a queue,
other AI workers try to prove the result wrong, and plain code decides what
gets merged.

## Branches

- `main`: the owner's branch. Only the owner merges here, by pull request.
- `factory/main`: where accepted orders land. Only the integrator merges here.
- `order/<id>`: one branch and one pull request per order.

## Checks

The same commands run on a worker and in GitHub Actions (`.github/workflows/checks.yml`):

```
godot --headless --import
godot --headless -s tests/run_tests.gd
python3 -m unittest discover -s factory -p "test_*.py"
```

Tests live in `tests/test_*.gd`. Each method named `test_*` returns `""` to
pass or a message to fail.

## Layout

- `scenes/`, `scripts/`: the game.
- `tests/`: Godot tests and the headless runner.
- `hub/`: what a new AI session reads to start cold: design, roadmap, decisions, role rules, specs, ledger.
- `reference/`: the Python prototype. Read-only.
- `factory/`: the coordinator (order queue). Its state in `factory/state/` is local and not committed.

## Running the factory

See `factory/README.md`: what the factory PC needs, how to start a run, and how
this game takes a newer version of the factory from the `godot-factory-template`
repository.
