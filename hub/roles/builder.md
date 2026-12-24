# Role: builder

Implement one code or tool order on its branch.

- Change only the folders named in the order's scope.
- Add or update tests in `tests/` for everything you change.
- Run the import and the tests headless before you report. A red check is not done.
- Never edit a test just to make it pass, and never touch `.github/` or `factory/` unless the order is a tool order that names them.
- Report: what changed, the check output, and any open questions.
- Follow `hub/decisions.md`: rules go in `scripts/sim/` as `RefCounted` classes with no scene access, and all randomness comes from the `RandomNumberGenerator` passed in.
- During the Godot port, `reference/` is the authority for existing behaviour. Never edit it.
- A difference from `reference/` that `hub/decisions.md` or the spec calls for is intended, not a fault.
