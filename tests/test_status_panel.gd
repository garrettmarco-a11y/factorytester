extends RefCounted
## Tests T11, T36, T45, T46 and T55 to T57 from hub/specs/main-screen.md, under
## "Status" (rules M2 and M17).
## Each method starting with "test_" returns "" to pass, or a message to fail.

const PANEL := preload("res://scenes/ui/status_panel.tscn")

## The labels of the ten lines, from top to bottom.
const LINES := ["DayLabel", "TributeLabel", "PopulationLabel", "FoodLabel", "HungerLabel",
	"ThreatLabel", "FreezeLabel", "InformantsLabel", "SoldiersLabel", "NoblesLabel"]
const BUTTONS := ["%GarrisonButton", "%DelayButton", "%HoldButton"]

## The rows of T11: day, days until due, amount, day text, tribute text.
const T11_ROWS := [
	[1, 7, 30, "Day 1", "Imperial Tribute Due: 7 days (30 Materials)"],
	[4, 4, 30, "Day 4", "Imperial Tribute Due: 4 days (30 Materials)"],
	[5, 3, 30, "Day 5", "[!] Imperial Tribute Due: 3 days (30 Materials)"],
	[6, 2, 30, "Day 6", "[!] Imperial Tribute Due: 2 days (30 Materials)"],
	[7, 1, 30, "Day 7", "[!] Imperial Tribute Due: 1 day (30 Materials)"],
	[8, 0, 30, "Day 8", "[!] Imperial Tribute Due: 0 days (30 Materials)"],
	[8, 10, 40, "Day 8", "Imperial Tribute Due: 10 days (40 Materials)"],
]

## T36, step 1: the population, food and hunger texts of a new game.
const T36_NEW_GAME := ["Population: 4,000", "Food: 4 Biologics eaten each day", ""]
## T36, step 2: Biologics before the meal, hungry days after it, hunger text.
const T36_MEALS := [
	[0, 1, "[!] Hungry Days in a Row: 1 of 3"],
	[3, 2, "[!] Hungry Days in a Row: 2 of 3"],
	[4, 0, ""],
	[5, 0, ""],
	[0, 1, "[!] Hungry Days in a Row: 1 of 3"],
	[1, 2, "[!] Hungry Days in a Row: 2 of 3"],
	[2, 3, "[!] Hungry Days in a Row: 3 of 3"],
]
## T36, step 3: size, population text, food text.
const T36_SIZES := [
	[0, "Population: 0", "Food: 0 Biologics eaten each day"],
	[999, "Population: 999", "Food: 0 Biologics eaten each day"],
	[1000, "Population: 1,000", "Food: 1 Biologics eaten each day"],
	[12000, "Population: 12,000", "Food: 12 Biologics eaten each day"],
	[1234567, "Population: 1,234,567", "Food: 1234 Biologics eaten each day"],
]

## T45: kind, is_large, days_left, riot_days, threat text. An empty list for the
## first four stands for no threat.
const T45_ROWS := [
	[[], ""],
	[[Threat.Kind.GANG_RAID, false, 3, 0], "[!] Threat: small underhive gang raid, strikes in 3 days"],
	[[Threat.Kind.GANG_RAID, true, 4, 0], "[!] Threat: large underhive gang raid, strikes in 4 days"],
	[[Threat.Kind.BANDIT_RAID, false, 2, 0], "[!] Threat: small outland bandit raid, strikes in 2 days"],
	[[Threat.Kind.BANDIT_RAID, true, 1, 0], "[!] Threat: large outland bandit raid, strikes in 1 day"],
	[[Threat.Kind.RIOT, false, 3, 0], "[!] Threat: small riot, strikes in 3 days"],
	[[Threat.Kind.RIOT, true, 1, 0], "[!] Threat: large riot, strikes in 1 day"],
	[[Threat.Kind.RIOT, false, 0, 1], "[!] Threat: small riot, has lasted 1 day"],
	[[Threat.Kind.RIOT, true, 0, 2], "[!] Threat: large riot, has lasted 2 days"],
	[[Threat.Kind.RIOT, true, 0, 11], "[!] Threat: large riot, has lasted 11 days"],
	[[], ""],
]
const FROZEN := "[!] Work Frozen: paying tasks will not advance on the next day"
## T46: frozen_days, freeze text.
const T46_ROWS := [[0, ""], [1, FROZEN], [2, FROZEN], [0, ""]]

