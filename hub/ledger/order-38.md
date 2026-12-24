# Order 38: Status panel: one day left reads `1 day`

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/main-screen.md (rule M2, test T11; part Q1 under "Stage Q changes")

## Goal
The tribute line reads `1 day` when exactly one day is left, and `days` for every other number, including 0. For example: `[!] Imperial Tribute Due: 1 day (30 Materials)`. Nothing else about the panel changes, including the `[!]` mark at 3 days or fewer.

## Scope
Only these files:
- `scripts/ui/status_panel.gd`
- `tests/test_status_panel.gd`

Other orders are changing the simulation, the Events Log tab, the clock and the main screen at the same time. Leave those alone.

## Done when
- `tests/test_status_panel.gd` checks every row of the T11 table in the spec, comparing whole texts. This includes the rows with 2, 1 and 0 days and the row with 30 days and 45 Materials.
- The old expected text `1 days` is gone from `scripts/` and `tests/`.
- The existing checks still hold: the mark does not depend on Materials, and a refresh changes nothing in the game.
- Only the files in scope are changed. The checks in the top-level README pass, with their output in the report.
