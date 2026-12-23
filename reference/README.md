# Reference: the Python prototype

`grimdark_system_admin.py` is the owner's working Python/Tkinter prototype
(v0.2 baseline), copied here unchanged. `test_game_state.py` holds its tests.

For the Godot port this file is the authority on how the rules behave. Where a
spec and this file disagree about existing behaviour, this file wins, and the
disagreement goes in the report as an open question.

Nobody edits this folder. It is not part of the Godot game and is not run by
the checks. To run it by hand: `python reference/grimdark_system_admin.py`
(needs Tkinter).