## T55, once the task has arrived: informant_days, informants text.
const T55_ROWS := [
	[0, "Informants: not active"],
	[15, "Informants: active for 15 days"],
	[2, "Informants: active for 2 days"],
	[1, "Informants: active for 1 day"],
	[0, "Informants: not active"],
]
## What T56 says of a button. The panel does not enable any button yet, so for now
## the test expects ENABLED to be shown and disabled. The order that enables the
## buttons changes this.
const HIDDEN := "hidden"
const DISABLED := "disabled"
const ENABLED := "enabled"
## T56: added tasks, soldiers' favours, nobles' favours, whether there is a threat,
## other fields set to true, soldiers text, garrison button, nobles text, delay
## button, hold button.
const T56_ROWS := [
	[[], 1, 1, true, [], "", HIDDEN, "", HIDDEN, HIDDEN],
	[["garrison"], 0, 0, false, [], "Soldiers' Favours: 0 of 2", DISABLED, "", HIDDEN, HIDDEN],
	[["garrison"], 1, 0, false, [], "Soldiers' Favours: 1 of 2", DISABLED, "", HIDDEN, HIDDEN],
	[["garrison"], 1, 0, true, [], "Soldiers' Favours: 1 of 2", ENABLED, "", HIDDEN, HIDDEN],
	[["garrison"], 2, 0, true, [], "Soldiers' Favours: 2 of 2", ENABLED, "", HIDDEN, HIDDEN],
	[["garrison"], 0, 0, true, [], "Soldiers' Favours: 0 of 2", DISABLED, "", HIDDEN, HIDDEN],
	[["nobles"], 0, 0, false, [], "", HIDDEN, "Nobles' Favours: 0 of 2", DISABLED, DISABLED],
	[["nobles"], 0, 1, false, [], "", HIDDEN, "Nobles' Favours: 1 of 2", ENABLED, ENABLED],
	[["nobles"], 0, 2, false, [], "", HIDDEN, "Nobles' Favours: 2 of 2", ENABLED, ENABLED],
	[["nobles"], 0, 1, false, ["tribute:is_delayed"], "", HIDDEN,
		"Nobles' Favours: 1 of 2", DISABLED, ENABLED],
	[["nobles"], 0, 1, false, ["tribute:is_held"], "", HIDDEN,
		"Nobles' Favours: 1 of 2 (hold waiting)", ENABLED, DISABLED],
	[["nobles"], 0, 2, false, ["tribute:is_delayed", "tribute:is_held"], "", HIDDEN,
		"Nobles' Favours: 2 of 2 (hold waiting)", DISABLED, DISABLED],
	[["nobles"], 0, 0, false, ["tribute:is_held"], "", HIDDEN,
		"Nobles' Favours: 0 of 2 (hold waiting)", DISABLED, DISABLED],
	[["garrison", "nobles"], 2, 2, true, [], "Soldiers' Favours: 2 of 2", ENABLED,
		"Nobles' Favours: 2 of 2", ENABLED, ENABLED],
	[["garrison", "nobles"], 2, 2, true, ["tribute:failed"], "Soldiers' Favours: 2 of 2", DISABLED,
		"Nobles' Favours: 2 of 2", DISABLED, DISABLED],
	[["garrison", "nobles"], 2, 2, true, ["population:starved"], "Soldiers' Favours: 2 of 2", DISABLED,
		"Nobles' Favours: 2 of 2", DISABLED, DISABLED],
	[[], 0, 0, false, [], "", HIDDEN, "", HIDDEN, HIDDEN],
]


