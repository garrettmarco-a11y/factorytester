extends RefCounted
## Test T11 from hub/specs/main-screen.md, under "Status" (rule M2).
## Each method starting with "test_" returns "" to pass, or a message to fail.

const PANEL := preload("res://scenes/ui/status_panel.tscn")

## The rows of T11: day, days until due, amount, day text, tribute text.
const T11_ROWS := [
	[1, 7, 30, "Day 1", "Imperial Tribute Due: 7 days (30 Materials)"],
	[4, 4, 30, "Day 4", "Imperial Tribute Due: 4 days (30 Materials)"],
	[5, 3, 30, "Day 5", "[!] Imperial Tribute Due: 3 days (30 Materials)"],
	[6, 2, 30, "Day 6", "[!] Imperial Tribute Due: 2 days (30 Materials)"],
	[7, 1, 30, "Day 7", "[!] Imperial Tribute Due: 1 day (30 Materials)"],
	[8, 0, 30, "Day 8", "[!] Imperial Tribute Due: 0 days (30 Materials)"],
	[8, 30, 45, "Day 8", "Imperial Tribute Due: 30 days (45 Materials)"],
]


func _new_game() -> GameState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	return GameState.new(rng)


func _set_row(game: GameState, row: Array) -> void:
	game.day = row[0]
	game.tribute.days_until_due = row[1]
	game.tribute.amount = row[2]


## Compares the whole text of both labels. Returns "" or a message.
func _check_texts(panel: Control, label: String, day_text: String, tribute_text: String) -> String:
	var got: String = panel.get_node("%DayLabel").text
	if got != day_text:
		return "%s: day label expected '%s', got '%s'" % [label, day_text, got]
	got = panel.get_node("%TributeLabel").text
	if got != tribute_text:
		return "%s: tribute label expected '%s', got '%s'" % [label, tribute_text, got]
	return ""


func test_t11_new_game() -> String:
	var panel: Control = PANEL.instantiate()
	panel.refresh(_new_game())
	var error := _check_texts(panel, "T11 (new game)", T11_ROWS[0][3], T11_ROWS[0][4])
	panel.free()
	return error


## One panel goes through all rows in order, so a mark left over from an earlier
## row fails.
func test_t11_one_panel_through_all_rows() -> String:
	var panel: Control = PANEL.instantiate()
	var game := _new_game()
	panel.refresh(game)
	var error := ""
	for row in T11_ROWS:
		_set_row(game, row)
		panel.refresh(game)
		if error == "":
			error = _check_texts(panel, "T11 (day %d, %d days left)" % [row[0], row[1]], row[3], row[4])
	panel.free()
	return error


func test_t11_mark_does_not_depend_on_materials() -> String:
	var panel: Control = PANEL.instantiate()
	var game := _new_game()
	game.resources.materials = 0
	game.tribute.days_until_due = 4
	panel.refresh(game)
	var error := _check_texts(panel, "T11/M2 (0 Materials, 4 days)", "Day 1",
			"Imperial Tribute Due: 4 days (30 Materials)")
	game.resources.materials = 1000
	game.tribute.days_until_due = 3
	panel.refresh(game)
	if error == "":
		error = _check_texts(panel, "T11/M2 (1000 Materials, 3 days)", "Day 1",
				"[!] Imperial Tribute Due: 3 days (30 Materials)")
	panel.free()
	return error


func test_t11_refresh_changes_nothing() -> String:
	var panel: Control = PANEL.instantiate()
	var game := _new_game()
	var error := ""
	for row in T11_ROWS:
		_set_row(game, row)
		var rng_state := game.rng.state
		panel.refresh(game)
		var got := [game.day, game.tribute.days_until_due, game.tribute.amount]
		if error == "" and got != row.slice(0, 3):
			error = "T11/M2: refresh changed day, days or amount from %s to %s" % [row.slice(0, 3), got]
		if error == "" and game.rng.state != rng_state:
			error = "T11/M2 (day %d, %d days left): refresh changed rng.state" % [row[0], row[1]]
	panel.free()
	return error
