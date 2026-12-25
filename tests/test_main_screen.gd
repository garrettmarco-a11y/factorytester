extends RefCounted
## Tests T24 to T28, T30 to T35, T38 to T44, T49 to T54 and T60 to T66 from
## hub/specs/main-screen.md, under "Main screen" (rules M1, M3, M5, M9 and M11 to M17).
## Each method starting with "test_" returns "" to pass, or a message to fail.

const MAIN := preload("res://scenes/main.tscn")
const THEME := preload("res://scenes/ui/theme.tres")

const AUDIT := "Test Action: Administrative Audit"
## Places in the boxes of a new game.
const VEX_INDEX := 0
const KORRATH_INDEX := 1
const ILLYANA_INDEX := 2
const QUOTA_INDEX := 0
const HARVEST_INDEX := 1
const AUDIT_INDEX := 2
const TASKS_TAB_INDEX := 2

const QUESTION := ["New Game", "Are you sure you want to start a new game?", "Yes", "No"]
const PLEASE_SELECT := ["Assignment", "Please select both a subordinate and a task"]
const ASSIGNED := ["Assignment", "Courtier Illyana assigned to Test Action: Administrative Audit"]
const REFUSED := ["Assignment Failed", "Could not assign subordinate to task"]

const VEX_ASSIGNED := ["Assignment", "Administrator Vex assigned to Foundry Quota"]
const NO_MESSAGE := ["", ""]
const GAME_OVER := ["Game Over",
	"The Imperial tribute was not paid. The game is over. Press New Game to play again."]
const FAMINE := ["Game Over",
	"The city starved. The game is over. Press New Game to play again."]
const ALERT_29 := ["Low Materials",
	"The Imperial tribute is due in 3 days. It needs 30 Materials, and you have 29."]
const ALERT_9 := ["Low Materials",
	"The Imperial tribute is due in 3 days. It needs 30 Materials, and you have 9."]
const ALERT_19_OF_40 := ["Low Materials",
	"The Imperial tribute is due in 3 days. It needs 40 Materials, and you have 19."]
const ALERT_39_OF_40 := ["Low Materials",
	"The Imperial tribute is due in 3 days. It needs 40 Materials, and you have 39."]

const ALERT_33_OF_40 := ["Low Materials",
	"The Imperial tribute is due in 3 days. It needs 40 Materials, and you have 33."]

## The first seven lines of the status panel, from top to bottom. The last three are
## in _favour_part.
const STATUS_LABELS := ["%DayLabel", "%TributeLabel", "%PopulationLabel", "%FoodLabel", "%HungerLabel",
	"%ThreatLabel", "%FreezeLabel"]
## The population and food lines, which never change in these tests.
const POPULATION_LINES := ["Population: 4,000", "Food: 4 Biologics eaten each day"]
const HUNGER_1 := "[!] Hungry Days in a Row: 1 of 3"
const HUNGER_2 := "[!] Hungry Days in a Row: 2 of 3"
const HUNGER_3 := "[!] Hungry Days in a Row: 3 of 3"

const FROZEN := "[!] Work Frozen: paying tasks will not advance on the next day"

## What _favour_part says of a button. DISABLED and ENABLED both mean that it is shown.
const HIDDEN := "hidden"
const DISABLED := "disabled"
const ENABLED := "enabled"
const EMPTY_FAVOUR_PART := ["", "", "", HIDDEN, HIDDEN, HIDDEN]
## Once Informant Network has arrived, and nothing else.
const INFORMANTS_ONLY := ["Informants: not active", "", "", HIDDEN, HIDDEN, HIDDEN]

## What _clock_controls gives in each state.
const SLOW_PAUSED := ["Play", "Speed: Slow (paused)", true, false, false]
const SLOW_RUNNING := ["Pause", "Speed: Slow", true, false, false]
const FAST_PAUSED := ["Play", "Speed: Fast (paused)", false, false, true]
const FAST_RUNNING := ["Pause", "Speed: Fast", false, false, true]
const ALL_BLOCKED := ["Play", "Speed: Slow (paused)", true, true, true]

const NEW_SUBORDINATES := [
	["Administrator Vex", "Logistics: 2D6 | Security: D3 | Intelligence: 2D3"],
	["Strategos Korrath", "Logistics: 2D3 | Security: D6+D10 | Intelligence: D6",
		"Need: Personal guard detail (not fulfilled)"],
	["Courtier Illyana", "Logistics: D6+D10 | Security: D10 | Intelligence: 2D3",
		"Need: Luxurious quarters (not fulfilled)"],
]

## The first two lines of the entry of each task that arrives during a game.
const LATER_TASKS := {
	"informants": ["Informant Network (Intelligence)", "0/10 (0.0%)"],
	"garrison": ["Court the Garrison (Intelligence)", "0/15 (0.0%)"],
	"nobles": ["Court the Noble Houses (Intelligence)", "0/20 (0.0%)"],
}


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


func _hunger(screen: Control) -> String:
	return _panel_node(screen, "%StatusPanel", "%HungerLabel").text


## The first seven status lines.
func _status(screen: Control) -> Array:
	return STATUS_LABELS.map(
		func(label: String) -> String: return _panel_node(screen, "%StatusPanel", label).text)


## The texts of the informants, soldiers and nobles lines, and then whether the
## garrison, delay and hold buttons are HIDDEN, DISABLED or ENABLED.
func _favour_part(screen: Control) -> Array:
	var part := ["%InformantsLabel", "%SoldiersLabel", "%NoblesLabel"].map(
		func(label: String) -> String: return _panel_node(screen, "%StatusPanel", label).text)
	for path in ["%GarrisonButton", "%DelayButton", "%HoldButton"]:
		var button: Button = _panel_node(screen, "%StatusPanel", path)
		if not button.visible:
			part.append(HIDDEN)
		else:
			part.append(DISABLED if button.disabled else ENABLED)
	return part


func _press_favour(screen: Control, button: String) -> void:
	_panel_node(screen, "%StatusPanel", button).pressed.emit()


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


## The entries of the Tasks tab in a new game. The descriptions come from the
## tasks, as tasks.md owns their wording.
func _new_tasks(screen: Control) -> Array:
	var entries := [
		["Foundry Quota (Logistics)", "0/15 (0.0%)", "Pays: 12 Materials"],
		["Hydroponics Harvest (Logistics)", "0/15 (0.0%)", "Pays: 12 Biologics"],
		["Test Action: Administrative Audit (Intelligence)", "0/5 (0.0%)"],
	]
	for i in entries.size():
		entries[i].append("Description: " + screen.game.tasks[i].description)
	return entries


## The entries of a new game, and after them those of the later tasks with these
## ids, in this order, with no progress and nobody assigned.
func _tasks_and_later(screen: Control, ids: Array) -> Array:
	var entries := _new_tasks(screen)
	for id in ids:
		var entry: Array = LATER_TASKS[id].duplicate()
		for task in screen.game.tasks:
			if task.id == id:
				entry.append("Description: " + task.description)
		entries.append(entry)
	return entries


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
		_expect("T24 population, food, hunger, threat and freeze", _status(screen).slice(2),
			POPULATION_LINES + ["", "", ""]),
		_expect("T24 favour part", _favour_part(screen), EMPTY_FAVOUR_PART),
		_expect("T24 clock controls", _clock_controls(screen),
			["Play", "Speed: Slow (paused)", true, false, false]),
		_expect("T24 resources", _resources(screen),
			["Materials: 50", "Biologics: 30", "Minerals: 20"]),
		_expect("T24 subordinates", _entries(screen, "%SubordinatesTab"), NEW_SUBORDINATES),
		_expect("T24 tasks", _entries(screen, "%TasksTab"), _new_tasks(screen)),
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
		_expect("T26 Yes, tasks", tasks, _new_tasks(screen)),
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
		_entries(screen, "%TasksTab")[2][2], "Assigned to: Courtier Illyana"))

	errors.append(_expect("T27 the same again", _assign(screen), ASSIGNED))
	errors.append(_unchanged(screen, "T27 the same again"))

	_choose(screen, "%TaskBox", QUOTA_INDEX)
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
		["Day 2", "Imperial Tribute Due: 6 days (30 Materials)", "1/5 (20.0%)", 51, 27, 20],
		["Day 3", "Imperial Tribute Due: 5 days (30 Materials)", "2/5 (40.0%)", 54, 25, 20],
		["Day 4", "Imperial Tribute Due: 4 days (30 Materials)", "3/5 (60.0%)", 56, 22, 22],
		["Day 5", "[!] Imperial Tribute Due: 3 days (30 Materials)", "4/5 (80.0%)", 59, 20, 22],
		["Day 6", "[!] Imperial Tribute Due: 2 days (30 Materials)", "not in the list", 61, 17, 22],
	]
	for i in rows.size():
		screen._process(2.0)
		var row: Array = rows[i]
		errors.append(_expect("T28 call %d" % (i + 1),
			[_day(screen), _tribute(screen), _audit_progress(screen), _resources(screen),
				_hunger(screen)],
			[row[0], row[1], row[2],
				["Materials: %d" % row[3], "Biologics: %d" % row[4], "Minerals: %d" % row[5]], ""]))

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


func _message(screen: Control) -> Array:
	var dialog: AcceptDialog = screen.get_node("%MessageDialog")
	return [dialog.title, dialog.dialog_text]


## The dialog keeps its last message, so clear it to see whether a new one is set.
func _clear_message(screen: Control) -> void:
	var dialog: AcceptDialog = screen.get_node("%MessageDialog")
	dialog.title = ""
	dialog.dialog_text = ""


## Whether [Play/Pause, Single Tick, Assign, New Game] are disabled. The speed
## buttons are in _clock_controls.
func _other_buttons(screen: Control) -> Array:
	return [
		_panel_node(screen, "%ClockPanel", "%PlayPauseButton").disabled,
		_panel_node(screen, "%ClockPanel", "%TickButton").disabled,
		_panel_node(screen, "%TasksTab", "%AssignButton").disabled,
		_panel_node(screen, "%ClockPanel", "%NewGameButton").disabled,
	]


func _screen_with_materials(materials: int) -> Control:
	var screen := _new_screen()
	screen.game.resources.materials = materials
	_clear_message(screen)
	return screen


func test_t30_low_materials_alert() -> String:
	var errors := []
	# Each row: Materials at the start, whether Play is used, Materials after the
	# fourth tick, the message, and the clock controls.
	var rows := [
		[20, true, 29, ALERT_29, SLOW_PAUSED],
		[20, false, 29, ALERT_29, SLOW_PAUSED],
		[21, true, 30, NO_MESSAGE, SLOW_RUNNING],
		[21, false, 30, NO_MESSAGE, SLOW_PAUSED],
	]
	for row in rows:
		var label := "T30 %d Materials, %s" % [row[0], "Play" if row[1] else "Single Tick"]
		var screen := _screen_with_materials(row[0])
		if row[1]:
			_press(screen, "%PlayPauseButton")
		for i in 4:
			if row[1]:
				screen._process(2.0)
			else:
				_press(screen, "%TickButton")
			if i < 3:
				errors.append(_expect("%s, tick %d" % [label, i + 1],
					[_day(screen), _message(screen)], ["Day %d" % (i + 2), NO_MESSAGE]))
		errors.append_array([
			_expect(label + ", day", _day(screen), "Day 5"),
			_expect(label + ", tribute", _tribute(screen),
				"[!] Imperial Tribute Due: 3 days (30 Materials)"),
			_expect(label + ", Materials", _resources(screen)[0], "Materials: %d" % row[2]),
			_expect(label + ", message", _message(screen), row[3]),
			_expect(label + ", clock controls", _clock_controls(screen), row[4]),
			_expect(label + ", other buttons", _other_buttons(screen), [false, false, false, false]),
		])
		screen.free()
	return _first_error(errors)


