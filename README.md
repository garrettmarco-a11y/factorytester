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

Everything below runs on the PC that hosts the factory. It needs Python 3,
git, the `gh` CLI, Claude Code (`claude`), and Godot 4.8. Set `FACTORY_GODOT`
to the Godot executable if `godot` is not on the PATH. Settings are in
`factory/config.json`.

The factory signs in to GitHub as the `gmarcofactorybot` GitHub App. Set two
environment variables, then check them:

```
FACTORY_APP_ID=<the App ID from the app's General settings page>
FACTORY_APP_KEY=<path to the app's private key .pem, outside the repository>
python factory/app_token.py
```

The worker gives the app's token to git and `gh` only. The Claude session is
started without it, so a session cannot push or merge. If the two variables
are not set, the worker falls back to whoever is logged in to `gh` on the PC.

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

To keep the factory going without submitting each plan by hand, run autoplan in
its own terminal while the workers (including a planner) are running:

```
python factory/autoplan.py --rounds 3 --budget 20 --hours 3
```

Each time the queue runs empty it submits the next plan order. It stops after
the given number of planning rounds, dollars or hours, when an order is blocked,
or when the planner finds nothing left in the current stage. It then prints a
summary and the workers go idle until you run it again.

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
