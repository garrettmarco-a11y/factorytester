extends RefCounted
## Tests T24 to T28 from hub/specs/main-screen.md, under "Main screen" (rules
## M1, M3, M5, M9, M11 and M12).
## Each method starting with "test_" returns "" to pass, or a message to fail.

const MAIN := preload("res://scenes/main.tscn")
const THEME := preload("res://scenes/ui/theme.tres")

const AUDIT := "Test Action: Administrative Audit"
## Places in the boxes of a new game.
const VEX_INDEX := 0
const ILLYANA_INDEX := 2
const NOBLES_INDEX := 2
const AUDIT_INDEX := 3
const TASKS_TAB_INDEX := 2

const QUESTION := ["New Game", "Are you sure you want to start a new game?", "Yes", "No"]
const PLEASE_SELECT := ["Assignment", "Please select both a subordinate and a task"]
const ASSIGNED := ["Assignment", "Courtier Illyana assigned to Test Action: Administrative Audit"]
const REFUSED := ["Assignment Failed", "Could not assign subordinate to task"]

const NEW_SUBORDINATES := [
	["Administrator Vex", "Logistics: 2D6 | Security: D3 | Intelligence: 2D3"],
	["Strategos Korrath", "Logistics: 2D3 | Security: D6+D10 | Intelligence: D6",
		"Need: Personal guard detail (not fulfilled)"],
	["Courtier Illyana", "Logistics: D6+D10 | Security: D10 | Intelligence: 2D3",
		"Need: Luxurious quarters (not fulfilled)"],
]
const NEW_TASKS := [
	["Improve Mining Operations (Logistics)", "0/15 (0.0%)",
		"Description: Increase mineral extraction efficiency"],
	["Security Patrol Schedule (Security)", "0/12 (0.0%)",
		"Description: Organize patrols to maintain order"],
	["Noble Relations (Intelligence)", "0/20 (0.0%)",
		"Description: Gather intelligence on local noble houses"],
	["Test Action: Administrative Audit (Intelligence)", "0/5 (0.0%)",
		"Description: Development test: completes after exactly five simulation ticks."],
]


func _generator() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	return rng


func _new_screen() -> Control:
	var screen: Control = MAIN.instantiate()
	screen.start(_generator())
	return screen


## Returns "" if both are equal, or a message starting with this label.
func _expect(label: String, got: Variant, expected: Variant) -> String:
	if got == expected:
		return ""
	return "%s: expected %s, got %s" % [label, expected, got]


## The first message that is not empty, or "".
func _first_error(errors: Array) -> String:
	for error in errors:
		if error != "":
			return error
	return ""


func _panel_node(screen: Control, panel: String, node: String) -> Node:
	return screen.get_node(panel).get_node(node)


func _press(screen: Control, button: String) -> void:
	_panel_node(screen, "%ClockPanel", button).pressed.emit()


func _day(screen: Control) -> String:
	return _panel_node(screen, "%StatusPanel", "%DayLabel").text


func _tribute(screen: Control) -> String:
	return _panel_node(screen, "%StatusPanel", "%TributeLabel").text


func _resources(screen: Control) -> Array:
	return ["%MaterialsLabel", "%BiologicsLabel", "%MineralsLabel"].map(
		func(label: String) -> String: return _panel_node(screen, "%ResourcesTab", label).text)


## [Play/Pause text, speed label, whether Slow, Normal and Fast are disabled].
func _clock_controls(screen: Control) -> Array:
	var panel: Node = screen.get_node("%ClockPanel")
	return [panel.get_node("%PlayPauseButton").text, panel.get_node("%SpeedLabel").text,
		panel.get_node("%SlowButton").disabled, panel.get_node("%NormalButton").disabled,
		panel.get_node("%FastButton").disabled]


## The label texts of each entry in the list of this tab.
func _entries(screen: Control, tab: String) -> Array:
	return _panel_node(screen, tab, "%List").get_children().map(
		func(entry: Node) -> Array:
			return entry.find_children("*", "Label", true, false).map(
				func(label: Node) -> String: return label.text))


func _log_text(screen: Control) -> String:
	return _panel_node(screen, "%EventsTab", "%LogText").get_parsed_text().strip_edges()


## Chooses an item the way a player does.
func _choose(screen: Control, box_path: String, index: int) -> void:
	var box: OptionButton = _panel_node(screen, "%TasksTab", box_path)
	box.select(index)
	box.item_selected.emit(index)


## What the two assignment boxes show.
func _choices(screen: Control) -> Array:
	return ["%SubordinateBox", "%TaskBox"].map(
		func(box: String) -> String: return _panel_node(screen, "%TasksTab", box).text)