func _new_game() -> GameState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	return GameState.new(rng)


func _set_row(game: GameState, row: Array) -> void:
	game.day = row[0]
	game.tribute.days_until_due = row[1]
	game.tribute.amount = row[2]


## Compares the whole text of the day and tribute labels. Returns "" or a message.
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


## Everything T36 says a refresh must leave alone.
func _population_state(game: GameState) -> Array:
	return [game.population.size, game.population.hungry_days, game.population.starved,
		game.resources.materials, game.resources.biologics, game.resources.minerals, game.rng.state]


## Refreshes, and compares the population, food and hunger texts with these.
## Also checks that the refresh changed nothing. Returns "" or a message.
func _refresh_and_check(panel: Control, game: GameState, label: String, expected: Array) -> String:
	var before := _population_state(game)
	panel.refresh(game)
	var after := _population_state(game)
	if after != before:
		return "%s: refresh changed the game from %s to %s" % [label, before, after]
	var got := ["%PopulationLabel", "%FoodLabel", "%HungerLabel"].map(
		func(path: String) -> String: return panel.get_node(path).text)
	if got != expected:
		return "%s: expected %s, got %s" % [label, expected, got]
	# An empty line must keep its place.
	if not panel.get_node("%HungerLabel").visible:
		return "%s: the hunger label is hidden" % label
	return ""


## One panel and one game go through all three steps.
func test_t36_population_food_and_hunger() -> String:
	var panel: Control = PANEL.instantiate()
	var game := _new_game()
	var errors := [_refresh_and_check(panel, game, "T36 (new game)", T36_NEW_GAME)]
	for i in T36_MEALS.size():
		var row: Array = T36_MEALS[i]
		var label := "T36 (meal %d, %d Biologics)" % [i + 1, row[0]]
		game.resources.biologics = row[0]
		game.population.eat(game.resources, 2)
		if game.population.hungry_days != row[1]:
			errors.append("%s: expected %d hungry days, got %d" % [
				label, row[1], game.population.hungry_days])
		errors.append(_refresh_and_check(panel, game, label,
			[T36_NEW_GAME[0], T36_NEW_GAME[1], row[2]]))
	for row in T36_SIZES:
		game.population.size = row[0]
		# The hunger line stays as the last meal left it.
		errors.append(_refresh_and_check(panel, game, "T36 (size %d)" % row[0],
			[row[1], row[2], T36_MEALS[-1][2]]))
	panel.free()
	for error in errors:
		if error != "":
			return error
	return ""


func _make_threat(fields: Array) -> Threat:
	if fields.is_empty():
		return null
	var threat := Threat.new()
	threat.kind = fields[0]
	threat.is_large = fields[1]
	threat.days_left = fields[2]
	threat.riot_days = fields[3]
	return threat


## Everything T45 and T46 say a refresh must leave alone.
func _threat_state(game: GameState) -> Array:
	var fields := []
	if game.threat != null:
		fields = [game.threat.kind, game.threat.is_large, game.threat.days_left, game.threat.riot_days]
	return [game.threat, fields, game.frozen_days, game.rng.state]


## The names of the labels in the panel, from top to bottom.
func _line_names(panel: Control) -> Array:
	return panel.find_children("*", "Label").map(func(line: Node) -> String: return line.name)


## Refreshes, and compares all ten texts: those of a new game, these two, and three
## empty ones. Also checks the order of the lines, that both labels are visible and
## that the refresh changed nothing. Returns "" or a message.
func _check_threat_and_freeze(panel: Control, game: GameState, label: String, threat_text: String,
		freeze_text: String) -> String:
	var before := _threat_state(game)
	panel.refresh(game)
	var after := _threat_state(game)
	if after != before:
		return "%s: refresh changed the game from %s to %s" % [label, before, after]
	if _line_names(panel) != LINES:
		return "%s: expected the lines %s, got %s" % [label, LINES, _line_names(panel)]
	var got := LINES.map(func(line: String) -> String: return panel.get_node("%" + line).text)
	var expected := [T11_ROWS[0][3], T11_ROWS[0][4]] + T36_NEW_GAME + [threat_text, freeze_text, "", "", ""]
	if got != expected:
		return "%s: expected %s, got %s" % [label, expected, got]
	# An empty line must keep its place.
	for path in ["%ThreatLabel", "%FreezeLabel"]:
		if not panel.get_node(path).visible:
			return "%s: %s is hidden" % [label, path]
	return ""


