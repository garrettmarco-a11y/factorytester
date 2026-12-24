extends RefCounted
## Tests T12 and T13 from hub/specs/main-screen.md, under "Clock controls" (rule M4).
## Each method starting with "test_" returns "" to pass, or a message to fail.

const PANEL := preload("res://scenes/ui/clock_panel.tscn")

const SLOW := TickClock.Speed.SLOW
const NORMAL := TickClock.Speed.NORMAL
const FAST := TickClock.Speed.FAST

const SPEED_BUTTONS: Array[String] = ["%SlowButton", "%NormalButton", "%FastButton"]
const OTHER_BUTTONS: Array[String] = ["%PlayPauseButton", "%TickButton", "%NewGameButton"]

const ALL_BUT_NEW_GAME: Array[String] = [
	"%PlayPauseButton", "%SlowButton", "%NormalButton", "%FastButton", "%TickButton"]

## The rows of T12: name, speed to choose (null to leave a new clock alone), how
## often toggle() is called, game over, Play/Pause text, speed label, and the
## disabled buttons.
const T12_ROWS := [
	["new", null, 0, false, "Play", "Speed: Slow (paused)", ["%SlowButton"]],
	["Normal, paused", NORMAL, 0, false, "Play", "Speed: Normal (paused)", ["%NormalButton"]],
	["Fast, paused", FAST, 0, false, "Play", "Speed: Fast (paused)", ["%FastButton"]],
	["Slow, running", SLOW, 1, false, "Pause", "Speed: Slow", ["%SlowButton"]],
	["Normal, running", NORMAL, 1, false, "Pause", "Speed: Normal", ["%NormalButton"]],
	["Fast, running", FAST, 1, false, "Pause", "Speed: Fast", ["%FastButton"]],
	["Fast, run and then paused", FAST, 2, false, "Play", "Speed: Fast (paused)", ["%FastButton"]],
	["new, over", null, 0, true, "Play", "Speed: Slow (paused)", ALL_BUT_NEW_GAME],
	["Fast, paused, over", FAST, 0, true, "Play", "Speed: Fast (paused)", ALL_BUT_NEW_GAME],
]


func _row_clock(row: Array) -> TickClock:
	var clock := TickClock.new()
	if row[1] != null:
		clock.set_speed(row[1])
	for i in row[2]:
		clock.toggle()
	return clock


## Refreshes the panel with a clock in the state of this T12 row, and checks what
## it shows and that the clock is unchanged. Returns "" or a message.
func _check_row(panel: Control, row: Array) -> String:
	var clock := _row_clock(row)
	var speed := clock.speed
	var running := clock.running
	panel.refresh(clock, row[3])
	if clock.speed != speed or clock.running != running:
		return "T12 (%s): refresh changed the clock" % row[0]
	return _check_shown(panel, row)


## Checks that the panel shows this T12 row. Returns "" or a message.
func _check_shown(panel: Control, row: Array) -> String:
	var label := "T12 (%s)" % row[0]
	var play_text: String = panel.get_node("%PlayPauseButton").text
	if play_text != row[4]:
		return "%s: Play/Pause expected '%s', got '%s'" % [label, row[4], play_text]
	var speed_text: String = panel.get_node("%SpeedLabel").text
	if speed_text != row[5]:
		return "%s: speed label expected '%s', got '%s'" % [label, row[5], speed_text]
	for path in SPEED_BUTTONS + OTHER_BUTTONS:
		var disabled: bool = panel.get_node(path).disabled
		if disabled != (path in row[6]):
			return "%s: %s has disabled %s" % [label, path, disabled]
	return ""


func test_t12_each_clock_state() -> String:
	for row in T12_ROWS:
		var panel: Control = PANEL.instantiate()
		var error := _check_row(panel, row)
		panel.free()
		if error != "":
			return error
	return ""


## One panel goes from every row to every other row, so nothing may be left over
## from the state before.
func test_t12_one_panel_through_all_states() -> String:
	var panel: Control = PANEL.instantiate()
	var error := ""
	for before in T12_ROWS:
		for after in T12_ROWS:
			if error == "":
				error = _check_row(panel, before)
			if error == "":
				error = _check_row(panel, after)
				if error != "":
					error += " (after '%s')" % before[0]
	panel.free()
	return error


## Leaving out the argument is the same as false, also after a game that was over.
func test_t12_game_over_is_false_by_default() -> String:
	var panel: Control = PANEL.instantiate()
	var error := ""
	for row in T12_ROWS:
		if row[3] or error != "":
			continue
		panel.refresh(TickClock.new(), true)
		panel.refresh(_row_clock(row))
		error = _check_shown(panel, row)
		if error != "":
			error += " (without the argument)"
	panel.free()
	return error


func test_t13_each_button_sends_its_own_signal() -> String:
	var panel: Control = PANEL.instantiate()
	var got := []
	panel.play_pause_pressed.connect(func() -> void: got.append(["play_pause"]))
	panel.speed_pressed.connect(
		func(speed: TickClock.Speed) -> void: got.append(["speed", speed]))
	panel.tick_pressed.connect(func() -> void: got.append(["tick"]))
	panel.new_game_pressed.connect(func() -> void: got.append(["new_game"]))

	var expected := {
		"%PlayPauseButton": ["play_pause"],
		"%SlowButton": ["speed", SLOW],
		"%NormalButton": ["speed", NORMAL],
		"%FastButton": ["speed", FAST],
		"%TickButton": ["tick"],
		"%NewGameButton": ["new_game"],
	}
	var error := ""
	for path in expected:
		got.clear()
		panel.get_node(path).pressed.emit()
		if error == "" and got != [expected[path]]:
			error = "T13: pressing %s expected %s, got %s" % [path, [expected[path]], got]
	panel.free()
	return error


## Returns "" if a label with this text comes before the button in the nearest
## column (VBoxContainer) around the button, or a message.
func _check_label_above(panel: Control, text: String, path: String) -> String:
	var node: Node = panel.get_node(path)
	while node != panel and not node.get_parent() is VBoxContainer:
		node = node.get_parent()
	if node != panel:
		for sibling in node.get_parent().get_children():
			if sibling == node:
				break
			if sibling is Label and sibling.text == text:
				return ""
	return "M4: no label '%s' above %s" % [text, path]


func test_m4_fixed_texts() -> String:
	var panel: Control = PANEL.instantiate()
	var error := ""
	var button_texts := {
		"%SlowButton": "Slow",
		"%NormalButton": "Normal",
		"%FastButton": "Fast",
		"%TickButton": "Single Tick",
		"%NewGameButton": "New Game",
	}
	# The texts stay the same after a refresh with a running clock.
	var clock := TickClock.new()
	clock.set_speed(NORMAL)
	clock.toggle()
	for state in ["before", "after"]:
		if state == "after":
			panel.refresh(clock)
		for path in button_texts:
			var text: String = panel.get_node(path).text
			if error == "" and text != button_texts[path]:
				error = "M4 (%s a refresh): %s expected '%s', got '%s'" % [
					state, path, button_texts[path], text]
		for path in ["%PlayPauseButton"] + SPEED_BUTTONS:
			if error == "":
				error = _check_label_above(panel, "Automation:", path)
		if error == "":
			error = _check_label_above(panel, "Manual:", "%TickButton")
	panel.free()
	return error