## Presses Assign and returns the message. Clears the old one first, so that a
## repeated message is seen to be set again.
func _assign(screen: Control) -> Array:
	var dialog: AcceptDialog = screen.get_node("%MessageDialog")
	dialog.title = ""
	dialog.dialog_text = ""
	_panel_node(screen, "%TasksTab", "%AssignButton").pressed.emit()
	return [dialog.title, dialog.dialog_text]


func test_t24_launch() -> String:
	var screen := _new_screen()
	var tabs: TabContainer = screen.get_node("%Tabs")
	var titles := range(tabs.get_tab_count()).map(
		func(i: int) -> String: return tabs.get_tab_title(i))
	var error := _first_error([
		_expect("T24 tab titles", titles, ["Resources", "Subordinates", "Tasks", "Events Log"]),
		_expect("T24 tab nodes", tabs.get_children(), ["%ResourcesTab", "%SubordinatesTab",
			"%TasksTab", "%EventsTab"].map(func(path: String) -> Node: return screen.get_node(path))),
		_expect("T24 open tab", tabs.current_tab, 0),
		_expect("T24 day", _day(screen), "Day 1"),
		_expect("T24 tribute", _tribute(screen), "Imperial Tribute Due: 7 days (30 Materials)"),
		_expect("T24 clock controls", _clock_controls(screen),
			["Play", "Speed: Slow (paused)", true, false, false]),
		_expect("T24 resources", _resources(screen),
			["Materials: 50", "Biologics: 30", "Minerals: 20"]),
		_expect("T24 subordinates", _entries(screen, "%SubordinatesTab"), NEW_SUBORDINATES),
		_expect("T24 tasks", _entries(screen, "%TasksTab"), NEW_TASKS),
		_expect("T24 choices", _choices(screen), ["", ""]),
		_expect("T24 log", _log_text(screen), ""),
	])
	screen.free()
	return error


func test_t25_clock_table() -> String:
	var screen := _new_screen()
	var errors := []
	var dialog: AcceptDialog = screen.get_node("%MessageDialog")
	dialog.title = ""
	dialog.dialog_text = ""

	var slow_paused := ["Play", "Speed: Slow (paused)", true, false, false]
	var slow_running := ["Pause", "Speed: Slow", true, false, false]
	var normal_paused := ["Play", "Speed: Normal (paused)", false, true, false]
	var normal_running := ["Pause", "Speed: Normal", false, true, false]
	var fast_paused := ["Play", "Speed: Fast (paused)", false, false, true]
	var fast_running := ["Pause", "Speed: Fast", false, false, true]
	# Each row: name, what is done in order (a button to press, or seconds to
	# pass), the day after it, and the clock controls after it.
	var rows := [
		["paused at launch", [10.0], "Day 1", slow_paused],
		["Single Tick while paused", ["%TickButton"], "Day 2", slow_paused],
		["Play, 1.5 s", ["%PlayPauseButton", 1.5], "Day 2", slow_running],
		["Single Tick while running", ["%TickButton"], "Day 3", slow_running],
		["the wait was not restarted by Single Tick", [0.5], "Day 4", slow_running],
		["Fast restarts the wait", [1.5, "%FastButton", 0.25], "Day 4", fast_running],
		["a full wait on Fast", [0.25], "Day 5", fast_running],
		["Pause", ["%PlayPauseButton", 10.0], "Day 5", fast_paused],
		["Normal while paused", ["%NormalButton", 10.0], "Day 5", normal_paused],
		["Play at Normal, 0.5 s", ["%PlayPauseButton", 0.5], "Day 5", normal_running],
		["a full wait on Normal", [0.5], "Day 6", normal_running],
	]
	for row in rows:
		for action in row[1]:
			if action is String:
				_press(screen, action)
			else:
				screen._process(action)
		errors.append(_expect("T25 " + row[0],
			[_day(screen), _clock_controls(screen), dialog.title, dialog.dialog_text],
			[row[2], row[3], "", ""]))

	screen.free()
	return _first_error(errors)


