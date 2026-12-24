extends RefCounted
## Tests T11, T36, T45 and T46 from hub/specs/main-screen.md, under "Status" (rule M2).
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


## Refreshes, and compares all seven texts: those of a new game, then these two.
## Also checks that both labels are visible and that the refresh changed nothing.
## Returns "" or a message.
func _check_threat_and_freeze(panel: Control, game: GameState, label: String, threat_text: String,
		freeze_text: String) -> String:
	var before := _threat_state(game)
	panel.refresh(game)
	var after := _threat_state(game)
	if after != before:
		return "%s: refresh changed the game from %s to %s" % [label, before, after]
	var got := panel.get_children().map(func(line: Node) -> String: return line.text)
	var expected := [T11_ROWS[0][3], T11_ROWS[0][4]] + T36_NEW_GAME + [threat_text, freeze_text]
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


func test_m2_order_of_the_lines() -> String:
	var panel: Control = PANEL.instantiate()
	var got := panel.get_children().map(func(node: Node) -> String: return node.name)
	panel.free()
	var expected := ["DayLabel", "TributeLabel", "PopulationLabel", "FoodLabel", "HungerLabel",
		"ThreatLabel", "FreezeLabel"]
	return "" if got == expected else "M2 order: expected %s, got %s" % [expected, got]