func test_t31_alert_once_per_tribute() -> String:
	var screen := _screen_with_materials(20)
	screen.game.resources.biologics = 1000
	var errors := []
	var state := func() -> Array:
		return [_day(screen), _tribute(screen), _resources(screen)[0], _message(screen)]
	var three_days := "[!] Imperial Tribute Due: 3 days (30 Materials)"
	_press(screen, "%FastButton")
	_press(screen, "%PlayPauseButton")
	for i in 4:
		screen._process(0.5)
	errors.append(_expect("T31 the alert", [state.call(), _clock_controls(screen)],
		[["Day 5", three_days, "Materials: 29", ALERT_29], FAST_PAUSED]))
	_clear_message(screen)

	screen._process(10.0)
	errors.append(_expect("T31 the clock is paused", state.call(),
		["Day 5", three_days, "Materials: 29", NO_MESSAGE]))

	_choose(screen, "%SubordinateBox", ILLYANA_INDEX)
	_choose(screen, "%TaskBox", AUDIT_INDEX)
	_assign(screen)
	errors.append(_expect("T31 assign", state.call(),
		["Day 5", three_days, "Materials: 29", ASSIGNED]))
	_clear_message(screen)
	# An alert behind the assignment message would come now.
	screen.show_waiting_message()
	errors.append(_expect("T31 only the assignment message", _message(screen), NO_MESSAGE))

	_press(screen, "%PlayPauseButton")
	errors.append(_expect("T31 Play does not bring the alert", _message(screen), NO_MESSAGE))
	var rows := [
		["Day 6", "[!] Imperial Tribute Due: 2 days (30 Materials)", "Materials: 31", NO_MESSAGE],
		["Day 7", "[!] Imperial Tribute Due: 1 day (30 Materials)", "Materials: 32", NO_MESSAGE],
		["Day 8", "Imperial Tribute Due: 10 days (40 Materials)", "Materials: 5", NO_MESSAGE],
	]
	for row in rows:
		screen._process(0.5)
		errors.append(_expect("T31 " + row[0], [state.call(), _clock_controls(screen)],
			[row, FAST_RUNNING]))

	for i in 6:
		screen._process(0.5)
		errors.append(_expect("T31 no alert on day %d" % (i + 9), _message(screen), NO_MESSAGE))
	errors.append(_expect("T31 Day 14", [state.call(), _clock_controls(screen)],
		[["Day 14", "Imperial Tribute Due: 4 days (40 Materials)", "Materials: 18", NO_MESSAGE],
		FAST_RUNNING]))
	screen._process(0.5)
	errors.append(_expect("T31 the next tribute", [state.call(), _clock_controls(screen)],
		[["Day 15", "[!] Imperial Tribute Due: 3 days (40 Materials)", "Materials: 19",
		ALERT_19_OF_40], FAST_PAUSED]))
	screen.free()
	return _first_error(errors)


## The steps of T32 up to the end of the game. Adds what went wrong to errors.
func _play_to_game_over(errors: Array) -> Control:
	var screen := _screen_with_materials(0)
	for i in 3:
		_press(screen, "%TickButton")
	_choose(screen, "%SubordinateBox", ILLYANA_INDEX)
	_choose(screen, "%TaskBox", AUDIT_INDEX)
	errors.append(_expect("T32 assign", _assign(screen), ASSIGNED))
	_press(screen, "%PlayPauseButton")
	screen._process(2.0)
	errors.append(_expect("T32 the alert", [_day(screen), _message(screen)], ["Day 5", ALERT_9]))
	_clear_message(screen)
	_press(screen, "%PlayPauseButton")
	screen._process(2.0)
	screen._process(2.0)
	errors.append(_expect("T32 the day before", [_day(screen), _message(screen)],
		["Day 7", NO_MESSAGE]))
	screen._process(2.0)
	return screen


func test_t32_game_over() -> String:
	var errors := []
	var screen := _play_to_game_over(errors)
	errors.append_array([
		_expect("T32 day", _day(screen), "Day 8"),
		_expect("T32 tribute", _tribute(screen), "[!] Imperial Tribute Due: 0 days (30 Materials)"),
		_expect("T32 resources", _resources(screen),
			["Materials: 15", "Biologics: 12", "Minerals: 24"]),
		_expect("T32 hunger", _hunger(screen), ""),
		_expect("T32 message", _message(screen), GAME_OVER),
		_expect("T32 clock controls", _clock_controls(screen), ALL_BLOCKED),
		_expect("T32 other buttons", _other_buttons(screen), [true, true, true, false]),
		_expect("T32 the audit", _entries(screen, "%TasksTab")[2].slice(0, 3),
			[AUDIT + " (Intelligence)", "4/5 (80.0%)", "Assigned to: Courtier Illyana"]),
		_expect("T32 log", _log_text(screen), "\n".join([
			"Day 5: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
			"Day 6: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
			"Day 7: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
			"Day 8: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
			"Day 8: WARNING: Failed to pay Imperial tribute! Consequences incoming...",
		])),
	])
	_clear_message(screen)
	screen.show_waiting_message()
	errors.append(_expect("T32 only one message", _message(screen), NO_MESSAGE))
	screen.free()
	return _first_error(errors)


## The fields of the threat, or an empty list for none.
func _threat(game: GameState) -> Array:
	if game.threat == null:
		return []
	return [game.threat.kind, game.threat.is_large, game.threat.days_left, game.threat.riot_days]


## Everything a blocked press could wrongly change, as one value.
func _blocked_state(screen: Control) -> Array:
	var game: GameState = screen.game
	return [_status(screen), _favour_part(screen), _resources(screen), _log_text(screen),
		_entries(screen, "%SubordinatesTab"), _entries(screen, "%TasksTab"),
		_clock_controls(screen), _other_buttons(screen),
		game.day, game.resources.materials, game.resources.biologics, game.resources.minerals,
		game.population.size, game.population.hungry_days, game.population.starved,
		_threat(game), game.frozen_days, game.informant_days, game.soldiers_favours,
		game.nobles_favours, game.tribute.days_until_due, game.tribute.is_delayed, game.tribute.is_held,
		game.subordinates.map(func(each: Subordinate) -> int: return each.injured_days),
		game.events_log.duplicate(), game.rng.state, screen.clock.speed, screen.clock.running,
		_message(screen)]


## The steps of T33, going on from a game that is over (T32 or T40). Adds what went wrong to errors.
func _press_blocked_controls(screen: Control, errors: Array) -> void:
	_choose(screen, "%SubordinateBox", VEX_INDEX)
	_choose(screen, "%TaskBox", QUOTA_INDEX)
	_press_blocked_buttons(screen, errors)


## The presses of T33, with the boxes left as they are.
func _press_blocked_buttons(screen: Control, errors: Array) -> void:
	_clear_message(screen)
	var before := _blocked_state(screen)
	for button in ["%PlayPauseButton", "%SlowButton", "%NormalButton", "%FastButton",
			"%TickButton", "%AssignButton", "%GarrisonButton", "%DelayButton", "%HoldButton"]:
		if button == "%AssignButton":
			_panel_node(screen, "%TasksTab", button).pressed.emit()
		elif button in ["%GarrisonButton", "%DelayButton", "%HoldButton"]:
			_press_favour(screen, button)
		else:
			_press(screen, button)
		# Before any time passes, as a pause could hide a clock that had started.
		errors.append(_expect("T33 %s, at once" % button, _blocked_state(screen), before))
		screen._process(10.0)
		errors.append(_expect("T33 %s, later" % button, _blocked_state(screen), before))
	screen.show_waiting_message()
	errors.append(_expect("T33 nothing waits", _message(screen), NO_MESSAGE))


func test_t33_blocked_controls() -> String:
	var errors := []
	var screen := _play_to_game_over(errors)
	_press_blocked_controls(screen, errors)
	screen.free()
	return _first_error(errors)


## M13: an ignored press refreshes nothing, so texts changed by hand stay.
func test_t33_blocked_controls_refresh_nothing() -> String:
	var errors := []
	var screen := _play_to_game_over(errors)
	var day: Label = _panel_node(screen, "%StatusPanel", "%DayLabel")
	var speed: Label = _panel_node(screen, "%ClockPanel", "%SpeedLabel")
	day.text = "untouched"
	speed.text = "untouched"
	_press_blocked_controls(screen, errors)
	errors.append(_expect("T33 no refresh", [day.text, speed.text], ["untouched", "untouched"]))
	screen.free()
	return _first_error(errors)


func test_t34_new_game_after_game_over() -> String:
	var errors := []
	var screen := _play_to_game_over(errors)
	_press_blocked_controls(screen, errors)
	var dialog: ConfirmationDialog = screen.get_node("%NewGameDialog")

	_press(screen, "%NewGameButton")
	dialog.canceled.emit()
	errors.append(_expect("T34 No", [_day(screen), _clock_controls(screen), _other_buttons(screen)],
		["Day 8", ALL_BLOCKED, [true, true, true, false]]))

	_press(screen, "%NewGameButton")
	dialog.confirmed.emit()
	errors.append_array([
		_expect("T34 Yes", [_day(screen), _resources(screen)[0], _log_text(screen)],
			["Day 1", "Materials: 50", ""]),
		_expect("T34 Yes, clock controls", _clock_controls(screen), SLOW_PAUSED),
		_expect("T34 Yes, other buttons", _other_buttons(screen), [false, false, false, false]),
		_expect("T34 Yes, no message", _message(screen), NO_MESSAGE),
		_expect("T34 Assign", _assign(screen), VEX_ASSIGNED),
	])
	_press(screen, "%PlayPauseButton")
	screen._process(2.0)
	errors.append(_expect("T34 Play", [_day(screen), _clock_controls(screen)],
		["Day 2", SLOW_RUNNING]))
	_press(screen, "%TickButton")
	errors.append(_expect("T34 Single Tick", _day(screen), "Day 3"))
	_press(screen, "%FastButton")
	errors.append(_expect("T34 Fast", _clock_controls(screen), FAST_RUNNING))
	screen.free()
	return _first_error(errors)


## The start of each row of T35: the next tick brings the alert.
func _screen_before_the_alert() -> Control:
	var screen := _screen_with_materials(20)
	for i in 3:
		_press(screen, "%TickButton")
	return screen


func test_t35_alert_behind_the_question() -> String:
	var screen := _screen_before_the_alert()
	var errors := []
	screen.get_node("%NewGameDialog").visible = true
	_press(screen, "%TickButton")
	# M15: the screen behind shows the tick and the paused clock at once.
	errors.append(_expect("T35 question open", [_message(screen), _day(screen), _clock_controls(screen)],
		[NO_MESSAGE, "Day 5", SLOW_PAUSED]))
	screen.get_node("%NewGameDialog").visible = false
	screen.show_waiting_message()
	errors.append(_expect("T35 question closed", _message(screen), ALERT_29))
	_clear_message(screen)
	screen.show_waiting_message()
	errors.append(_expect("T35 the alert comes once", _message(screen), NO_MESSAGE))
	screen.free()
	return _first_error(errors)


func test_t35_alert_behind_a_message() -> String:
	var screen := _screen_before_the_alert()
	var errors := []
	_assign(screen)
	screen.get_node("%MessageDialog").visible = true
	_press(screen, "%TickButton")
	errors.append(_expect("T35 message open", [_message(screen), _day(screen)],
		[PLEASE_SELECT, "Day 5"]))
	screen.get_node("%MessageDialog").visible = false
	screen.show_waiting_message()
	errors.append(_expect("T35 message closed", _message(screen), ALERT_29))
	screen.free()
	return _first_error(errors)


func test_t35_new_game_throws_the_alert_away() -> String:
	var screen := _screen_before_the_alert()
	var dialog: ConfirmationDialog = screen.get_node("%NewGameDialog")
	dialog.visible = true
	_press(screen, "%TickButton")
	dialog.visible = false
	dialog.confirmed.emit()
	screen.show_waiting_message()
	var error := _expect("T35 Yes", [_message(screen), _day(screen)], [NO_MESSAGE, "Day 1"])
	screen.free()
	return error


func test_t35_famine_behind_the_question() -> String:
	var screen := _new_screen()
	var errors := []
	var question: ConfirmationDialog = screen.get_node("%NewGameDialog")
	screen.game.resources.biologics = 0
	_clear_message(screen)
	for i in 2:
		_press(screen, "%TickButton")
	question.visible = true
	_press(screen, "%TickButton")
	errors.append(_expect("T35 famine, question open", [_message(screen), _day(screen)],
		[NO_MESSAGE, "Day 4"]))
	question.visible = false
	screen.show_waiting_message()
	errors.append(_expect("T35 famine, question closed", _message(screen), FAMINE))
	screen.free()
	return _first_error(errors)


