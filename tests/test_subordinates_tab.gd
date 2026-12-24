extends RefCounted
## Tests T15, T16 and T47 from hub/specs/main-screen.md, under "Subordinates", and
## the other parts of rule M7.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const TAB := preload("res://scenes/ui/subordinates_tab.tscn")

const T15_TEXTS := [
	[
		"Administrator Vex",
		"Logistics: 2D6 | Security: D3 | Intelligence: 2D3",
	],
	[
		"Strategos Korrath",
		"Logistics: 2D3 | Security: D6+D10 | Intelligence: D6",
		"Need: Personal guard detail (not fulfilled)",
	],
	[
		"Courtier Illyana",
		"Logistics: D6+D10 | Security: D10 | Intelligence: 2D3",
		"Need: Luxurious quarters (not fulfilled)",
	],
]


func _seed_2_game() -> GameState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	return GameState.new(rng)


## The label texts of each child of %List, from top to bottom.
func _texts(tab: Control) -> Array:
	var entries := []
	for entry in tab.get_node("%List").get_children():
		var lines := []
		# Not owned by the scene, because refresh made them.
		for label in entry.find_children("*", "Label", true, false):
			lines.append(label.text)
		entries.append(lines)
	return entries


func _compare(label: String, got: Variant, expected: Variant) -> String:
	if got == expected:
		return ""
	return "%s: expected %s, got %s" % [label, expected, got]


## Every field of every subordinate, with the pools as copies of their dice.
func _fields(game: GameState) -> Array:
	var all := []
	for subordinate in game.subordinates:
		all.append([
			subordinate,
			subordinate.id,
			subordinate.name,
			subordinate.logistics.dice.duplicate(),
			subordinate.security.dice.duplicate(),
			subordinate.intelligence.dice.duplicate(),
			subordinate.need,
			subordinate.need_fulfilled,
			subordinate.current_task,
		])
	return all


func test_t15_new_game() -> String:
	var tab: Control = TAB.instantiate()
	tab.refresh(_seed_2_game())
	var got := _texts(tab)
	tab.free()
	return _compare("T15", got, T15_TEXTS)


func test_t16_second_refresh_shows_task_and_fulfilled_needs() -> String:
	var tab: Control = TAB.instantiate()
	var game := _seed_2_game()
	tab.refresh(game)
	var assigned := game.assign_subordinate_to_task("illyana", "audit")
	for subordinate in game.subordinates:
		subordinate.need_fulfilled = true
	tab.refresh(game)
	var count: int = tab.get_node("%List").get_child_count()
	var got := _texts(tab)
	tab.free()

	if not assigned:
		return "T16: the assignment was refused"
	if count != 3:
		return "T16: %%List expected 3 children after the second refresh, got %d" % count
	# Vex has no need, so that entry still has two lines.
	var expected := T15_TEXTS.duplicate(true)
	expected[1][2] = "Need: Personal guard detail (fulfilled)"
	expected[2][0] = "Courtier Illyana (Working on: Test Action: Administrative Audit)"
	expected[2][2] = "Need: Luxurious quarters (fulfilled)"
	return _compare("T16", got, expected)


func test_t47_injured() -> String:
	var tab: Control = TAB.instantiate()
	var game := _seed_2_game()
	var korrath := game.subordinates[1]
	var rows := [
		[3, "Strategos Korrath (Injured: 3 days)"],
		[2, "Strategos Korrath (Injured: 2 days)"],
		[1, "Strategos Korrath (Injured: 1 day)"],
		[0, "Strategos Korrath"],
	]
	var error := ""
	for row: Array in rows:
		korrath.injured_days = row[0]
		tab.refresh(game)
		var expected := T15_TEXTS.duplicate(true)
		expected[1][0] = row[1]
		if error == "":
			error = _compare("T47, injured_days %d" % row[0], _texts(tab), expected)
		if error == "":
			error = _compare("T47, injured_days after refresh", korrath.injured_days, row[0])
	tab.free()
	return error


