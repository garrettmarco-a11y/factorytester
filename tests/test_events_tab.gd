extends RefCounted
## Tests T23 from hub/specs/main-screen.md, under "Events Log" (rule M10).
## Each method starting with "test_" returns "" to pass, or a message to fail.
## Scrolling needs a running scene tree, so it is left to P7 in the spec.

const TAB := preload("res://scenes/ui/events_tab.tscn")


## Returns "line <first>" to "line <last>".
func _lines(first: int, last: int) -> Array[String]:
	var lines: Array[String] = []
	for i in range(first, last + 1):
		lines.append("line %d" % i)
	return lines


## The rows of T23: name, log, and the lines shown.
func _t23_rows() -> Array:
	var empty: Array[String] = []
	var brackets: Array[String] = ["Day 2: [b]x[/b]"]
	return [
		["empty", empty, empty],
		["50 lines", _lines(1, 50), _lines(1, 50)],
		["51 lines", _lines(1, 51), _lines(2, 51)],
		["60 lines", _lines(1, 60), _lines(11, 60)],
		["brackets", brackets, brackets],
	]


func _new_game() -> GameState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	return GameState.new(rng)


## Refreshes the tab with the log of this T23 row, and checks every line shown
## and that the log is unchanged. Returns "" or a message.
func _check_row(tab: Control, row: Array) -> String:
	var game := _new_game()
	game.events_log = row[1].duplicate()
	tab.refresh(game)

	var label := "T23 (%s)" % row[0]
	if game.events_log != row[1]:
		return "%s: refresh changed events_log" % label
	var shown := Array(tab.get_node("%LogText").get_parsed_text().split("\n", false))
	var expected := Array(row[2])
	if shown.size() != expected.size():
		return "%s: expected %d lines, got %d: %s" % [
			label, expected.size(), shown.size(), shown]
	for i in expected.size():
		if shown[i] != expected[i]:
			return "%s: shown line %d expected '%s', got '%s'" % [
				label, i + 1, expected[i], shown[i]]
	return ""


func test_t23_each_log() -> String:
	for row in _t23_rows():
		var tab: Control = TAB.instantiate()
		var error := _check_row(tab, row)
		tab.free()
		if error != "":
			return error
	return ""


## One tab goes through all the rows and back to the empty log, so no text may be
## left over from the refresh before.
func test_t23_one_tab_through_all_logs() -> String:
	var tab: Control = TAB.instantiate()
	var rows := _t23_rows()
	rows.append(rows[0])
	var error := ""
	var before := "nothing"
	for row in rows:
		if error == "":
			error = _check_row(tab, row)
			if error != "":
				error += " (after '%s')" % before
		before = row[0]
	tab.free()
	return error


func test_m10_heading_and_log_settings() -> String:
	var tab: Control = TAB.instantiate()
	var heading := tab.get_child(0) as Label
	var log_text := tab.get_node("%LogText") as RichTextLabel
	var error := ""
	if heading == null or heading.text != "EVENTS LOG":
		error = "M10: the first node is not a label with the text 'EVENTS LOG'"
	elif heading.theme_type_variation != &"HeadingLabel":
		error = "M10: the heading's theme_type_variation is '%s'" % heading.theme_type_variation
	elif log_text == null:
		error = "M10: %LogText is not a RichTextLabel"
	elif log_text.bbcode_enabled:
		error = "M10: %LogText has BBCode on"
	elif not log_text.autowrap_mode in [TextServer.AUTOWRAP_WORD, TextServer.AUTOWRAP_WORD_SMART]:
		error = "M10: %%LogText has autowrap_mode %d" % log_text.autowrap_mode
	tab.free()
	return error