func test_t26_new_game() -> String:
	var screen := _new_screen()
	var errors := []
	var tabs: TabContainer = screen.get_node("%Tabs")
	var dialog: ConfirmationDialog = screen.get_node("%NewGameDialog")
	_choose(screen, "%SubordinateBox", ILLYANA_INDEX)
	_choose(screen, "%TaskBox", AUDIT_INDEX)
	errors.append(_expect("T26 assign", _assign(screen), ASSIGNED))
	_press(screen, "%FastButton")
	_press(screen, "%PlayPauseButton")
	screen._process(0.5)
	screen._process(0.5)
	tabs.current_tab = TASKS_TAB_INDEX
	var old_game: GameState = screen.game

	_press(screen, "%NewGameButton")
	errors.append(_expect("T26 question",
		[dialog.title, dialog.dialog_text, dialog.ok_button_text, dialog.cancel_button_text], QUESTION))
	errors.append(_expect("T26 before the answer", _day(screen), "Day 3"))
	dialog.canceled.emit()
	errors.append(_expect("T26 No",
		[_day(screen), _clock_controls(screen), screen.game == old_game, tabs.current_tab],
		["Day 3", ["Pause", "Speed: Fast", false, false, true], true, TASKS_TAB_INDEX]))

	_press(screen, "%NewGameButton")
	dialog.confirmed.emit()
	var tasks := _entries(screen, "%TasksTab")
	var subordinates := _entries(screen, "%SubordinatesTab")
	errors.append_array([
		_expect("T26 Yes, day", _day(screen), "Day 1"),
		_expect("T26 Yes, resources", _resources(screen),
			["Materials: 50", "Biologics: 30", "Minerals: 20"]),
		_expect("T26 Yes, log", _log_text(screen), ""),
		# No "Assigned to" line in any entry.
		_expect("T26 Yes, tasks", tasks, NEW_TASKS),
		_expect("T26 Yes, nobody is working",
			subordinates.map(func(entry: Array) -> String: return entry[0]),
			["Administrator Vex", "Strategos Korrath", "Courtier Illyana"]),
		_expect("T26 Yes, clock controls", _clock_controls(screen),
			["Play", "Speed: Slow (paused)", true, false, false]),
		_expect("T26 Yes, open tab", tabs.current_tab, TASKS_TAB_INDEX),
	])
	screen._process(10.0)
	errors.append(_expect("T26 the clock stopped", _day(screen), "Day 1"))

	_press(screen, "%PlayPauseButton")
	screen._process(1.5)
	errors.append(_expect("T26 the new game runs at Slow", [_day(screen), _clock_controls(screen)],
		["Day 1", ["Pause", "Speed: Slow", true, false, false]]))
	screen._process(0.5)
	errors.append(_expect("T26 a full wait on Slow", _day(screen), "Day 2"))
	screen.free()
	return _first_error(errors)


## M3: No leaves the wait unchanged, and Yes throws it away.
func test_t26_new_game_and_the_wait() -> String:
	var screen := _new_screen()
	var errors := []
	var dialog: ConfirmationDialog = screen.get_node("%NewGameDialog")
	_press(screen, "%PlayPauseButton")
	screen._process(1.5)
	_press(screen, "%NewGameButton")
	dialog.canceled.emit()
	screen._process(0.5)
	errors.append(_expect("T26 No keeps the wait", _day(screen), "Day 2"))

	screen._process(1.5)
	_press(screen, "%NewGameButton")
	dialog.confirmed.emit()
	_press(screen, "%PlayPauseButton")
	screen._process(1.5)
	errors.append(_expect("T26 Yes throws the wait away", _day(screen), "Day 1"))
	screen._process(0.5)
	errors.append(_expect("T26 a full wait after Yes", _day(screen), "Day 2"))
	screen.free()
	return _first_error(errors)


## M1 and M5: the new game goes on with the same generator, not reseeded.
func test_t26_new_game_keeps_the_generator() -> String:
	var screen := _new_screen()
	_press(screen, "%NewGameButton")
	screen.get_node("%NewGameDialog").confirmed.emit()

	var rng := _generator()
	var first := GameState.new(rng)
	var second := GameState.new(rng)
	var got := _describe(screen.game)
	var error := _first_error([
		_expect("T26 same generator", got, _describe(second)),
		"" if got != _describe(first) else "T26 same generator: the second game equals the first",
	])
	screen.free()
	return error


func _describe(game: GameState) -> Array:
	return game.subordinates.map(func(subordinate: Subordinate) -> Array:
		return [subordinate.id, subordinate.name, str(subordinate.logistics),
			str(subordinate.security), str(subordinate.intelligence), subordinate.need])


func test_t26_new_game_keeps_the_choices() -> String:
	var screen := _new_screen()
	_choose(screen, "%SubordinateBox", ILLYANA_INDEX)
	_choose(screen, "%TaskBox", AUDIT_INDEX)
	_press(screen, "%NewGameButton")
	screen.get_node("%NewGameDialog").confirmed.emit()
	var error := _first_error([
		_expect("T26 choices kept", _choices(screen), ["Courtier Illyana", AUDIT]),
		_expect("T26 choices still work", _assign(screen), ASSIGNED),
	])
	screen.free()
	return error


