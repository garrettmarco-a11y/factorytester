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
to the Godot console executable if `godot` is not on the PATH. Settings are in
`factory/config.json`.

The factory signs in to GitHub as the `gmarcofactorybot` GitHub App. Set two
environment variables, then check them:

```
FACTORY_APP_ID=<the App ID from the app's General settings page>
FACTORY_APP_KEY=<path to the app's private key .pem, outside the repository>
python factory/app_token.py
```

The worker gives the app's token to git and `gh` only. The Claude session is
started without it, so a session cannot push or merge.

### One window

```
python factory/run.py --rounds 3 --budget 15 --hours 2
```

This starts every worker slot listed in `factory/config.json` (a planner, an
analyst, a builder, a verifier and an integrator), shows their output together,
and runs autoplan: each time the queue runs empty it asks the planner for the
next round. Each slot works in its own clone in a `slots` folder beside this
repository; missing clones are made for you.

It stops by itself after the given number of planning rounds, dollars or hours,
when an order is blocked, or when the planner finds nothing left in the current
stage. On stopping, or when you press Ctrl+C, the workers finish the orders they
hold, claim nothing new, and exit, and a summary is printed. The integrator,
which runs no AI and costs nothing, first merges any work that has already
passed review, for up to ten minutes. Press Ctrl+C a
second time to stop at once; orders in progress return to the queue.

- `--rounds 0` plans nothing and just works the queue until Ctrl+C.
- `--hidden-checks <folder>` gives verifiers extra checks, kept outside the
  repository as `code.md`, `spec.md` and so on, that makers never see.
- Each worker's full output is kept in `factory/state/logs/`.
- A worker that dies is restarted, three times at most.
- If orders wait for a role that no worker is covering, a WARNING line says so.

Do not run a second copy, or separate worker windows with the same slot names,
at the same time.

### The queue by hand

```
python factory/coordinator.py submit --type code --title "Add a pause menu" --body "..."
python factory/coordinator.py list
python factory/coordinator.py unblock --order 12 --note "try again"
python factory/coordinator.py cancel --order 12
```

A maker's work goes to an `order/<id>` branch and a pull request into
`factory/main`. The verifier's verdict is posted there as a review. The
integrator merges once the checks are green. Three failed attempts block an
order, and so do five crashes in a row. Running out of Claude usage is neither:
the worker waits ten minutes and tries again.

A single worker can still be run on its own, for example to debug one role:
`python factory/worker.py --worker builder-1 --role builder --clone ../slots/builder-1 --once`

## Branch rules

`.github/rulesets/` holds two rulesets to import under
Settings > Rules > Rulesets > New ruleset > Import a ruleset.

Not built yet: the GitHub Issues mirror, spending limits across orders, and a
windowed player session (the player role can only run headless for now).