func test_t45_threat_line() -> String:
	var panel: Control = PANEL.instantiate()
	var game := _new_game()
	var error := ""
	for i in T45_ROWS.size():
		game.threat = _make_threat(T45_ROWS[i][0])
		if error == "":
			error = _check_threat_and_freeze(panel, game, "T45 (row %d)" % (i + 1), T45_ROWS[i][1], "")
	panel.free()
	return error


func test_t46_freeze_line() -> String:
	var panel: Control = PANEL.instantiate()
	var game := _new_game()
	var error := ""
	for i in T46_ROWS.size():
		game.frozen_days = T46_ROWS[i][0]
		if error == "":
			error = _check_threat_and_freeze(panel, game, "T46 (row %d)" % (i + 1), "", T46_ROWS[i][1])
	panel.free()
	return error


func _child_names(node: Node) -> Array:
	return node.get_children().map(func(child: Node) -> String: return child.name)


func test_m2_order_of_the_lines() -> String:
	var panel: Control = PANEL.instantiate()
	var got := [_line_names(panel), _child_names(panel), _child_names(panel.get_node("SoldiersRow")),
		_child_names(panel.get_node("NoblesRow"))]
	panel.free()
	var expected := [
		LINES,
		["DayLabel", "TributeLabel", "PopulationLabel", "FoodLabel", "HungerLabel", "ThreatLabel",
			"FreezeLabel", "InformantsLabel", "SoldiersRow", "NoblesRow"],
		["SoldiersLabel", "GarrisonButton"],
		["NoblesLabel", "DelayButton", "HoldButton"],
	]
	return "" if got == expected else "M2 order: expected %s, got %s" % [expected, got]


func test_m17_button_texts() -> String:
	var panel: Control = PANEL.instantiate()
	var got := BUTTONS.map(func(path: String) -> String: return panel.get_node(path).text)
	panel.free()
	var expected := ["Call In Garrison", "Delay Tribute", "Hold Demand"]
	return "" if got == expected else "M17 texts: expected %s, got %s" % [expected, got]


## The sizes that keep everything in place when a line or a button appears.
func test_m17_minimum_sizes() -> String:
	var panel: Control = PANEL.instantiate()
	var got := ["SoldiersRow", "NoblesRow", "%SoldiersLabel", "%NoblesLabel"].map(
		func(path: String) -> Vector2: return panel.get_node(path).custom_minimum_size)
	panel.free()
	var expected := [Vector2(0, 33), Vector2(0, 33), Vector2(290, 0), Vector2(290, 0)]
	return "" if got == expected else "M17 sizes: expected %s, got %s" % [expected, got]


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


## Everything T55 to T57 say a refresh or a press must leave alone.
func _favour_state(game: GameState) -> Array:
	return [game.informant_days, game.soldiers_favours, game.nobles_favours, game.tribute.days_until_due,
		game.tribute.amount, game.tribute.is_delayed, game.tribute.is_held, game.tribute.failed,
		game.population.starved, game.tasks.map(func(task: SimTask) -> String: return task.id),
		game.events_log.duplicate(), _threat_state(game)]


