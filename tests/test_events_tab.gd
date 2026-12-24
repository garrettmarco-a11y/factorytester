extends RefCounted
## Tests T23 from hub/specs/main-screen.md, under "Events Log" (rule M10).
## Each method starting with "test_" returns "" to pass, or a message to fail.
## Scrolling needs a running scene tree, so it is left to S1 to S9 in the spec.

const TAB := preload("res://scenes/ui/events_tab.tscn")


## Returns "line <first>" to "line <last>".
func _lines(first: int, last: int) -> Array[String]:
	var lines: Array[String] = []
	for i in range(first, last + 1):
		lines.append("line %d" % i)
	return lines


## The rows of T23: name and log. Every line of the log is shown.
func _t23_rows() -> Array:
	var empty: Array[String] = []
	var brackets: Array[String] = ["Day 2: [b]x[/b]"]
	return [
		["empty", empty],
		["51 lines", _lines(1, 51)],
		["200 lines", _lines(1, 200)],
		["brackets", brackets],
	]


func _new_game() -> GameState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	return GameState.new(rng)


## Refreshes the tab with the log of this T23 row, as many times as given. After
## each refresh, checks every line shown and that the log is unchanged.
## Returns "" or a message.
func _check_row(tab: Control, row: Array, refreshes: int) -> String:
	var game := _new_game()
	game.events_log = row[1].duplicate()
	for i in refreshes:
		tab.refresh(game)
		var error := _check_shown(tab, row[1])
		if error == "" and game.events_log != row[1]:
			error = "refresh changed events_log"
		if error != "":
			return "T23 (%s, refresh %d): %s" % [row[0], i + 1, error]
	return ""


## Compares the text shown with these lines. Returns "" or a message.
func _check_shown(tab: Control, expected: Array[String]) -> String:
	var text: String = tab.get_node("%LogText").get_parsed_text()
	# Splitting an empty text gives one empty line. Empty lines are kept
	# otherwise, so a stray line break is found.
	var shown := [] if text == "" else Array(text.split("\n"))
	if shown.size() != expected.size():
		return "expected %d lines, got %d: %s" % [expected.size(), shown.size(), shown]
	for i in expected.size():
		if shown[i] != expected[i]:
			return "shown line %d expected '%s', got '%s'" % [i + 1, expected[i], shown[i]]
	return ""


func test_t23_each_log() -> String:
	for row in _t23_rows():
		var tab: Control = TAB.instantiate()
		var error := _check_row(tab, row, 1)
		tab.free()
		if error != "":
			return error
	return ""


## One tab goes through all the rows and back to the empty log, so no text may be
## left over from the refresh before. Each row is refreshed twice, so no line may
## appear twice.
func test_t23_one_tab_through_all_logs() -> String:
	var tab: Control = TAB.instantiate()
	var rows := _t23_rows()
	rows.append(rows[0])
	var error := ""
	var before := "nothing"
	for row in rows:
		if error == "":
			error = _check_row(tab, row, 2)
			if error != "":
				error += " (after '%s')" % before
		before = row[0]
	tab.free()
	return error


## A log that grows, as it does in play: the new entries are added to the old ones.
func test_t23_growing_log() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	var error := ""
	for line in _lines(1, 60):
		game.events_log.append(line)
		tab.refresh(game)
		error = _check_shown(tab, game.events_log)
		if error != "":
			error = "T23 (growing to %d): %s" % [game.events_log.size(), error]
			break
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
	elif not log_text.scroll_following:
		error = "M10: %LogText does not follow its end"
	elif log_text.bbcode_enabled:
		error = "M10: %LogText has BBCode on"
	elif not log_text.autowrap_mode in [TextServer.AUTOWRAP_WORD, TextServer.AUTOWRAP_WORD_SMART]:
		error = "M10: %%LogText has autowrap_mode %d" % log_text.autowrap_mode
	tab.free()
	return error
