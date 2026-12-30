# Rules for Grimdark System Admin: verifier

- During the Godot port, compare the work with the Python prototype in `reference/` as well as the spec. A difference in behaviour that the spec does not call for is a fault.
- A difference from `reference/` that `hub/decisions.md` or the spec calls for is intended, not a fault.
- `reference/` holds the Python prototype the Godot game is being rebuilt from. It is read-only.