## Refreshes, and compares the last three lines with these texts and the three
## buttons with these states: HIDDEN, DISABLED or ENABLED. Also checks that the
## labels and rows are visible and that the refresh changed nothing.
## Returns "" or a message.
func _check_favours(panel: Control, game: GameState, label: String, texts: Array, buttons: Array) -> String:
	var before := _favour_state(game)
	panel.refresh(game)
	var after := _favour_state(game)
	if after != before:
		return "%s: refresh changed the game from %s to %s" % [label, before, after]
	var got := ["%InformantsLabel", "%SoldiersLabel", "%NoblesLabel"].map(
		func(path: String) -> String: return panel.get_node(path).text)
	if got != texts:
		return "%s: expected %s, got %s" % [label, texts, got]
	# An empty line must keep its place.
	for path in ["%InformantsLabel", "SoldiersRow", "%SoldiersLabel", "NoblesRow", "%NoblesLabel"]:
		if not panel.get_node(path).visible:
			return "%s: %s is hidden" % [label, path]
	for i in BUTTONS.size():
		var button: Button = panel.get_node(BUTTONS[i])
		if button.visible != (buttons[i] != HIDDEN):
			return "%s: %s expected %s, got visible %s" % [label, BUTTONS[i], buttons[i], button.visible]
		# A later order enables the buttons. Until then ENABLED is disabled too.
		if not button.disabled:
			return "%s: %s is enabled" % [label, BUTTONS[i]]
	return ""


func test_t55_informants_line() -> String:
	var panel: Control = PANEL.instantiate()
	var hidden := [HIDDEN, HIDDEN, HIDDEN]
	var game := _new_game()
	var errors := [_check_favours(panel, game, "T55 (new game)", ["", "", ""], hidden)]
	_add_later_task(game, "informants")
	for i in T55_ROWS.size():
		game.informant_days = T55_ROWS[i][0]
		errors.append(_check_favours(panel, game, "T55 (row %d)" % (i + 2), [T55_ROWS[i][1], "", ""], hidden))
	errors.append(_check_favours(panel, _new_game(), "T55 (another new game)", ["", "", ""], hidden))
	panel.free()
	for error in errors:
		if error != "":
			return error
	return ""


## A seed 2 game with the first five values of a row of T56.
func _favour_game(row: Array) -> GameState:
	var game := _new_game()
	for id in row[0]:
		_add_later_task(game, id)
	game.soldiers_favours = row[1]
	game.nobles_favours = row[2]
	if row[3]:
		game.threat = _make_threat([Threat.Kind.RIOT, false, 3, 0])
	for path in row[4]:
		game.set_indexed(path, true)
	return game


func test_t56_favour_lines_and_buttons() -> String:
	var panel: Control = PANEL.instantiate()
	var error := ""
	for i in T56_ROWS.size():
		var row: Array = T56_ROWS[i]
		var game := _favour_game(row)
		for path in row[4]:
			if error == "" and game.get_indexed(path) != true:
				error = "T56 (row %d): the test did not set %s" % [i + 1, path]
		if error == "":
			error = _check_favours(panel, game, "T56 (row %d)" % (i + 1), ["", row[5], row[7]],
					[row[6], row[8], row[9]])
	panel.free()
	return error


func test_t57_signals() -> String:
	var panel: Control = PANEL.instantiate()
	var game := _favour_game([["garrison", "nobles"], 2, 2, true, []])
	panel.refresh(game)
	var before := _favour_state(game)
	var got := []
	panel.garrison_pressed.connect(func() -> void: got.append("garrison"))
	panel.delay_pressed.connect(func() -> void: got.append("delay"))
	panel.hold_pressed.connect(func() -> void: got.append("hold"))
	var expected := {"%GarrisonButton": "garrison", "%DelayButton": "delay", "%HoldButton": "hold"}
	var error := ""
	for path in expected:
		got.clear()
		panel.get_node(path).pressed.emit()
		if error == "" and got != [expected[path]]:
			error = "T57: pressing %s expected %s, got %s" % [path, [expected[path]], got]
		if error == "" and _favour_state(game) != before:
			error = "T57: pressing %s changed the game from %s to %s" % [path, before, _favour_state(game)]
	panel.free()
	return error