func test_t27_messages() -> String:
	var screen := _new_screen()
	var errors := []

	errors.append(_expect("T27 nothing chosen", _assign(screen), PLEASE_SELECT))
	errors.append(_unchanged(screen, "T27 nothing chosen"))

	_choose(screen, "%SubordinateBox", ILLYANA_INDEX)
	errors.append(_expect("T27 no task", _assign(screen), PLEASE_SELECT))
	errors.append(_unchanged(screen, "T27 no task"))

	_choose(screen, "%TaskBox", AUDIT_INDEX)
	errors.append(_expect("T27 Illyana and the audit", _assign(screen), ASSIGNED))
	errors.append(_unchanged(screen, "T27 Illyana and the audit"))
	errors.append(_expect("T27 the Subordinates tab is refreshed",
		_entries(screen, "%SubordinatesTab")[2][0], "Courtier Illyana (Working on: %s)" % AUDIT))
	errors.append(_expect("T27 the Tasks tab is refreshed",
		_entries(screen, "%TasksTab")[3][2], "Assigned to: Courtier Illyana"))

	errors.append(_expect("T27 the same again", _assign(screen), ASSIGNED))
	errors.append(_unchanged(screen, "T27 the same again"))

	_choose(screen, "%TaskBox", NOBLES_INDEX)
	errors.append(_expect("T27 Illyana is busy", _assign(screen), REFUSED))
	errors.append(_unchanged(screen, "T27 Illyana is busy"))

	_choose(screen, "%SubordinateBox", VEX_INDEX)
	_choose(screen, "%TaskBox", AUDIT_INDEX)
	errors.append(_expect("T27 the audit is taken", _assign(screen), REFUSED))
	errors.append(_unchanged(screen, "T27 the audit is taken"))

	screen.free()
	return _first_error(errors)


## An assignment changes neither the day nor the log.
func _unchanged(screen: Control, label: String) -> String:
	return _expect(label + ", day and log",
		[_day(screen), _log_text(screen), screen.game.events_log.size()], ["Day 1", "", 0])


func test_t28_walkthrough() -> String:
	var screen := _new_screen()
	var errors := []
	_choose(screen, "%SubordinateBox", ILLYANA_INDEX)
	_choose(screen, "%TaskBox", AUDIT_INDEX)
	errors.append(_expect("T28 assign", _assign(screen), ASSIGNED))
	_press(screen, "%PlayPauseButton")

	var rows := [
		["Day 2", "Imperial Tribute Due: 6 days (30 Materials)", "1/5 (20.0%)", 51, 31, 20],
		["Day 3", "Imperial Tribute Due: 5 days (30 Materials)", "2/5 (40.0%)", 54, 32, 22],
		["Day 4", "Imperial Tribute Due: 4 days (30 Materials)", "3/5 (60.0%)", 55, 34, 24],
		["Day 5", "[!] Imperial Tribute Due: 3 days (30 Materials)", "4/5 (80.0%)", 56, 35, 24],
		["Day 6", "[!] Imperial Tribute Due: 2 days (30 Materials)", "not in the list", 58, 37, 26],
	]
	for i in rows.size():
		screen._process(2.0)
		var row: Array = rows[i]
		errors.append(_expect("T28 call %d" % (i + 1),
			[_day(screen), _tribute(screen), _audit_progress(screen), _resources(screen)],
			[row[0], row[1], row[2],
				["Materials: %d" % row[3], "Biologics: %d" % row[4], "Minerals: %d" % row[5]]]))

	errors.append(_expect("T28 log", _log_text(screen), "\n".join([
		"Day 2: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
		"Day 3: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
		"Day 4: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
		"Day 5: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
		"Day 6: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
		"Day 6: Task 'Test Action: Administrative Audit' completed!",
	])))
	errors.append(_expect("T28 Illyana is free",
		_entries(screen, "%SubordinatesTab")[2][0], "Courtier Illyana"))
	errors.append(_expect("T28 choices", _choices(screen), ["Courtier Illyana", AUDIT]))
	errors.append(_expect("T28 assign the finished task", _assign(screen), REFUSED))
	screen.free()
	return _first_error(errors)


func _audit_progress(screen: Control) -> String:
	for entry in _entries(screen, "%TasksTab"):
		if entry[0].begins_with(AUDIT):
			return entry[1]
	return "not in the list"


## M12, and the heading under "What the player sees".
func test_m12_heading_and_theme() -> String:
	var screen := _new_screen()
	var headings := screen.find_children("*", "Label", true, false).filter(
		func(label: Node) -> bool: return label.text == "GRIMDARK SYSTEM ADMIN")
	var variation: StringName = headings[0].theme_type_variation if headings.size() == 1 else &""
	var error := _first_error([
		_expect("M12 main headings", headings.size(), 1),
		_expect("M12 variation of the main heading", variation, &"HeadingLabel"),
		_expect("M12 theme of the root", screen.theme, THEME),
		_expect("M12 HeadingLabel", THEME.get_type_variation_base(&"HeadingLabel"), &"Label"),
		_expect("M12 NameLabel", THEME.get_type_variation_base(&"NameLabel"), &"Label"),
	])
	screen.free()
	return error
