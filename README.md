# factorytester

A Godot 4.8 project built by a "development factory": AI workers take orders
from a queue, other AI workers try to prove the result wrong, and plain code
decides what gets merged.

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
- `hub/`: what a new AI session reads to start cold: role rules, specs, ledger.
- `factory/`: the coordinator (order queue). Its state in `factory/state/` is local and not committed.

## Order queue

```
python factory/coordinator.py submit --type code --title "Add a pause menu" --body "..."
python factory/coordinator.py list
```

Not built yet: the worker wrapper that runs a Claude session per order, the
verifier and integrator loops, and the GitHub Issues mirror.
