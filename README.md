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

## Running the factory

Everything below runs on the PC that hosts the factory. It needs Python 3,
git, the `gh` CLI signed in as the factory's bot account (`gmarcofactorybot`),
Claude Code (`claude`), and Godot 4.8. Set `FACTORY_GODOT` to the Godot
executable if `godot` is not on the PATH. Settings are in `factory/config.json`.

1. Keep one clone as the factory's home. The queue lives there in `factory/state/`.
2. Give every slot its own clone, outside the home clone:
   ```
   git clone https://github.com/garrettmarco-a11y/factorytester ../slots/builder-1
   ```
3. Submit an order:
   ```
   python factory/coordinator.py submit --type code --title "Add a pause menu" --body "..."
   ```
4. Start one worker per slot, each in its own terminal:
   ```
   python factory/worker.py --worker builder-1 --role builder --clone ../slots/builder-1
   python factory/worker.py --worker verifier-1 --role verifier --clone ../slots/verifier-1 --hidden-checks ../hidden-checks
   python factory/worker.py --worker integrator-1 --role integrator --clone ../slots/integrator-1
   ```
   Add `--once` to work a single order and stop.
5. Watch the queue with `python factory/coordinator.py list`.

A builder's work goes to an `order/<id>` branch and a pull request into
`factory/main`. The verifier posts its verdict as a review there. The
integrator merges once the checks are green. Three failures block an order;
release it with `coordinator.py unblock`.

`--hidden-checks` is a folder outside the repository holding `code.md`,
`spec.md` and so on: extra checks only the verifier is shown.

## Branch rules

`.github/rulesets/` holds two rulesets to import under
Settings > Rules > Rulesets > New ruleset > Import a ruleset.

Not built yet: the GitHub Issues mirror, spending limits across orders, and a
windowed player session (the player role can only run headless for now).