## M15: several waiting messages come one at a time, oldest first.
func test_m15_oldest_first() -> String:
	var screen := _screen_before_the_alert()
	var errors := []
	var question: ConfirmationDialog = screen.get_node("%NewGameDialog")
	question.visible = true
	_press(screen, "%TickButton")
	_assign(screen)
	errors.append(_expect("M15 both wait", _message(screen), NO_MESSAGE))
	question.visible = false
	for expected in [ALERT_29, PLEASE_SELECT, NO_MESSAGE]:
		_clear_message(screen)
		screen.show_waiting_message()
		errors.append(_expect("M15 in order", _message(screen), expected))
	screen.free()
	return _first_error(errors)


## The headless tests cannot see these work, as nothing is sent outside the tree.
func test_m15_dialogs_are_connected_deferred() -> String:
	var screen := _new_screen()
	var errors := []
	for path in ["%MessageDialog", "%NewGameDialog"]:
		var flags: Array = screen.get_node(path).visibility_changed.get_connections().filter(
			func(connection: Dictionary) -> bool:
				return connection.callable == screen.show_waiting_message
		).map(func(connection: Dictionary) -> int: return connection.flags & CONNECT_DEFERRED)
		errors.append(_expect("M15 connection of " + path, flags, [CONNECT_DEFERRED]))
	screen.free()
	return _first_error(errors)


func _resource_texts(materials: int, biologics: int, minerals: int) -> Array:
	return ["Materials: %d" % materials, "Biologics: %d" % biologics, "Minerals: %d" % minerals]


## The entries of the Tasks tab in a new game, but with this progress text and
## this "Assigned to" line in the entry at this place.
func _tasks_with(screen: Control, index: int, progress: String, assigned: String) -> Array:
	var entries := _new_tasks(screen)
	entries[index][1] = progress
	entries[index].insert(3, assigned)
	return entries


func test_t38_payout_and_the_same_pair_again() -> String:
	var screen := _new_screen()
	var errors := []
	var vex := "Assigned to: Administrator Vex"
	var state := func() -> Array:
		return [_day(screen), _entries(screen, "%TasksTab"), _resources(screen), _message(screen)]
	_choose(screen, "%SubordinateBox", VEX_INDEX)
	_choose(screen, "%TaskBox", QUOTA_INDEX)
	errors.append(_expect("T38 assign", _assign(screen), VEX_ASSIGNED))
	_clear_message(screen)

	_press(screen, "%TickButton")
	errors.append(_expect("T38 Day 2", state.call(), ["Day 2",
		_tasks_with(screen, QUOTA_INDEX, "7/15 (46.7%)", vex), _resource_texts(51, 28, 20), NO_MESSAGE]))
	_press(screen, "%TickButton")
	errors.append(_expect("T38 Day 3", state.call(), ["Day 3",
		_tasks_with(screen, QUOTA_INDEX, "12/15 (80.0%)", vex), _resource_texts(53, 26, 22), NO_MESSAGE]))
	_press(screen, "%TickButton")
	errors.append(_expect("T38 Day 4", state.call(),
		["Day 4", _new_tasks(screen), _resource_texts(67, 24, 24), NO_MESSAGE]))
	var log_lines := [
		"Day 2: Administrator Vex made 7 progress on Foundry Quota",
		"Day 3: Administrator Vex made 5 progress on Foundry Quota",
		"Day 4: Administrator Vex made 5 progress on Foundry Quota",
		"Day 4: Task 'Foundry Quota' completed! +12 Materials.",
	]
	errors.append_array([
		_expect("T38 everyone is free", _entries(screen, "%SubordinatesTab"), NEW_SUBORDINATES),
		_expect("T38 choices", _choices(screen), ["Administrator Vex", "Foundry Quota"]),
		_expect("T38 log", _log_text(screen), "\n".join(log_lines)),
		_expect("T38 assign again", _assign(screen), VEX_ASSIGNED),
		_expect("T38 assigned again", _entries(screen, "%TasksTab"),
			_tasks_with(screen, QUOTA_INDEX, "0/15 (0.0%)", vex)),
	])
	_clear_message(screen)

	_press(screen, "%TickButton")
	errors.append(_expect("T38 Day 5", [_day(screen), _entries(screen, "%TasksTab"), _message(screen)],
		["Day 5", _tasks_with(screen, QUOTA_INDEX, "7/15 (46.7%)", vex), NO_MESSAGE]))
	_press(screen, "%TickButton")
	errors.append(_expect("T38 Day 6", state.call(),
		["Day 6", _new_tasks(screen), _resource_texts(83, 20, 26), NO_MESSAGE]))
	log_lines.append_array([
		"Day 5: Administrator Vex made 7 progress on Foundry Quota",
		"Day 6: Administrator Vex made 11 progress on Foundry Quota",
		"Day 6: Task 'Foundry Quota' completed! +12 Materials.",
	])
	errors.append(_expect("T38 log at the end", _log_text(screen), "\n".join(log_lines)))
	screen.free()
	return _first_error(errors)


func test_t39_three_subordinates_on_one_task() -> String:
	var screen := _new_screen()
	var errors := []
	_choose(screen, "%TaskBox", QUOTA_INDEX)
	for row in [[KORRATH_INDEX, "Strategos Korrath"], [ILLYANA_INDEX, "Courtier Illyana"],
			[VEX_INDEX, "Administrator Vex"]]:
		_choose(screen, "%SubordinateBox", row[0])
		errors.append(_expect("T39 assign " + row[1], _assign(screen),
			["Assignment", row[1] + " assigned to Foundry Quota"]))
	errors.append_array([
		_expect("T39 tasks", _entries(screen, "%TasksTab"), _tasks_with(screen, QUOTA_INDEX,
			"0/15 (0.0%)", "Assigned to: Strategos Korrath, Courtier Illyana, Administrator Vex")),
		_expect("T39 all three are working",
			_entries(screen, "%SubordinatesTab").map(func(entry: Array) -> String: return entry[0]),
			["Administrator Vex (Working on: Foundry Quota)",
			"Strategos Korrath (Working on: Foundry Quota)",
			"Courtier Illyana (Working on: Foundry Quota)"]),
	])
	_clear_message(screen)

	_press(screen, "%TickButton")
	errors.append_array([
		_expect("T39 the payout", [_day(screen), _resources(screen), _message(screen)],
			["Day 2", _resource_texts(63, 28, 21), NO_MESSAGE]),
		_expect("T39 tasks after the payout", _entries(screen, "%TasksTab"), _new_tasks(screen)),
		_expect("T39 everyone is free", _entries(screen, "%SubordinatesTab"), NEW_SUBORDINATES),
		_expect("T39 log", _log_text(screen), "\n".join([
			"Day 2: Strategos Korrath made 4 progress on Foundry Quota",
			"Day 2: Courtier Illyana made 14 progress on Foundry Quota",
			"Day 2: Task 'Foundry Quota' completed! +12 Materials.",
		])),
		_expect("T39 assign again", _assign(screen), VEX_ASSIGNED),
		_expect("T39 Vex alone", _entries(screen, "%TasksTab"),
			_tasks_with(screen, QUOTA_INDEX, "0/15 (0.0%)", "Assigned to: Administrator Vex")),
	])
	screen.free()
	return _first_error(errors)


## The steps of T40 up to the famine. Adds what went wrong to errors.
func _play_to_famine(errors: Array) -> Control:
	var screen := _new_screen()
	_clear_message(screen)
	_press(screen, "%PlayPauseButton")
	for i in 11:
		screen._process(2.0)
		errors.append(_expect("T40 call %d" % (i + 1), [_day(screen), _hunger(screen), _message(screen)],
			["Day %d" % (i + 2), "", NO_MESSAGE]))
	var rows := [
		["Day 13", "", _resource_texts(47, 1, 29), NO_MESSAGE, SLOW_RUNNING],
		["Day 14", HUNGER_1, _resource_texts(48, 0, 29), NO_MESSAGE, SLOW_RUNNING],
		["Day 15", HUNGER_2, _resource_texts(49, 0, 30), NO_MESSAGE, SLOW_RUNNING],
		["Day 16", HUNGER_3, _resource_texts(52, 0, 31), FAMINE, ALL_BLOCKED],
	]
	for row in rows:
		screen._process(2.0)
		errors.append(_expect("T40 " + row[0], [_day(screen), _hunger(screen), _resources(screen),
			_message(screen), _clock_controls(screen)], row))
	return screen


func test_t40_game_over_by_famine() -> String:
	var errors := []
	var screen := _play_to_famine(errors)
	errors.append_array([
		_expect("T40 status", _status(screen),
			["Day 16", "[!] Imperial Tribute Due: 2 days (40 Materials)"] + POPULATION_LINES
				+ [HUNGER_3, "", ""]),
		_expect("T40 favour part", _favour_part(screen),
			["", "", "Nobles' Favours: 0 of 2", HIDDEN, DISABLED, DISABLED]),
		_expect("T40 other buttons", _other_buttons(screen), [true, true, true, false]),
		_expect("T40 tasks", _entries(screen, "%TasksTab"), _tasks_and_later(screen, ["nobles"])),
		_expect("T40 log", _log_text(screen), "\n".join([
			"Day 8: Imperial tribute of 30 Materials paid.",
			"Day 8: NEW TASK: Court the Noble Houses is now available.",
			"Day 14: The city went hungry. It needed 4 Biologics and had 2.",
			"Day 14: Heretic cell discovered in the manufacturing district.",
			"Day 15: The city went hungry. It needed 4 Biologics and had 2.",
			"Day 16: The city went hungry. It needed 4 Biologics and had 1.",
			"Day 16: FAMINE: The city has starved.",
		])),
	])
	_clear_message(screen)
	screen.show_waiting_message()
	errors.append(_expect("T40 only one message", _message(screen), NO_MESSAGE))
	screen.free()
	return _first_error(errors)


func test_t41_blocked_controls_and_new_game_after_famine() -> String:
	var errors := []
	var screen := _play_to_famine(errors)
	_press_blocked_controls(screen, errors)
	var dialog: ConfirmationDialog = screen.get_node("%NewGameDialog")

	_press(screen, "%NewGameButton")
	dialog.canceled.emit()
	errors.append(_expect("T41 No", [_day(screen), _clock_controls(screen), _other_buttons(screen)],
		["Day 16", ALL_BLOCKED, [true, true, true, false]]))

	_press(screen, "%NewGameButton")
	dialog.confirmed.emit()
	screen.show_waiting_message()
	errors.append_array([
		_expect("T41 Yes, status", _status(screen),
			["Day 1", "Imperial Tribute Due: 7 days (30 Materials)"] + POPULATION_LINES + ["", "", ""]),
		_expect("T41 Yes, favour part", _favour_part(screen), EMPTY_FAVOUR_PART),
		_expect("T41 Yes, resources", _resources(screen), _resource_texts(50, 30, 20)),
		_expect("T41 Yes, log", _log_text(screen), ""),
		_expect("T41 Yes, tasks", _entries(screen, "%TasksTab"), _new_tasks(screen)),
		_expect("T41 Yes, clock controls", _clock_controls(screen), SLOW_PAUSED),
		_expect("T41 Yes, other buttons", _other_buttons(screen), [false, false, false, false]),
		_expect("T41 Yes, no message", _message(screen), NO_MESSAGE),
		_expect("T41 Assign", _assign(screen), VEX_ASSIGNED),
	])
	_press(screen, "%PlayPauseButton")
	screen._process(2.0)
	errors.append(_expect("T41 Play", _day(screen), "Day 2"))
	screen.free()
	return _first_error(errors)


