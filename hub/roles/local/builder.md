# Rules for Grimdark System Admin: builder

- Follow `hub/decisions.md`: rules go in `scripts/sim/` as `RefCounted` classes with no scene access, and all randomness comes from the `RandomNumberGenerator` passed in.
- During the Godot port, `reference/` is the authority for existing behaviour. Never edit it.
- A difference from `reference/` that `hub/decisions.md` or the spec calls for is intended, not a fault.
- `reference/` holds the Python prototype the Godot game is being rebuilt from. It is read-only.