func test_t47_injury_hides_a_task() -> String:
	var tab: Control = TAB.instantiate()
	var game := _seed_2_game()
	game.subordinates[1].injured_days = 1
	game.subordinates[1].current_task = "quota"
	var assigned := game.assign_subordinate_to_task("vex", "quota")
	tab.refresh(game)
	var got := _texts(tab)
	tab.free()

	if not assigned:
		return "T47: the assignment of vex was refused"
	var expected := T15_TEXTS.duplicate(true)
	expected[0][0] = "Administrator Vex (Working on: Foundry Quota)"
	expected[1][0] = "Strategos Korrath (Injured: 1 day)"
	var error := _compare("T47, injury and task", got, expected)
	if error == "":
		error = _compare("T47, injured_days after refresh", game.subordinates[1].injured_days, 1)
	return error


func test_m7_working_on_goes_away_when_the_task_completes() -> String:
	var tab: Control = TAB.instantiate()
	var game := _seed_2_game()
	game.assign_subordinate_to_task("illyana", "audit")
	for i in 4:
		game.advance_tick()
	tab.refresh(game)
	var before: String = _texts(tab)[2][0]
	game.advance_tick()
	tab.refresh(game)
	var after := _texts(tab)
	tab.free()

	var error := _compare("M7, one tick before completion", before,
			"Courtier Illyana (Working on: Test Action: Administrative Audit)")
	if error == "":
		error = _compare("M7, after completion", after, T15_TEXTS)
	return error


func test_edge_unknown_task_id_is_shown_as_it_is() -> String:
	var tab: Control = TAB.instantiate()
	var game := _seed_2_game()
	game.subordinates[0].current_task = "no_such_task"
	tab.refresh(game)
	var got := _texts(tab)
	tab.free()
	var expected := T15_TEXTS.duplicate(true)
	expected[0][0] = "Administrator Vex (Working on: no_such_task)"
	return _compare("Edge case, unknown task id", got, expected)


func test_edge_no_subordinates() -> String:
	var tab: Control = TAB.instantiate()
	var game := _seed_2_game()
	# Once on a new tab, and once on a tab that has entries to remove.
	var full := game.subordinates.duplicate()
	game.subordinates.clear()
	tab.refresh(game)
	var first: int = tab.get_node("%List").get_child_count()
	game.subordinates.assign(full)
	tab.refresh(game)
	var filled: int = tab.get_node("%List").get_child_count()
	game.subordinates.clear()
	tab.refresh(game)
	var last: int = tab.get_node("%List").get_child_count()
	tab.free()
	return _compare("Edge case, no subordinates: children when empty, full, empty",
			[first, filled, last], [0, 3, 0])


func test_m7_heading_and_label_styles() -> String:
	var tab: Control = TAB.instantiate()
	tab.refresh(_seed_2_game())
	var list: Node = tab.get_node("%List")
	var headings := []
	var variations := []
	for label in tab.find_children("*", "Label", true, false):
		if list.is_ancestor_of(label):
			variations.append(String(label.theme_type_variation))
		else:
			headings.append([label.text, String(label.theme_type_variation)])
	var in_scroll := false
	for scroll in tab.find_children("*", "ScrollContainer", true, false):
		in_scroll = in_scroll or scroll.is_ancestor_of(list)
	tab.free()

	var error := _compare("M7 heading", headings, [["YOUR SUBORDINATES", "HeadingLabel"]])
	if error == "":
		error = _compare("M7 entry label styles", variations,
				["NameLabel", "", "NameLabel", "", "", "NameLabel", "", ""])
	if error == "" and not in_scroll:
		error = "M7: %List is not inside a ScrollContainer"
	return error


func test_m1_refresh_does_not_change_the_game() -> String:
	var tab: Control = TAB.instantiate()
	var game := _seed_2_game()
	game.assign_subordinate_to_task("illyana", "audit")
	game.subordinates[1].need_fulfilled = true
	var fields := _fields(game)
	var rng_state := game.rng.state
	tab.refresh(game)
	tab.refresh(game)
	tab.free()
	var error := _compare("M1, subordinates after refresh", _fields(game), fields)
	if error == "":
		error = _compare("M1, rng.state after refresh", game.rng.state, rng_state)
	return error