func test_t42_a_full_meal_clears_the_hunger_line() -> String:
	var screen := _new_screen()
	var errors := []
	for i in 13:
		_press(screen, "%TickButton")
	errors.append(_expect("T42 before", [_day(screen), _hunger(screen)], ["Day 14", HUNGER_1]))
	_choose(screen, "%SubordinateBox", VEX_INDEX)
	_choose(screen, "%TaskBox", HARVEST_INDEX)
	errors.append(_expect("T42 assign", _assign(screen),
		["Assignment", "Administrator Vex assigned to Hydroponics Harvest"]))
	_clear_message(screen)
	var rows := [
		["Day 15", HUNGER_2, "10/15 (66.7%)", _resource_texts(50, 0, 29), NO_MESSAGE],
		["Day 16", "", "0/15 (0.0%)", _resource_texts(53, 10, 30), NO_MESSAGE],
	]
	for row in rows:
		_press(screen, "%TickButton")
		errors.append(_expect("T42 " + row[0], [_day(screen), _hunger(screen),
			_entries(screen, "%TasksTab")[HARVEST_INDEX][1], _resources(screen), _message(screen)], row))
	errors.append(_expect("T42 end of the log", Array(_log_text(screen).split("\n")).slice(-4), [
		"Day 15: Administrator Vex made 10 progress on Hydroponics Harvest",
		"Day 15: The city went hungry. It needed 4 Biologics and had 1.",
		"Day 16: Administrator Vex made 10 progress on Hydroponics Harvest",
		"Day 16: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	]))
	screen.free()
	return _first_error(errors)


func test_t43_alert_for_the_second_tribute() -> String:
	var errors := []
	# Each row: Materials at the start, whether Play is used, Materials after the
	# last tick, the message, and the clock controls.
	var rows := [
		[40, true, 39, ALERT_39_OF_40, SLOW_PAUSED],
		[40, false, 39, ALERT_39_OF_40, SLOW_PAUSED],
		[41, true, 40, NO_MESSAGE, SLOW_RUNNING],
		[41, false, 40, NO_MESSAGE, SLOW_PAUSED],
	]
	for row in rows:
		var label := "T43 %d Materials, %s" % [row[0], "Play" if row[1] else "Single Tick"]
		var screen := _screen_with_materials(row[0])
		screen.game.resources.biologics = 1000
		if row[1]:
			_press(screen, "%PlayPauseButton")
		for i in 14:
			if row[1]:
				screen._process(2.0)
			else:
				_press(screen, "%TickButton")
			if i < 13:
				errors.append(_expect("%s, tick %d" % [label, i + 1],
					[_day(screen), _message(screen)], ["Day %d" % (i + 2), NO_MESSAGE]))
		errors.append(_expect(label, [_day(screen), _tribute(screen), _resources(screen)[0],
			_message(screen), _clock_controls(screen)],
			["Day 15", "[!] Imperial Tribute Due: 3 days (40 Materials)", "Materials: %d" % row[2],
			row[3], row[4]]))
		screen.free()
	return _first_error(errors)


func test_t44_famine_on_a_day_with_something_else() -> String:
	var errors := []
	# Each row: days until due before the tick, the tribute line after it, and
	# whether the simulation says that the alert is due.
	var rows := [
		[4, "[!] Imperial Tribute Due: 3 days (30 Materials)", true],
		[1, "[!] Imperial Tribute Due: 0 days (30 Materials)", false],
	]
	for row in rows:
		var label := "T44 %d days before" % row[0]
		var screen := _screen_with_materials(0)
		var game: GameState = screen.game
		game.population.hungry_days = 2
		game.resources.biologics = 0
		game.tribute.days_until_due = row[0]
		_press(screen, "%TickButton")
		errors.append_array([
			_expect(label, [_day(screen), _tribute(screen), _message(screen)], ["Day 2", row[1], FAMINE]),
			_expect(label + ", alert due", game.tribute.is_low_materials_alert(game.resources), row[2]),
			_expect(label + ", tribute lines in the log", game.events_log.filter(
				func(line: String) -> bool: return line.containsn("tribute")), []),
		])
		_clear_message(screen)
		screen.show_waiting_message()
		errors.append(_expect(label + ", no second message", _message(screen), NO_MESSAGE))
		screen.free()
	return _first_error(errors)


## A new screen whose days depend on this seed ("day seed" in the spec).
func _screen_with_day_seed(day_seed: int) -> Control:
	var screen := _new_screen()
	screen.game.rng.seed = day_seed
	_clear_message(screen)
	return screen


## One tick, by the clock if it runs and by hand if not. The tick must set no
## message and leave the clock controls alone (M16).
func _quiet_tick(screen: Control, label: String) -> String:
	_clear_message(screen)
	var before := _clock_controls(screen)
	if screen.clock.running:
		screen._process(2.0)
	else:
		_press(screen, "%TickButton")
	return _expect(label + ", message and clock controls after the tick",
		[_message(screen), _clock_controls(screen)], [NO_MESSAGE, before])


## The names in one of the two assignment boxes.
func _names_in(screen: Control, box_path: String) -> Array:
	var box: OptionButton = _panel_node(screen, "%TasksTab", box_path)
	return range(box.item_count).map(func(i: int) -> String: return box.get_item_text(i))


func _choose_names(screen: Control, subordinate: String, task: String) -> void:
	_choose(screen, "%SubordinateBox", _names_in(screen, "%SubordinateBox").find(subordinate))
	_choose(screen, "%TaskBox", _names_in(screen, "%TaskBox").find(task))


## Chooses both by name and presses Assign. Returns the message.
func _assign_names(screen: Control, subordinate: String, task: String) -> Array:
	_choose_names(screen, subordinate, task)
	return _assign(screen)


func _assigned(subordinate: String, task: String) -> Array:
	return ["Assignment", "%s assigned to %s" % [subordinate, task]]


## [threat line, freeze line].
func _threat_and_freeze(screen: Control) -> Array:
	return _status(screen).slice(5)


## [progress, "Assigned to" line or ""] of this task in the list, or an empty list
## if it is not there.
func _work_on(screen: Control, task: String) -> Array:
	for entry in _entries(screen, "%TasksTab"):
		if entry[0].begins_with(task + " ("):
			var workers: Array = entry.filter(
				func(line: String) -> bool: return line.begins_with("Assigned to:"))
			return [entry[1], "\n".join(workers)]
	return []


## The first line of each entry in the Subordinates tab.
func _first_lines(screen: Control) -> Array:
	return _entries(screen, "%SubordinatesTab").map(func(entry: Array) -> String: return entry[0])


## [number of choices, selected, text] of the task box.
func _task_box(screen: Control) -> Array:
	var box: OptionButton = _panel_node(screen, "%TasksTab", "%TaskBox")
	return [box.item_count, box.selected, box.text]


func test_t49_a_threat_forms() -> String:
	var errors := []
	# Each row: day seed, the threat as the log writes it, days until it strikes, name
	# and progress of the response task, and the resources.
	var rows := [
		[63, "small underhive gang raid", 3, "Stop the Gang Raid (Security)", "0/12 (0.0%)", [52, 27, 20]],
		[24, "large underhive gang raid", 4, "Stop the Gang Raid (Security)", "0/24 (0.0%)", [51, 28, 21]],
		[85, "small outland bandit raid", 3, "Stop the Bandit Raid (Security)", "0/12 (0.0%)", [51, 27, 21]],
		[2, "large outland bandit raid", 4, "Stop the Bandit Raid (Security)", "0/24 (0.0%)", [52, 28, 20]],
		[18, "small riot", 3, "Put Down the Riot (Security)", "0/12 (0.0%)", [51, 27, 21]],
		[480, "large riot", 4, "Put Down the Riot (Security)", "0/24 (0.0%)", [51, 27, 20]],
	]
	for row in rows:
		var label := "T49 day seed %d" % row[0]
		var screen := _screen_with_day_seed(row[0])
		_press(screen, "%PlayPauseButton")
		errors.append(_quiet_tick(screen, label))
		var tasks := _tasks_and_later(screen, ["informants"])
		tasks.insert(3, [row[3], row[4], "Description: " + screen.game.tasks[3].description])
		errors.append_array([
			_expect(label + ", day", _day(screen), "Day 2"),
			_expect(label + ", threat and freeze lines", _threat_and_freeze(screen),
				["[!] Threat: %s, strikes in %d days" % [row[1], row[2]], ""]),
			_expect(label + ", favour part", _favour_part(screen), INFORMANTS_ONLY),
			_expect(label + ", tasks", _entries(screen, "%TasksTab"), tasks),
			_expect(label + ", task box", _task_box(screen), [5, -1, ""]),
			_expect(label + ", resources", _resources(screen), _resource_texts.callv(row[5])),
			_expect(label + ", log", _log_text(screen), "\n".join([
				"Day 2: THREAT: A %s is forming. It strikes in %d days." % [row[1], row[2]],
				"Day 2: NEW TASK: Informant Network is now available.",
			])),
			_expect(label + ", clock controls", _clock_controls(screen), SLOW_RUNNING),
		])
		screen.free()
	return _first_error(errors)


func test_t50_moving_busy_subordinates_and_a_threat_averted() -> String:
	var errors := []
	var screen := _screen_with_day_seed(118)
	var raid := "[!] Threat: small outland bandit raid, strikes in "
	var response := "Stop the Bandit Raid"
	var vex := "Administrator Vex"
	var korrath := "Strategos Korrath"
	var state := func() -> Array:
		return [_day(screen), _threat_and_freeze(screen), _work_on(screen, "Foundry Quota"),
			_work_on(screen, response)]

	errors.append(_quiet_tick(screen, "T50 Day 2"))
	errors.append(_expect("T50 Day 2", [_day(screen), _threat_and_freeze(screen)],
		["Day 2", [raid + "3 days", ""]]))
	for subordinate in [korrath, vex]:
		errors.append(_expect("T50 %s to the quota" % subordinate,
			_assign_names(screen, subordinate, "Foundry Quota"), _assigned(subordinate, "Foundry Quota")))

	errors.append(_quiet_tick(screen, "T50 Day 3"))
	errors.append(_expect("T50 Day 3", state.call(), ["Day 3", [raid + "2 days", ""],
		["7/15 (46.7%)", "Assigned to: Strategos Korrath, Administrator Vex"], ["0/12 (0.0%)", ""]]))

	errors.append_array([
		_expect("T50 move Korrath", _assign_names(screen, korrath, response), _assigned(korrath, response)),
		_expect("T50 after moving Korrath", state.call(), ["Day 3", [raid + "2 days", ""],
			["7/15 (46.7%)", "Assigned to: Administrator Vex"],
			["0/12 (0.0%)", "Assigned to: Strategos Korrath"]]),
		_expect("T50 subordinates after moving Korrath", _first_lines(screen),
			["Administrator Vex (Working on: Foundry Quota)",
			"Strategos Korrath (Working on: Stop the Bandit Raid)", "Courtier Illyana"]),
	])

	errors.append(_quiet_tick(screen, "T50 Day 4"))
	errors.append(_expect("T50 Day 4", state.call(), ["Day 4", [raid + "1 day", ""],
		["12/15 (80.0%)", "Assigned to: Administrator Vex"],
		["4/12 (33.3%)", "Assigned to: Strategos Korrath"]]))

	errors.append_array([
		_expect("T50 move Vex", _assign_names(screen, vex, response), _assigned(vex, response)),
		_expect("T50 after moving Vex", state.call(), ["Day 4", [raid + "1 day", ""],
			["12/15 (80.0%)", ""],
			["4/12 (33.3%)", "Assigned to: Strategos Korrath, Administrator Vex"]]),
		_expect("T50 subordinates after moving Vex", _first_lines(screen),
			["Administrator Vex (Working on: Stop the Bandit Raid)",
			"Strategos Korrath (Working on: Stop the Bandit Raid)", "Courtier Illyana"]),
	])

	errors.append(_quiet_tick(screen, "T50 Day 5"))
	errors.append_array([
		_expect("T50 Day 5", state.call(), ["Day 5", ["", ""], ["12/15 (80.0%)", ""], []]),
		_expect("T50 resources", _resources(screen), _resource_texts(59, 20, 22)),
		_expect("T50 subordinates at the end", _entries(screen, "%SubordinatesTab"), NEW_SUBORDINATES),
		_expect("T50 later tasks", _entries(screen, "%TasksTab").slice(3),
			_tasks_and_later(screen, ["informants", "garrison"]).slice(3)),
		_expect("T50 task box", _task_box(screen), [5, -1, response]),
		_expect("T50 choices", _choices(screen), [vex, response]),
		_expect("T50 log", _log_text(screen), "\n".join([
			"Day 2: THREAT: A small outland bandit raid is forming. It strikes in 3 days.",
			"Day 2: NEW TASK: Informant Network is now available.",
			"Day 3: Strategos Korrath made 2 progress on Foundry Quota",
			"Day 3: Administrator Vex made 5 progress on Foundry Quota",
			"Day 4: Administrator Vex made 5 progress on Foundry Quota",
			"Day 4: Strategos Korrath made 4 progress on Stop the Bandit Raid",
			"Day 5: Strategos Korrath made 6 progress on Stop the Bandit Raid",
			"Day 5: Administrator Vex made 3 progress on Stop the Bandit Raid",
			"Day 5: Task 'Stop the Bandit Raid' completed!",
			"Day 5: The small outland bandit raid was averted.",
			"Day 5: NEW TASK: Court the Garrison is now available.",
		])),
		_expect("T50 assign the finished task", _assign(screen), REFUSED),
	])
	_choose(screen, "%TaskBox", QUOTA_INDEX)
	errors.append(_expect("T50 assign the quota", _assign(screen), VEX_ASSIGNED))
	screen.free()
	return _first_error(errors)


## One table of T51. Each row: threat line, response progress ("" once it is gone),
## and the resources. The first row is Day 3, and the raid strikes in the last.
func _check_raid(day_seed: int, response: String, rows: Array, log_lines: Array) -> String:
	var errors := []
	var label := "T51 day seed %d" % day_seed
	var screen := _screen_with_day_seed(day_seed)
	_press(screen, "%PlayPauseButton")
	errors.append(_quiet_tick(screen, label + ", Day 2"))
	errors.append(_expect(label + ", assign", _assign_names(screen, "Administrator Vex", response),
		_assigned("Administrator Vex", response)))
	for i in rows.size():
		var row: Array = rows[i]
		var day := "Day %d" % (i + 3)
		var work := [] if row[1] == "" else [row[1], "Assigned to: Administrator Vex"]
		errors.append(_quiet_tick(screen, "%s, %s" % [label, day]))
		errors.append(_expect("%s, %s" % [label, day],
			[_day(screen), _threat_and_freeze(screen), _work_on(screen, response), _resources(screen)],
			[day, [row[0], ""], work, _resource_texts.callv(row[2])]))
	errors.append_array([
		_expect(label + ", clock controls", _clock_controls(screen), SLOW_RUNNING),
		_expect(label + ", tasks", _entries(screen, "%TasksTab"),
			_tasks_and_later(screen, ["informants", "garrison"])),
		_expect(label + ", subordinates", _entries(screen, "%SubordinatesTab"), NEW_SUBORDINATES),
		_expect(label + ", task box", _task_box(screen), [5, -1, response]),
		_expect(label + ", log", _log_text(screen), "\n".join(log_lines)),
		_expect(label + ", assign the task that is gone", _assign(screen), REFUSED),
	])
	screen.free()
	return _first_error(errors)


func test_t51_a_small_gang_raid_strikes() -> String:
	return _check_raid(63, "Stop the Gang Raid", [
		["[!] Threat: small underhive gang raid, strikes in 2 days", "2/12 (16.7%)", [55, 24, 25]],
		["[!] Threat: small underhive gang raid, strikes in 1 day", "5/12 (41.7%)", [57, 21, 26]],
		["", "", [58, 3, 28]],
	], [
		"Day 2: THREAT: A small underhive gang raid is forming. It strikes in 3 days.",
		"Day 2: NEW TASK: Informant Network is now available.",
		"Day 3: Administrator Vex made 2 progress on Stop the Gang Raid",
		"Day 3: Asteroid mining yields extra minerals!",
		"Day 4: Administrator Vex made 3 progress on Stop the Gang Raid",
		"Day 5: Administrator Vex made 2 progress on Stop the Gang Raid",
		"Day 5: The small underhive gang raid struck and took 15 Biologics.",
		"Day 5: NEW TASK: Court the Garrison is now available.",
	])


func test_t51_a_large_bandit_raid_strikes() -> String:
	return _check_raid(2, "Stop the Bandit Raid", [
		["[!] Threat: large outland bandit raid, strikes in 3 days", "2/24 (8.3%)", [54, 26, 22]],
		["[!] Threat: large outland bandit raid, strikes in 2 days", "3/24 (12.5%)", [57, 23, 22]],
		["[!] Threat: large outland bandit raid, strikes in 1 day", "6/24 (25.0%)", [58, 21, 24]],
		["", "", [30, 18, 24]],
	], [
		"Day 2: THREAT: A large outland bandit raid is forming. It strikes in 4 days.",
		"Day 2: NEW TASK: Informant Network is now available.",
		"Day 3: Administrator Vex made 2 progress on Stop the Bandit Raid",
		"Day 4: Administrator Vex made 1 progress on Stop the Bandit Raid",
		"Day 5: Administrator Vex made 3 progress on Stop the Bandit Raid",
		"Day 6: Administrator Vex made 3 progress on Stop the Bandit Raid",
		"Day 6: The large outland bandit raid struck and took 30 Materials.",
		"Day 6: NEW TASK: Court the Garrison is now available.",
	])


## One tick of T52. The row: threat line, freeze line, quota progress, its
## "Assigned to" line, first line of Illyana, and the resources. The response task is
## at 0, and the subordinate box has all three choices.
func _riot_day(screen: Control, day: int, row: Array, errors: Array) -> void:
	var label := "T52 Day %d" % day
	errors.append(_quiet_tick(screen, label))
	errors.append(_expect(label,
		[_day(screen)] + _threat_and_freeze(screen) + _work_on(screen, "Foundry Quota")
			+ [_first_lines(screen)[ILLYANA_INDEX], _resources(screen)],
		["Day %d" % day] + row.slice(0, 5) + [_resource_texts.callv(row[5])]))
	errors.append(_expect(label + ", response task", _work_on(screen, "Put Down the Riot"),
		["0/12 (0.0%)", ""]))
	errors.append(_expect(label + ", subordinate box", _names_in(screen, "%SubordinateBox"),
		["Administrator Vex", "Strategos Korrath", "Courtier Illyana"]))


## The steps of T52 up to Day 5, when the riot breaks out. Adds what went wrong to
## errors.
func _play_to_riot(errors: Array) -> Control:
	var screen := _screen_with_day_seed(1816443)
	screen.game.resources.biologics = 1000
	var days := ["3 days", "2 days", "1 day"]
	for i in days.size():
		var label := "T52 Day %d" % (i + 2)
		errors.append(_quiet_tick(screen, label))
		errors.append(_expect(label, [_day(screen), _threat_and_freeze(screen),
			_work_on(screen, "Put Down the Riot")], ["Day %d" % (i + 2),
			["[!] Threat: small riot, strikes in " + days[i], ""], ["0/12 (0.0%)", ""]]))
	for subordinate in ["Courtier Illyana", "Administrator Vex"]:
		errors.append(_expect("T52 %s to the quota" % subordinate,
			_assign_names(screen, subordinate, "Foundry Quota"), _assigned(subordinate, "Foundry Quota")))
	_riot_day(screen, 5, ["[!] Threat: small riot, has lasted 1 day", "", "5/15 (33.3%)",
		"Assigned to: Administrator Vex", "Courtier Illyana (Injured: 3 days)", [60, 989, 24]], errors)
	return screen


## Presses Assign for this pair, which must be refused with this text and change
## nothing but the message. Returns "" or a message.
func _check_refusal(screen: Control, subordinate: String, task: String, text: String) -> String:
	var label := "%s, %s to %s" % [_day(screen), subordinate, task]
	_choose_names(screen, subordinate, task)
	_clear_message(screen)
	var before := _blocked_state(screen)
	before[-1] = ["Assignment Failed", text]
	_panel_node(screen, "%TasksTab", "%AssignButton").pressed.emit()
	return _expect("Refusal, " + label, _blocked_state(screen), before)


func test_t52_a_riot() -> String:
	var errors := []
	var screen := _play_to_riot(errors)
	var illyana := "Courtier Illyana"
	var riot := "[!] Threat: small riot, has lasted "
	var injured := "Courtier Illyana is injured and cannot be assigned for "
	for task in ["Foundry Quota", AUDIT, "Put Down the Riot"]:
		errors.append(_check_refusal(screen, illyana, task, injured + "3 days"))
	errors.append(_check_refusal(screen, "Administrator Vex", AUDIT, REFUSED[1]))

	var vex_works := "Assigned to: Administrator Vex"
	_riot_day(screen, 6, [riot + "2 days", FROZEN, "13/15 (86.7%)", vex_works,
		"Courtier Illyana (Injured: 2 days)", [61, 986, 26]], errors)
	errors.append(_check_refusal(screen, illyana, "Foundry Quota", injured + "2 days"))
	_riot_day(screen, 7, [riot + "3 days", "", "13/15 (86.7%)", vex_works,
		"Courtier Illyana (Injured: 1 day)", [63, 973, 28]], errors)
	errors.append(_check_refusal(screen, illyana, "Foundry Quota", injured + "1 day"))
	_riot_day(screen, 8, [riot + "4 days", "", "0/15 (0.0%)", "", illyana, [46, 958, 28]], errors)
	for pair in [[illyana, "Foundry Quota"], ["Strategos Korrath", "Put Down the Riot"],
			["Administrator Vex", "Put Down the Riot"]]:
		errors.append(_expect("T52 Day 8, %s to %s" % pair, _assign_names(screen, pair[0], pair[1]),
			_assigned(pair[0], pair[1])))

	var quota := ["9/15 (60.0%)", "Assigned to: Courtier Illyana"]
	var rows := [
		["Day 9", [riot + "5 days", FROZEN], quota,
			["9/12 (75.0%)", "Assigned to: Strategos Korrath, Administrator Vex"],
			_resource_texts(48, 956, 29)],
		["Day 10", ["", ""], quota, [], _resource_texts(50, 954, 31)],
	]
	for row in rows:
		errors.append(_quiet_tick(screen, "T52 " + row[0]))
		errors.append(_expect("T52 " + row[0], [_day(screen), _threat_and_freeze(screen),
			_work_on(screen, "Foundry Quota"), _work_on(screen, "Put Down the Riot"),
			_resources(screen)], row))
	errors.append(_expect("T52 later tasks", _entries(screen, "%TasksTab").slice(3),
		_tasks_and_later(screen, ["informants", "nobles", "garrison"]).slice(3)))
	errors.append(_expect("T52 task box", _task_box(screen), [6, -1, "Put Down the Riot"]))
	errors.append(_expect("T52 log", _log_text(screen), "\n".join([
		"Day 2: THREAT: A small riot is forming. It strikes in 3 days.",
		"Day 2: NEW TASK: Informant Network is now available.",
		"Day 5: Courtier Illyana made 3 progress on Foundry Quota",
		"Day 5: Administrator Vex made 2 progress on Foundry Quota",
		"Day 5: The small riot has broken out.",
		"Day 5: The riot injured Courtier Illyana, who cannot be assigned for 3 days.",
		"Day 6: Administrator Vex made 8 progress on Foundry Quota",
		"Day 6: The riot froze work. Paying tasks will not advance tomorrow.",
		"Day 7: The riot destroyed 10 Biologics.",
		"Day 8: Administrator Vex made 6 progress on Foundry Quota",
		"Day 8: Task 'Foundry Quota' completed! +12 Materials.",
		"Day 8: The riot destroyed 12 Biologics.",
		"Day 8: Imperial tribute of 30 Materials paid.",
		"Day 8: NEW TASK: Court the Noble Houses is now available.",
		"Day 9: Courtier Illyana made 9 progress on Foundry Quota",
		"Day 9: Strategos Korrath made 8 progress on Put Down the Riot",
		"Day 9: Administrator Vex made 1 progress on Put Down the Riot",
		"Day 9: The riot froze work. Paying tasks will not advance tomorrow.",
		"Day 10: Strategos Korrath made 7 progress on Put Down the Riot",
		"Day 10: Task 'Put Down the Riot' completed!",
		"Day 10: The small riot was put down after 5 days.",
		"Day 10: NEW TASK: Court the Garrison is now available.",
	])))
	screen.free()
	return _first_error(errors)


func test_t53_game_over_with_a_riot_then_new_game() -> String:
	var errors := []
	var screen := _play_to_riot(errors)
	var korrath := "Strategos Korrath"
	var response := "Put Down the Riot"
	screen.game.resources.materials = 0
	screen.game.tribute.days_until_due = 1
	errors.append(_expect("T53 assign", _assign_names(screen, korrath, response),
		_assigned(korrath, response)))
	_clear_message(screen)
	_press(screen, "%TickButton")
	errors.append_array([
		_expect("T53 status", _status(screen),
			["Day 6", "[!] Imperial Tribute Due: 0 days (30 Materials)"] + POPULATION_LINES
				+ ["", "[!] Threat: small riot, has lasted 2 days", FROZEN]),
		_expect("T53 favour part", _favour_part(screen), INFORMANTS_ONLY),
		_expect("T53 message", _message(screen), GAME_OVER),
		_expect("T53 response task", _work_on(screen, response),
			["5/12 (41.7%)", "Assigned to: Strategos Korrath"]),
		_expect("T53 quota", _work_on(screen, "Foundry Quota"),
			["13/15 (86.7%)", "Assigned to: Administrator Vex"]),
		_expect("T53 Illyana", _first_lines(screen)[ILLYANA_INDEX], "Courtier Illyana (Injured: 2 days)"),
		_expect("T53 resources", _resources(screen), _resource_texts(3, 987, 24)),
		_expect("T53 clock controls", _clock_controls(screen), ALL_BLOCKED),
		_expect("T53 other buttons", _other_buttons(screen), [true, true, true, false]),
		_expect("T53 end of the log", Array(_log_text(screen).split("\n")).slice(-3), [
			"Day 6: Strategos Korrath made 5 progress on Put Down the Riot",
			"Day 6: The riot froze work. Paying tasks will not advance tomorrow.",
			"Day 6: WARNING: Failed to pay Imperial tribute! Consequences incoming...",
		]),
	])
	_clear_message(screen)
	screen.show_waiting_message()
	errors.append(_expect("T53 only one message", _message(screen), NO_MESSAGE))

	_press_blocked_buttons(screen, errors)
	_press(screen, "%NewGameButton")
	screen.get_node("%NewGameDialog").confirmed.emit()
	screen.show_waiting_message()
	errors.append_array([
		_expect("T53 Yes, status", _status(screen),
			["Day 1", "Imperial Tribute Due: 7 days (30 Materials)"] + POPULATION_LINES + ["", "", ""]),
		_expect("T53 Yes, favour part", _favour_part(screen), EMPTY_FAVOUR_PART),
		_expect("T53 Yes, resources", _resources(screen), _resource_texts(50, 30, 20)),
		_expect("T53 Yes, log", _log_text(screen), ""),
		_expect("T53 Yes, no message", _message(screen), NO_MESSAGE),
		_expect("T53 Yes, tasks", _entries(screen, "%TasksTab"), _new_tasks(screen)),
		_expect("T53 Yes, subordinates", _first_lines(screen),
			["Administrator Vex", "Strategos Korrath", "Courtier Illyana"]),
		_expect("T53 Yes, threat", _threat(screen.game), []),
		_expect("T53 Yes, task box", _task_box(screen), [3, -1, response]),
		_expect("T53 assign the task that is gone", _assign(screen), REFUSED),
	])
	_choose(screen, "%TaskBox", QUOTA_INDEX)
	errors.append(_expect("T53 assign the quota", _assign(screen), _assigned(korrath, "Foundry Quota")))
	screen.free()
	return _first_error(errors)


func test_t54_famine_with_a_threat_open() -> String:
	var errors := []
	var screen := _screen_with_day_seed(63)
	errors.append(_quiet_tick(screen, "T54 Day 2"))
	errors.append(_expect("T54 Day 2", _day(screen), "Day 2"))
	errors.append(_expect("T54 assign", _assign_names(screen, "Strategos Korrath", "Stop the Gang Raid"),
		_assigned("Strategos Korrath", "Stop the Gang Raid")))
	_clear_message(screen)
	screen.game.population.hungry_days = 2
	screen.game.resources.biologics = 0
	_press(screen, "%TickButton")
	errors.append_array([
		_expect("T54 famine", [_day(screen), _hunger(screen), _message(screen)],
			["Day 3", HUNGER_3, FAMINE]),
		_expect("T54 threat and freeze lines", _threat_and_freeze(screen),
			["[!] Threat: small underhive gang raid, strikes in 3 days", ""]),
		_expect("T54 response task", _work_on(screen, "Stop the Gang Raid"),
			["11/12 (91.7%)", "Assigned to: Strategos Korrath"]),
		_expect("T54 resources", _resources(screen), _resource_texts(53, 0, 22)),
		_expect("T54 log", _log_text(screen), "\n".join([
			"Day 2: THREAT: A small underhive gang raid is forming. It strikes in 3 days.",
			"Day 2: NEW TASK: Informant Network is now available.",
			"Day 3: Strategos Korrath made 11 progress on Stop the Gang Raid",
			"Day 3: The city went hungry. It needed 4 Biologics and had 1.",
			"Day 3: FAMINE: The city has starved.",
		])),
	])
	screen.free()
	return _first_error(errors)


## M9: the message for an injury is the same for a task that is gone.
func test_m9_injured_and_the_task_is_gone() -> String:
	var screen := _new_screen()
	_choose_names(screen, "Administrator Vex", AUDIT)
	screen.game.tasks.pop_back()
	screen.game.subordinates[VEX_INDEX].injured_days = 1
	var error := _expect("M9 injured, and the task is gone", _assign(screen),
		["Assignment Failed", "Administrator Vex is injured and cannot be assigned for 1 day"])
	screen.free()
	return error


## Every task with a grant gives the ordinary refusal unless its own bank is full.
func test_m9_a_full_bank_only_words_its_own_task() -> String:
	var screen := _new_screen()
	var errors := []
	for id in ["informants", "garrison", "nobles"]:
		_add_later_task(screen.game, id)
	screen.game.soldiers_favours = 2
	screen.game.nobles_favours = 1
	errors.append(_expect("M9 Vex to the quota", _assign_names(screen, "Administrator Vex", "Foundry Quota"),
		VEX_ASSIGNED))
	for task in ["Informant Network", "Court the Noble Houses", "Hydroponics Harvest"]:
		errors.append(_check_refusal(screen, "Administrator Vex", task, REFUSED[1]))
	screen.free()
	return _first_error(errors)


## Adds one of the three later tasks, with the values in favours.md, F1.
func _add_later_task(game: GameState, id: String) -> void:
	var intelligence := Subordinate.GovernanceArea.INTELLIGENCE
	match id:
		"informants":
			game.add_task(id, "Informant Network", intelligence, Balance.INFORMANT_PROGRESS,
					"Build a web of informants who warn of threats sooner",
					-1, -1, 0, false, SimTask.Grant.INFORMANTS)
		"garrison":
			game.add_task(id, "Court the Garrison", intelligence, Balance.GARRISON_PROGRESS,
					"Win a favour from the soldiers of the garrison",
					-1, -1, 0, false, SimTask.Grant.SOLDIERS_FAVOUR)
		"nobles":
			game.add_task(id, "Court the Noble Houses", intelligence, Balance.NOBLES_PROGRESS,
					"Win a favour from the noble houses",
					-1, -1, 0, false, SimTask.Grant.NOBLES_FAVOUR)


## M17: a refused press refreshes nothing, so texts changed by hand stay.
func test_m17_a_refused_press_refreshes_nothing() -> String:
	var screen := _new_screen()
	var errors := []
	_clear_message(screen)
	var day: Label = _panel_node(screen, "%StatusPanel", "%DayLabel")
	day.text = "untouched"
	var before := _blocked_state(screen)
	for button in ["%GarrisonButton", "%DelayButton", "%HoldButton"]:
		_press_favour(screen, button)
		errors.append(_expect("M17 refused " + button, _blocked_state(screen), before))
	screen.free()
	return _first_error(errors)


const VEX := "Administrator Vex"
const KORRATH := "Strategos Korrath"
const ILLYANA := "Courtier Illyana"
const INFORMANTS_TASK := "Informant Network"
const GARRISON_TASK := "Court the Garrison"
const NOBLES_TASK := "Court the Noble Houses"
const RIOT_TASK := "Put Down the Riot"
const ALL_THREE := "Assigned to: Administrator Vex, Strategos Korrath, Courtier Illyana"

const T60_BANDITS := "[!] Threat: small outland bandit raid, strikes in "
const T60_RIOT := "[!] Threat: small riot, strikes in 6 days"
## The rows of T60 from Day 2: threat line, favour part, resources.
const T60_ROWS := [
	[T60_BANDITS + "3 days", INFORMANTS_ONLY, [103, 997, 22]],
	[T60_BANDITS + "2 days", ["Informants: active for 15 days", "", "", HIDDEN, HIDDEN, HIDDEN],
		[104, 994, 22]],
	[T60_BANDITS + "1 day", ["Informants: active for 14 days", "", "", HIDDEN, HIDDEN, HIDDEN],
		[105, 991, 22]],
	["", ["Informants: active for 13 days", "Soldiers' Favours: 0 of 2", "", DISABLED, HIDDEN, HIDDEN],
		[91, 989, 24]],
	["", ["Informants: active for 12 days", "Soldiers' Favours: 0 of 2", "", DISABLED, HIDDEN, HIDDEN],
		[93, 987, 26]],
	["", ["Informants: active for 11 days", "Soldiers' Favours: 1 of 2", "", DISABLED, HIDDEN, HIDDEN],
		[94, 985, 26]],
	["", ["Informants: active for 10 days", "Soldiers' Favours: 1 of 2", "Nobles' Favours: 0 of 2",
		DISABLED, DISABLED, DISABLED], [66, 983, 26]],
	["", ["Informants: active for 9 days", "Soldiers' Favours: 1 of 2", "Nobles' Favours: 0 of 2",
		DISABLED, DISABLED, DISABLED], [68, 980, 27]],
	[T60_RIOT, DAY_10_FAVOUR_PART, [69, 977, 31]],
]
const DAY_10_FAVOUR_PART := ["Informants: active for 8 days", "Soldiers' Favours: 1 of 2",
	"Nobles' Favours: 1 of 2", ENABLED, ENABLED, ENABLED]
## The entries of T60 after those of T17, by day: task, progress, "Assigned to" line.
const T60_ENTRIES := {
	2: [["Stop the Bandit Raid", "0/12 (0.0%)", ""], [INFORMANTS_TASK, "0/10 (0.0%)", ""]],
	3: [["Stop the Bandit Raid", "0/12 (0.0%)", ""], [INFORMANTS_TASK, "0/10 (0.0%)", ""]],
	4: [["Stop the Bandit Raid", "0/12 (0.0%)", ""], [INFORMANTS_TASK, "0/10 (0.0%)", ""]],
	5: [[INFORMANTS_TASK, "0/10 (0.0%)", ""], [GARRISON_TASK, "0/15 (0.0%)", ""]],
	6: [[INFORMANTS_TASK, "0/10 (0.0%)", ""], [GARRISON_TASK, "12/15 (80.0%)", ALL_THREE]],
	7: [[INFORMANTS_TASK, "0/10 (0.0%)", ""], [GARRISON_TASK, "0/15 (0.0%)", ""]],
	8: [[INFORMANTS_TASK, "0/10 (0.0%)", ""], [GARRISON_TASK, "0/15 (0.0%)", ""],
		[NOBLES_TASK, "0/20 (0.0%)", ""]],
	9: [[INFORMANTS_TASK, "0/10 (0.0%)", ""], [GARRISON_TASK, "0/15 (0.0%)", ""],
		[NOBLES_TASK, "12/20 (60.0%)", ALL_THREE]],
	10: [[INFORMANTS_TASK, "0/10 (0.0%)", ""], [GARRISON_TASK, "0/15 (0.0%)", ""],
		[NOBLES_TASK, "0/30 (0.0%)", ""], [RIOT_TASK, "0/12 (0.0%)", ""]],
}
## The task box of T60 right after the tick, by day.
const T60_TASK_BOX := {
	2: [5, 0, "Foundry Quota"],
	3: [5, 4, INFORMANTS_TASK],
	4: [5, 4, INFORMANTS_TASK],
	5: [5, 3, INFORMANTS_TASK],
	6: [5, 4, GARRISON_TASK],
	7: [5, 4, GARRISON_TASK],
	8: [6, 4, GARRISON_TASK],
	9: [6, 5, NOBLES_TASK],
	10: [7, 5, NOBLES_TASK],
}
## The task that has just arrived, by day. All three are assigned to it.
const T60_ARRIVALS := {2: INFORMANTS_TASK, 5: GARRISON_TASK, 8: NOBLES_TASK}
const T60_LOG := [
	"Day 2: THREAT: A small outland bandit raid is forming. It strikes in 3 days.",
	"Day 2: NEW TASK: Informant Network is now available.",
	"Day 3: Administrator Vex made 2 progress on Informant Network",
	"Day 3: Strategos Korrath made 4 progress on Informant Network",
	"Day 3: Courtier Illyana made 5 progress on Informant Network",
	"Day 3: Task 'Informant Network' completed! Informants are active for 15 days.",
	"Day 5: The small outland bandit raid struck and took 15 Materials.",
	"Day 5: NEW TASK: Court the Garrison is now available.",
	"Day 6: Administrator Vex made 3 progress on Court the Garrison",
	"Day 6: Strategos Korrath made 6 progress on Court the Garrison",
	"Day 6: Courtier Illyana made 3 progress on Court the Garrison",
	"Day 7: Administrator Vex made 3 progress on Court the Garrison",
	"Day 7: Task 'Court the Garrison' completed! +1 soldiers' favour.",
	"Day 8: Imperial tribute of 30 Materials paid.",
	"Day 8: NEW TASK: Court the Noble Houses is now available.",
	"Day 9: Administrator Vex made 4 progress on Court the Noble Houses",
	"Day 9: Strategos Korrath made 4 progress on Court the Noble Houses",
	"Day 9: Courtier Illyana made 4 progress on Court the Noble Houses",
	"Day 9: Merchant convoy arrives with trade opportunities.",
	"Day 10: Administrator Vex made 5 progress on Court the Noble Houses",
	"Day 10: Strategos Korrath made 1 progress on Court the Noble Houses",
	"Day 10: Courtier Illyana made 3 progress on Court the Noble Houses",
	"Day 10: Task 'Court the Noble Houses' completed! +1 nobles' favour.",
	"Day 10: THREAT: A small riot is forming. It strikes in 6 days.",
	"Day 10: Asteroid mining yields extra minerals!",
]
## What a garrison call adds to the log of T60.
const RIOT_AVERTED_LOG := [
	"Day 10: A soldiers' favour was called in. The garrison made 12 progress on Put Down the Riot.",
	"Day 10: Task 'Put Down the Riot' completed!",
	"Day 10: The small riot was averted.",
]


## The whole Tasks tab: the entries of T17, and then these, each given as task,
## progress and "Assigned to" line or "".
func _tasks_and_entries(screen: Control, rows: Array) -> Array:
	var entries := _new_tasks(screen)
	for row in rows:
		for task in screen.game.tasks:
			if task.name == row[0]:
				var entry := ["%s (%s)" % [row[0], "Security" if task.is_response else "Intelligence"], row[1]]
				if row[2] != "":
					entry.append(row[2])
				entry.append("Description: " + task.description)
				entries.append(entry)
	return entries


func _t60_start() -> Control:
	var screen := _screen_with_day_seed(440)
	screen.game.resources.materials = 100
	screen.game.resources.biologics = 1000
	_choose(screen, "%TaskBox", QUOTA_INDEX)
	return screen


## The steps of T60: "the Day 10 game" of the spec. Adds what went wrong to errors.
func _play_to_day_10(errors: Array) -> Control:
	var screen := _t60_start()
	var stock: ResourceStockpile = screen.game.resources
	errors.append(_expect("T60 Day 1", [_day(screen), _threat_and_freeze(screen), _favour_part(screen),
		_clock_controls(screen), [stock.materials, stock.biologics, stock.minerals]],
		["Day 1", ["", ""], EMPTY_FAVOUR_PART, SLOW_PAUSED, [100, 1000, 20]]))
	for i in T60_ROWS.size():
		var day := i + 2
		var label := "T60 Day %d" % day
		var row: Array = T60_ROWS[i]
		errors.append(_quiet_tick(screen, label))
		errors.append_array([
			_expect(label, [_day(screen), _threat_and_freeze(screen), _favour_part(screen),
				_resources(screen), _clock_controls(screen)],
				["Day %d" % day, [row[0], ""], row[1], _resource_texts.callv(row[2]), SLOW_PAUSED]),
			_expect(label + ", tasks", _entries(screen, "%TasksTab"),
				_tasks_and_entries(screen, T60_ENTRIES[day])),
			_expect(label + ", task box", _task_box(screen), T60_TASK_BOX[day]),
		])
		if day in [3, 7, 10]:
			errors.append(_expect(label + ", everyone is free", _entries(screen, "%SubordinatesTab"),
				NEW_SUBORDINATES))
		if T60_ARRIVALS.has(day):
			for subordinate in [VEX, KORRATH, ILLYANA]:
				errors.append(_expect("%s, assign %s" % [label, subordinate],
					_assign_names(screen, subordinate, T60_ARRIVALS[day]),
					_assigned(subordinate, T60_ARRIVALS[day])))
			_clear_message(screen)
	errors.append(_expect("T60 log", _log_text(screen), "\n".join(T60_LOG)))
	return screen


func test_t60_from_the_first_arrival_to_the_first_favours() -> String:
	var errors := []
	_play_to_day_10(errors).free()

	var screen := _t60_start()
	_press(screen, "%PlayPauseButton")
	errors.append(_quiet_tick(screen, "T60 Day 2, with Play"))
	errors.append(_expect("T60 Day 2, with Play",
		[_day(screen), _threat_and_freeze(screen), _favour_part(screen), _clock_controls(screen)],
		["Day 2", [T60_BANDITS + "3 days", ""], INFORMANTS_ONLY, SLOW_RUNNING]))
	screen.free()
	return _first_error(errors)


func test_t61_a_garrison_call_ends_the_threat() -> String:
	var errors := []
	var screen := _play_to_day_10(errors)
	errors.append_array([
		_expect("T61 assign", _assign_names(screen, KORRATH, RIOT_TASK), _assigned(KORRATH, RIOT_TASK)),
		_expect("T61 task box before", _task_box(screen), [7, 6, RIOT_TASK]),
	])
	_clear_message(screen)
	var rng_state: int = screen.game.rng.state
	_press_favour(screen, "%GarrisonButton")
	errors.append_array([
		_expect("T61 the call", [_day(screen), _threat_and_freeze(screen), _threat(screen.game)],
			["Day 10", ["", ""], []]),
		_expect("T61 favour part", _favour_part(screen), ["Informants: active for 8 days",
			"Soldiers' Favours: 0 of 2", "Nobles' Favours: 1 of 2", DISABLED, ENABLED, ENABLED]),
		_expect("T61 tasks", _entries(screen, "%TasksTab"),
			_tasks_and_entries(screen, T60_ENTRIES[10].slice(0, 3))),
		_expect("T61 number of tasks", _entries(screen, "%TasksTab").size(), 6),
		_expect("T61 task box", _task_box(screen), [6, -1, RIOT_TASK]),
		_expect("T61 subordinates", _first_lines(screen), [VEX, KORRATH, ILLYANA]),
		_expect("T61 resources", _resources(screen), _resource_texts(69, 977, 31)),
		_expect("T61 no draw", screen.game.rng.state, rng_state),
		_expect("T61 message and clock controls", [_message(screen), _clock_controls(screen)],
			[NO_MESSAGE, SLOW_PAUSED]),
		_expect("T61 log", _log_text(screen), "\n".join(T60_LOG + RIOT_AVERTED_LOG)),
		_expect("T61 assign the task that is gone", _assign(screen), REFUSED),
	])
	_clear_message(screen)

	var before := _blocked_state(screen)
	_press_favour(screen, "%GarrisonButton")
	errors.append(_expect("T61 a second press", _blocked_state(screen), before))

	errors.append(_quiet_tick(screen, "T61 Day 11"))
	errors.append(_expect("T61 Day 11", [_day(screen), _resources(screen), _threat_and_freeze(screen),
		_favour_part(screen)[0], _log_text(screen)],
		["Day 11", _resource_texts(70, 974, 32), ["", ""], "Informants: active for 7 days",
		"\n".join(T60_LOG + RIOT_AVERTED_LOG)]))
	screen.free()
	return _first_error(errors)


func test_t62_two_calls_on_one_large_threat() -> String:
	var errors := []
	var screen := _screen_with_day_seed(2)
	var raid := "[!] Threat: large outland bandit raid, strikes in 4 days"
	var response := "Stop the Bandit Raid"
	var informants := "Informants: not active"
	_add_later_task(screen.game, "garrison")
	screen.game.soldiers_favours = 2
	errors.append(_quiet_tick(screen, "T62 Day 2"))
	errors.append_array([
		_expect("T62 Day 2", [_day(screen), _threat_and_freeze(screen), _favour_part(screen)],
			["Day 2", [raid, ""],
			[informants, "Soldiers' Favours: 2 of 2", "", ENABLED, HIDDEN, HIDDEN]]),
		_expect("T62 assign", _assign_names(screen, KORRATH, response), _assigned(KORRATH, response)),
	])
	_clear_message(screen)
	# Each row: favour part, threat line, the response task, the task box, and the
	# first line of Korrath.
	var rows := [
		[[informants, "Soldiers' Favours: 1 of 2", "", ENABLED, HIDDEN, HIDDEN], raid,
			["12/24 (50.0%)", "Assigned to: Strategos Korrath"], [6, 4, response],
			"Strategos Korrath (Working on: Stop the Bandit Raid)"],
		[[informants, "Soldiers' Favours: 0 of 2", "", DISABLED, HIDDEN, HIDDEN], "", [],
			[5, -1, response], KORRATH],
	]
	for i in rows.size():
		_press_favour(screen, "%GarrisonButton")
		errors.append_array([
			_expect("T62 press %d" % (i + 1), [_favour_part(screen), _threat_and_freeze(screen)[0],
				_work_on(screen, response), _task_box(screen), _first_lines(screen)[KORRATH_INDEX]], rows[i]),
			_expect("T62 press %d, the rest" % (i + 1), [_day(screen), _resources(screen), _message(screen)],
				["Day 2", _resource_texts(52, 28, 20), NO_MESSAGE]),
		])
	errors.append(_expect("T62 log", _log_text(screen), "\n".join([
		"Day 2: THREAT: A large outland bandit raid is forming. It strikes in 4 days.",
		"Day 2: NEW TASK: Informant Network is now available.",
		"Day 2: A soldiers' favour was called in. The garrison made 12 progress on Stop the Bandit Raid.",
		"Day 2: A soldiers' favour was called in. The garrison made 12 progress on Stop the Bandit Raid.",
		"Day 2: Task 'Stop the Bandit Raid' completed!",
		"Day 2: The large outland bandit raid was averted.",
	])))
	screen.free()
	return _first_error(errors)


func test_t63_a_hold_and_a_delay_while_the_clock_runs() -> String:
	var errors := []
	var screen := _play_to_day_10(errors)
	var game: GameState = screen.game
	# What each row of the table gives.
	var state := func() -> Array:
		var part := _favour_part(screen)
		return [_day(screen), _tribute(screen), part[2], part[4], part[5]]
	# What stays the same in every row.
	var check_rest := func(label: String) -> void:
		errors.append(_expect(label + ", message, task box and nobles task",
			[_message(screen), _choices(screen)[1], _work_on(screen, NOBLES_TASK)],
			[NO_MESSAGE, NOBLES_TASK, ["0/30 (0.0%)", ""]]))
	game.nobles_favours = 2
	_press(screen, "%PlayPauseButton")
	screen._process(1.5)
	var rng_state := game.rng.state

	var held := ["Day 10", "Imperial Tribute Due: 8 days (40 Materials)",
		"Nobles' Favours: 1 of 2 (hold waiting)", ENABLED, DISABLED]
	var delayed := ["Day 10", "Imperial Tribute Due: 13 days (40 Materials)",
		"Nobles' Favours: 0 of 2 (hold waiting)", DISABLED, DISABLED]
	var presses := [["%HoldButton", held], ["%HoldButton", held], ["%DelayButton", delayed],
		["%DelayButton", delayed]]
	for i in presses.size():
		var label := "T63 press %d, %s" % [i + 1, presses[i][0]]
		_press_favour(screen, presses[i][0])
		errors.append_array([
			_expect(label, state.call(), presses[i][1]),
			_expect(label + ", the rest", [_clock_controls(screen), _resources(screen),
				_favour_part(screen)[1], _favour_part(screen)[3], game.rng.state],
				[SLOW_RUNNING, _resource_texts(69, 977, 31), "Soldiers' Favours: 1 of 2", ENABLED, rng_state]),
		])
		check_rest.call(label)

	screen._process(0.25)
	errors.append(_expect("T63 the wait goes on", state.call(), delayed))
	check_rest.call("T63 the wait goes on")
	screen._process(0.25)
	errors.append(_expect("T63 Day 11", state.call(), ["Day 11",
		"Imperial Tribute Due: 12 days (40 Materials)", "Nobles' Favours: 0 of 2 (hold waiting)",
		DISABLED, DISABLED]))
	check_rest.call("T63 Day 11")

	_press(screen, "%PlayPauseButton")
	game.nobles_favours = 1
	game.tribute.days_until_due = 1
	_press(screen, "%TickButton")
	errors.append(_expect("T63 Day 12", [state.call(), _resources(screen)[0]], [["Day 12",
		"Imperial Tribute Due: 10 days (40 Materials)", "Nobles' Favours: 1 of 2", ENABLED, ENABLED],
		"Materials: 32"]))
	check_rest.call("T63 Day 12")
	game.tribute.days_until_due = 1
	game.resources.materials = 100
	_press(screen, "%TickButton")
	errors.append(_expect("T63 Day 13", [state.call(), _resources(screen)[0]], [["Day 13",
		"Imperial Tribute Due: 10 days (50 Materials)", "Nobles' Favours: 1 of 2", ENABLED, ENABLED],
		"Materials: 62"]))
	check_rest.call("T63 Day 13")
	errors.append(_expect("T63 log", _log_text(screen), "\n".join(T60_LOG + [
		"Day 10: A nobles' favour was called in. The next tribute paid will not make the amount grow.",
		"Day 10: A nobles' favour was called in. The tribute is due 5 days later.",
		"Day 12: Imperial tribute of 40 Materials paid.",
		"Day 13: Imperial tribute of 40 Materials paid.",
	])))
	screen.free()
	return _first_error(errors)


func test_t64_a_full_soldiers_bank() -> String:
	var errors := []
	var screen := _play_to_day_10(errors)
	var full := "Court the Garrison cannot be assigned while the bank of soldiers' favours is full"
	screen.game.soldiers_favours = 2
	errors.append_array([
		_check_refusal(screen, VEX, GARRISON_TASK, full),
		_expect("T64 Vex to the nobles", _assign_names(screen, VEX, NOBLES_TASK), _assigned(VEX, NOBLES_TASK)),
		_check_refusal(screen, VEX, GARRISON_TASK, full),
	])
	screen.game.subordinates[KORRATH_INDEX].injured_days = 2
	errors.append(_check_refusal(screen, KORRATH, GARRISON_TASK,
		"Strategos Korrath is injured and cannot be assigned for 2 days"))
	_clear_message(screen)
	_press_favour(screen, "%GarrisonButton")
	errors.append_array([
		_expect("T64 the garrison call", [_favour_part(screen)[1], _threat_and_freeze(screen),
			_message(screen), _log_text(screen)],
			["Soldiers' Favours: 1 of 2", ["", ""], NO_MESSAGE, "\n".join(T60_LOG + RIOT_AVERTED_LOG)]),
		_expect("T64 Illyana to the garrison", _assign_names(screen, ILLYANA, GARRISON_TASK),
			_assigned(ILLYANA, GARRISON_TASK)),
	])
	screen.free()
	return _first_error(errors)


func test_t64_a_full_nobles_bank() -> String:
	var errors := []
	var screen := _play_to_day_10(errors)
	screen.game.nobles_favours = 2
	errors.append_array([
		_check_refusal(screen, VEX, NOBLES_TASK,
			"Court the Noble Houses cannot be assigned while the bank of nobles' favours is full"),
		_expect("T64 Vex to the garrison", _assign_names(screen, VEX, GARRISON_TASK),
			_assigned(VEX, GARRISON_TASK)),
	])
	_clear_message(screen)
	_press_favour(screen, "%DelayButton")
	var part := _favour_part(screen)
	errors.append_array([
		_expect("T64 the delay", [part[2], part[4], part[5], _message(screen)],
			["Nobles' Favours: 1 of 2", DISABLED, ENABLED, NO_MESSAGE]),
		_expect("T64 Illyana to the nobles", _assign_names(screen, ILLYANA, NOBLES_TASK),
			_assigned(ILLYANA, NOBLES_TASK)),
	])
	screen.free()
	return _first_error(errors)


## Single Tick once a day until this day. Every tick must set the message given for
## its day, or none.
func _tick_to_day(screen: Control, label: String, last_day: int, messages: Dictionary, errors: Array) -> void:
	while screen.game.day < last_day:
		_clear_message(screen)
		var day: int = screen.game.day + 1
		_press(screen, "%TickButton")
		errors.append(_expect("%s, Day %d" % [label, day], [_day(screen), _message(screen)],
			["Day %d" % day, messages.get(day, NO_MESSAGE)]))
		if screen.game.day != day:
			return


## The start of T65, up to and including the press of the delay button.
func _screen_with_delay(label: String, day: int, materials: int, tribute_line: String,
		errors: Array) -> Control:
	var screen := _screen_with_materials(20)
	screen.game.resources.biologics = 1000
	_tick_to_day(screen, label, day, {5: ALERT_29, 15: ALERT_19_OF_40}, errors)
	_clear_message(screen)
	screen.game.nobles_favours = 1
	_press_favour(screen, "%DelayButton")
	errors.append(_expect(label + ", the press", [_day(screen), _tribute(screen), _resources(screen)[0],
		_message(screen)], ["Day %d" % day, tribute_line, "Materials: %d" % materials, NO_MESSAGE]))
	return screen


func test_t65_the_alert_after_a_delay() -> String:
	var errors := []
	var missed := "[!] Imperial Tribute Due: 0 days (40 Materials)"
	var paid := "Imperial Tribute Due: 10 days (50 Materials)"
	# Each row: day of the delay, Materials then, tribute line after the press,
	# Materials set (-1 for none), Materials and message on Day 20, and tribute line,
	# Materials and message on Day 23.
	var rows := [
		[14, 18, "Imperial Tribute Due: 9 days (40 Materials)", -1, 33, ALERT_33_OF_40, missed, 38, GAME_OVER],
		[15, 19, "Imperial Tribute Due: 8 days (40 Materials)", -1, 33, ALERT_33_OF_40, missed, 38, GAME_OVER],
		[17, 25, "Imperial Tribute Due: 6 days (40 Materials)", -1, 33, ALERT_33_OF_40, missed, 38, GAME_OVER],
		[15, 19, "Imperial Tribute Due: 8 days (40 Materials)", 100, 114, NO_MESSAGE, paid, 79, NO_MESSAGE],
		[17, 25, "Imperial Tribute Due: 6 days (40 Materials)", 100, 108, NO_MESSAGE, paid, 73, NO_MESSAGE],
	]
	for i in rows.size():
		var row: Array = rows[i]
		var label := "T65 row %d" % (i + 1)
		var screen := _screen_with_delay(label, row[0], row[1], row[2], errors)
		if row[3] >= 0:
			screen.game.resources.materials = row[3]
		var messages := {20: row[5], 23: row[8]}
		_tick_to_day(screen, label, 20, messages, errors)
		errors.append(_expect(label + ", Day 20", [_tribute(screen), _resources(screen)[0]],
			["[!] Imperial Tribute Due: 3 days (40 Materials)", "Materials: %d" % row[4]]))
		_tick_to_day(screen, label, 23, messages, errors)
		errors.append(_expect(label + ", Day 23", [_tribute(screen), _resources(screen)[0]],
			[row[6], "Materials: %d" % row[7]]))
		screen.free()
	return _first_error(errors)


func test_t65_the_alert_after_a_delay_with_the_clock() -> String:
	var errors := []
	var screen := _screen_with_delay("T65 with Play", 15, 19,
		"Imperial Tribute Due: 8 days (40 Materials)", errors)
	_press(screen, "%PlayPauseButton")
	for i in 5:
		var expected := ["Day %d" % (i + 16), NO_MESSAGE, SLOW_RUNNING]
		if i == 4:
			expected = ["Day 20", ALERT_33_OF_40, SLOW_PAUSED]
		screen._process(2.0)
		errors.append(_expect("T65 with Play, call %d" % (i + 1),
			[_day(screen), _message(screen), _clock_controls(screen)], expected))
	screen.free()
	return _first_error(errors)


## T66 from the tick that ends the game. The rest is the tribute line, the hunger line,
## the threat line, the resources, the message and the new lines in the log.
func _check_game_over_with_favours(screen: Control, label: String, tribute: String, hunger: String,
		threat: String, resources: Array, message: Array, log_lines: Array, errors: Array) -> void:
	_clear_message(screen)
	_press(screen, "%TickButton")
	errors.append_array([
		_expect(label + ", status", _status(screen),
			["Day 11", tribute] + POPULATION_LINES + [hunger, threat, ""]),
		_expect(label + ", resources and message", [_resources(screen), _message(screen)],
			[resources, message]),
		_expect(label + ", favour part", _favour_part(screen), ["Informants: active for 7 days",
			"Soldiers' Favours: 2 of 2", "Nobles' Favours: 2 of 2", DISABLED, DISABLED, DISABLED]),
		_expect(label + ", other controls", [_clock_controls(screen), _other_buttons(screen)],
			[ALL_BLOCKED, [true, true, true, false]]),
		_expect(label + ", log", _log_text(screen), "\n".join(T60_LOG + log_lines)),
	])
	_press_blocked_buttons(screen, errors)

	_press(screen, "%NewGameButton")
	screen.get_node("%NewGameDialog").confirmed.emit()
	screen.show_waiting_message()
	errors.append_array([
		_expect(label + ", Yes, status", _status(screen),
			["Day 1", "Imperial Tribute Due: 7 days (30 Materials)"] + POPULATION_LINES + ["", "", ""]),
		_expect(label + ", Yes, favour part", _favour_part(screen), EMPTY_FAVOUR_PART),
		_expect(label + ", Yes, resources", _resources(screen), _resource_texts(50, 30, 20)),
		_expect(label + ", Yes, log and message", [_log_text(screen), _message(screen)], ["", NO_MESSAGE]),
		_expect(label + ", Yes, tasks", _entries(screen, "%TasksTab"), _new_tasks(screen)),
		_expect(label + ", Yes, task box", _task_box(screen), [3, -1, NOBLES_TASK]),
		_expect(label + ", Yes, assign", _assign(screen), REFUSED),
	])


func test_t66_a_missed_tribute_with_favours_banked() -> String:
	var errors := []
	var screen := _play_to_day_10(errors)
	var game: GameState = screen.game
	game.soldiers_favours = 2
	game.nobles_favours = 2
	game.resources.materials = 0
	game.tribute.days_until_due = 1
	_check_game_over_with_favours(screen, "T66 tribute", "[!] Imperial Tribute Due: 0 days (40 Materials)",
		"", "[!] Threat: small riot, strikes in 5 days", _resource_texts(1, 974, 32), GAME_OVER,
		["Day 11: WARNING: Failed to pay Imperial tribute! Consequences incoming..."], errors)
	screen.free()
	return _first_error(errors)


func test_t66_a_famine_with_favours_banked() -> String:
	var errors := []
	var screen := _play_to_day_10(errors)
	var game: GameState = screen.game
	game.soldiers_favours = 2
	game.nobles_favours = 2
	game.resources.biologics = 0
	game.population.hungry_days = 2
	_check_game_over_with_favours(screen, "T66 famine", "Imperial Tribute Due: 7 days (40 Materials)",
		HUNGER_3, T60_RIOT, _resource_texts(70, 0, 32), FAMINE, [
			"Day 11: The city went hungry. It needed 4 Biologics and had 1.",
			"Day 11: FAMINE: The city has starved.",
		], errors)
	screen.free()
	return _first_error(errors)
