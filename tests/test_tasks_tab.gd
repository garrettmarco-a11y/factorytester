extends RefCounted
## Tests T17 to T22, T29, T37, T48, T58 and T59 from hub/specs/main-screen.md, under "Tasks" and
## "Tasks tab after game over" (rules M8, M9 and M13), and the edge cases that touch the Tasks tab.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const TAB := preload("res://scenes/ui/tasks_tab.tscn")

const SUBORDINATE_NAMES := ["Administrator Vex", "Strategos Korrath", "Courtier Illyana"]
const TASK_NAMES := [
	"Foundry Quota",
	"Hydroponics Harvest",
	"Test Action: Administrative Audit",
]
const AUDIT := "Test Action: Administrative Audit"
## Places in the boxes of a new game.
const ILLYANA_INDEX := 2
const AUDIT_INDEX := 2


func _new_game() -> GameState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	return GameState.new(rng)


## The entries of a new game. An empty assigned_line means that quota has none.
## The descriptions come from the tasks, as tasks.md owns their wording.
func _new_entries(game: GameState, assigned_line: String = "") -> Array:
	var quota := ["Foundry Quota (Logistics)", "0/15 (0.0%)", "Pays: 12 Materials"]
	if assigned_line != "":
		quota.append(assigned_line)
	var entries := [
		quota,
		["Hydroponics Harvest (Logistics)", "0/15 (0.0%)", "Pays: 12 Biologics"],
		["Test Action: Administrative Audit (Intelligence)", "0/5 (0.0%)"],
	]
	for i in entries.size():
		entries[i].append("Description: " + game.tasks[i].description)
	return entries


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


## The texts of all labels under this node, from top to bottom.
func _texts(node: Node) -> Array:
	return node.find_children("*", "Label", true, false).map(
		func(label: Node) -> String: return label.text)


## The label texts of each entry in the list.
func _entries(tab: Control) -> Array:
	return tab.get_node("%List").get_children().map(_texts)


func _choices(tab: Control, path: String) -> Array:
	var box: OptionButton = tab.get_node(path)
	return range(box.item_count).map(func(i: int) -> String: return box.get_item_text(i))


func _selected(tab: Control) -> Array:
	return [tab.get_node("%SubordinateBox").selected, tab.get_node("%TaskBox").selected]


## Chooses an item the way a player does.
func _choose(tab: Control, path: String, index: int) -> void:
	var box: OptionButton = tab.get_node(path)
	box.select(index)
	box.item_selected.emit(index)


## Presses Assign once and returns every signal sent, as [subordinate, task].
func _press_assign(tab: Control) -> Array:
	var got := []
	var record := func(subordinate_id: String, task_id: String) -> void:
		got.append([subordinate_id, task_id])
	tab.assign_requested.connect(record)
	tab.get_node("%AssignButton").pressed.emit()
	tab.assign_requested.disconnect(record)
	return got


## Everything a refresh or a press could wrongly change, as one value.
func _snapshot(game: GameState) -> Array:
	var result := [game.rng.state, game.day, game.events_log.duplicate(), game.completed_tasks.size()]
	for task in game.tasks:
		result.append([task, task.id, task.name, task.area, task.progress, task.required_progress,
			task.assigned_subordinates.duplicate(), task.description, task.duration_ticks])
	for subordinate in game.subordinates:
		result.append([subordinate, subordinate.id, subordinate.name, subordinate.current_task,
			subordinate.need, subordinate.need_fulfilled, str(subordinate.logistics),
			str(subordinate.security), str(subordinate.intelligence)])
	return result


func test_t17_new_game_list() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	tab.refresh(game)
	var error := _expect("T17", _entries(tab), _new_entries(game))
	tab.free()
	return error


func test_t18_progress_and_assignment() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	tab.refresh(game)
	game.tasks[0].progress = 10
	game.tasks[1].progress = 1
	game.tasks[2].progress = 4
	game.assign_subordinate_to_task("illyana", "audit")
	tab.refresh(game)

	var entries := _entries(tab)
	var error := _expect("T18: number of entries", entries.size(), 3)
	if error == "":
		error = _first_error([
			_expect("T18: progress texts", entries.map(func(texts: Array) -> String: return texts[1]),
				["10/15 (66.7%)", "1/15 (6.7%)", "4/5 (80.0%)"]),
			_expect("T18: number of lines", entries.map(func(texts: Array) -> int: return texts.size()),
				[4, 4, 4]),
			_expect("T18: entries with an assigned line", entries.map(func(texts: Array) -> bool:
				return texts.any(func(text: String) -> bool: return text.begins_with("Assigned to:"))),
				[false, false, true]),
			_expect("T18: audit entry", entries[2], [
				"Test Action: Administrative Audit (Intelligence)",
				"4/5 (80.0%)",
				"Assigned to: Courtier Illyana",
				"Description: " + game.tasks[2].description,
			]),
		])
	var bar_values := [66.7, 6.7, 80.0]
	for i in 3:
		if error != "":
			break
		var bars := tab.get_node("%List").get_child(i).find_children("*", "ProgressBar", true, false)
		error = _expect("T18: bars in entry %d" % i, bars.size(), 1)
		if error != "":
			break
		var bar: ProgressBar = bars[0]
		if absf(bar.value - bar_values[i]) > 0.1:
			error = "T18: bar %d expected about %s, got %s" % [i, bar_values[i], bar.value]
		elif bar.min_value != 0.0 or bar.max_value != 100.0 or bar.show_percentage:
			error = "T18: bar %d must go from 0 to 100 without its own number" % i
		elif not bar.get_parent() is HBoxContainer or _texts(bar.get_parent()) != [entries[i][1]]:
			error = "T18: bar %d is not beside its progress text" % i
	tab.free()
	return error


func test_t19_no_description() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	tab.refresh(game)
	game.tasks[0].description = ""
	tab.refresh(game)
	var entries := _entries(tab)
	var error := _first_error([
		_expect("T19: number of entries", entries.size(), 3),
		_expect("T19: quota entry", entries[0],
			["Foundry Quota (Logistics)", "0/15 (0.0%)", "Pays: 12 Materials"]),
	])
	tab.free()
	return error


func test_t20_choices_and_nothing_chosen() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	var error := ""
	for state in ["first refresh", "second refresh", "vex assigned to quota"]:
		if state == "vex assigned to quota":
			game.assign_subordinate_to_task("vex", "quota")
		tab.refresh(game)
		if error == "":
			error = _first_error([
				_expect("T20 (%s): selected" % state, _selected(tab), [-1, -1]),
				_expect("T20 (%s): box texts" % state,
					[tab.get_node("%SubordinateBox").text, tab.get_node("%TaskBox").text], ["", ""]),
				_expect("T20 (%s): subordinates" % state,
					_choices(tab, "%SubordinateBox"), SUBORDINATE_NAMES),
				_expect("T20 (%s): tasks" % state, _choices(tab, "%TaskBox"), TASK_NAMES),
			])
	tab.free()
	return error


func test_t21_assign_sends_the_chosen_ids() -> String:
	var tab: Control = TAB.instantiate()
	tab.refresh(_new_game())
	var error := _expect("T21: both empty", _press_assign(tab), [["", ""]])
	_choose(tab, "%SubordinateBox", ILLYANA_INDEX)
	if error == "":
		error = _expect("T21: subordinate only", _press_assign(tab), [["illyana", ""]])
	_choose(tab, "%TaskBox", AUDIT_INDEX)
	if error == "":
		error = _expect("T21: both chosen", _press_assign(tab), [["illyana", "audit"]])
	tab.free()
	return error


func test_t21_task_only() -> String:
	var tab: Control = TAB.instantiate()
	tab.refresh(_new_game())
	_choose(tab, "%TaskBox", AUDIT_INDEX)
	var error := _expect("T21: task only", _press_assign(tab), [["", "audit"]])
	tab.free()
	return error


func test_t22_choices_survive() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	tab.refresh(game)
	_choose(tab, "%SubordinateBox", ILLYANA_INDEX)
	_choose(tab, "%TaskBox", AUDIT_INDEX)
	var subordinate_box: OptionButton = tab.get_node("%SubordinateBox")
	var task_box: OptionButton = tab.get_node("%TaskBox")

	tab.refresh(game)
	var error := _first_error([
		_expect("T22 (refresh): selected", _selected(tab), [ILLYANA_INDEX, AUDIT_INDEX]),
		_expect("T22 (refresh): box texts", [subordinate_box.text, task_box.text],
			["Courtier Illyana", AUDIT]),
	])

	game.assign_subordinate_to_task("illyana", "audit")
	for i in 5:
		game.advance_tick()
	# Twice, as the name must also survive a refresh in which it was missing.
	for i in 2:
		tab.refresh(game)
		if error == "":
			error = _first_error([
				_expect("T22 (finished): tasks", _choices(tab, "%TaskBox"), TASK_NAMES.slice(0, 2)),
				_expect("T22 (finished): entries", _entries(tab).size(), 2),
				_expect("T22 (finished): selected", _selected(tab), [ILLYANA_INDEX, -1]),
				_expect("T22 (finished): task box text", task_box.text, AUDIT),
				_expect("T22 (finished): Assign", _press_assign(tab), [["illyana", "audit"]]),
			])

	tab.refresh(_new_game())
	if error == "":
		error = _first_error([
			_expect("T22 (new game): tasks", _choices(tab, "%TaskBox"), TASK_NAMES),
			_expect("T22 (new game): selected", _selected(tab), [ILLYANA_INDEX, AUDIT_INDEX]),
			_expect("T22 (new game): task box text", task_box.text, AUDIT),
			_expect("T22 (new game): Assign", _press_assign(tab), [["illyana", "audit"]]),
		])
	tab.free()
	return error


## The choice is kept by id, not by its place in the box.
func test_t22_choice_follows_its_id() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	tab.refresh(game)
	_choose(tab, "%TaskBox", AUDIT_INDEX)
	game.tasks.remove_at(0)
	tab.refresh(game)
	var error := _first_error([
		_expect("T22 (moved): selected", tab.get_node("%TaskBox").selected, AUDIT_INDEX - 1),
		_expect("T22 (moved): text", tab.get_node("%TaskBox").text, AUDIT),
	])
	tab.free()
	return error


func test_t29_game_over() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	var button: Button = tab.get_node("%AssignButton")
	var boxes := [tab.get_node("%SubordinateBox"), tab.get_node("%TaskBox")]
	var box_state := func() -> Array:
		return boxes.map(func(box: OptionButton) -> Array: return [box.disabled, box.selected, box.text])
	var chosen := [[false, ILLYANA_INDEX, "Courtier Illyana"], [false, AUDIT_INDEX, AUDIT]]

	tab.refresh(game)
	var errors := [_expect("T29 (new game): Assign disabled", button.disabled, false)]
	_choose(tab, "%SubordinateBox", ILLYANA_INDEX)
	_choose(tab, "%TaskBox", AUDIT_INDEX)
	game.tribute.failed = true
	tab.refresh(game)
	errors.append_array([
		_expect("T29 (game over): Assign disabled", button.disabled, true),
		_expect("T29 (game over): boxes", box_state.call(), chosen),
		# M13: the tab still reports every press.
		_expect("T29 (game over): press reported", _press_assign(tab), [["illyana", "audit"]]),
	])
	_choose(tab, "%SubordinateBox", 0)
	tab.refresh(game)
	errors.append(_expect("T29 (game over): a new choice is kept", boxes[0].text, "Administrator Vex"))
	_choose(tab, "%SubordinateBox", ILLYANA_INDEX)
	tab.refresh(_new_game())
	errors.append_array([
		_expect("T29 (next game): Assign disabled", button.disabled, false),
		_expect("T29 (next game): boxes", box_state.call(), chosen),
	])
	tab.free()
	return _first_error(errors)


func test_m9_one_signal_per_press_after_refreshes() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	var got := []
	tab.assign_requested.connect(
		func(subordinate_id: String, task_id: String) -> void: got.append([subordinate_id, task_id]))
	tab.refresh(game)
	_choose(tab, "%SubordinateBox", 0)
	_choose(tab, "%TaskBox", 0)
	var error := ""
	for press in range(1, 4):
		tab.refresh(game)
		tab.refresh(game)
		if error == "":
			error = _expect("M9: signals before press %d" % press, got.size(), press - 1)
		tab.get_node("%AssignButton").pressed.emit()
		if error == "":
			error = _expect("M9: signals after press %d" % press, got.size(), press)
	if error == "":
		error = _expect("M9: ids sent", got, [["vex", "quota"], ["vex", "quota"], ["vex", "quota"]])
	tab.free()
	return error


func test_t37_one_two_and_three_workers() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	tab.refresh(game)
	var error := _expect("T37 nobody", _entries(tab), _new_entries(game))
	for row: Array in [
		["illyana", "Assigned to: Courtier Illyana"],
		["vex", "Assigned to: Courtier Illyana, Administrator Vex"],
		["korrath", "Assigned to: Courtier Illyana, Administrator Vex, Strategos Korrath"],
	]:
		var accepted := game.assign_subordinate_to_task(row[0], "quota")
		tab.refresh(game)
		if error == "":
			error = _first_error([
				_expect("T37 assign %s" % row[0], accepted, true),
				_expect("T37 entries after %s" % row[0], _entries(tab), _new_entries(game, row[1])),
			])
	tab.free()
	return error


## Refreshes the tab and compares the list, both boxes and what Assign sends.
## task_box is [number of choices, selected, text].
func _check_t48(step: String, tab: Control, game: GameState, response_entry: Array, task_box: Array,
		sent: Array) -> String:
	tab.refresh(game)
	var entries := _new_entries(game)
	if not response_entry.is_empty():
		entries.append(response_entry)
	var box: OptionButton = tab.get_node("%TaskBox")
	return _first_error([
		_expect("T48 (%s): entries" % step, _entries(tab), entries),
		_expect("T48 (%s): task box" % step, [box.item_count, box.selected, box.text], task_box),
		_expect("T48 (%s): subordinates" % step, _choices(tab, "%SubordinateBox"), SUBORDINATE_NAMES),
		_expect("T48 (%s): Assign" % step, _press_assign(tab), [sent]),
	])


## Without the step that injures Korrath, which needs `injured_days`.
func test_t48_the_response_task_and_what_is_left() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	var raid := "Stop the Gang Raid"
	var riot := "Put Down the Riot"
	var raid_entry := [raid + " (Security)", "5/12 (41.7%)",
		"Assigned to: Strategos Korrath, Administrator Vex", "Description: Test one"]
	var riot_entry := [riot + " (Security)", "0/24 (0.0%)", "Description: Test two"]
	var sent := ["korrath", "response"]

	game.add_task("response", raid, Subordinate.GovernanceArea.SECURITY, 12, "Test one", -1, -1, 0, true)
	game.tasks[3].progress = 5
	var errors := [
		_expect("T48: korrath to response", game.assign_subordinate_to_task("korrath", "response"), true),
		_expect("T48: vex to response", game.assign_subordinate_to_task("vex", "response"), true),
		_check_t48("raid", tab, game, raid_entry, [4, -1, ""], ["", ""]),
	]
	_choose(tab, "%SubordinateBox", 1)
	_choose(tab, "%TaskBox", 3)
	errors.append(_check_t48("chosen", tab, game, raid_entry, [4, 3, raid], sent))
	game.tasks.pop_back()
	errors.append(_check_t48("raid gone", tab, game, [], [3, -1, raid], sent))
	game.add_task("response", riot, Subordinate.GovernanceArea.SECURITY, 24, "Test two", -1, -1, 0, true)
	errors.append(_check_t48("riot", tab, game, riot_entry, [4, 3, riot], sent))
	game.tasks.pop_back()
	errors.append(_check_t48("riot gone", tab, game, [], [3, -1, riot], sent))
	errors.append(_check_t48("new game", tab, _new_game(), [], [3, -1, riot], sent))
	errors.append(_expect("T48: subordinate box", tab.get_node("%SubordinateBox").selected, 1))
	tab.free()
	return _first_error(errors)


## Adds `informants`, `garrison` or `nobles` as in hub/specs/favours.md, F1. Logs nothing.
func _add_later_task(game: GameState, id: String) -> void:
	var row: Array = {
		"informants": ["Informant Network", 10, "Build a web of informants who warn of threats sooner",
			SimTask.Grant.INFORMANTS],
		"garrison": ["Court the Garrison", 15, "Win a favour from the soldiers of the garrison",
			SimTask.Grant.SOLDIERS_FAVOUR],
		"nobles": ["Court the Noble Houses", 20, "Win a favour from the noble houses",
			SimTask.Grant.NOBLES_FAVOUR],
	}[id]
	game.add_task(id, row[0], Subordinate.GovernanceArea.INTELLIGENCE, row[1], row[2], -1, -1, 0, false,
		row[3])


## Refreshes the tab and compares the list, both boxes and what Assign sends.
## later_entries are those after the three of a new game. subordinate_box and
## task_box are [number of choices, selected, text].
func _check_tab(label: String, tab: Control, game: GameState, later_entries: Array,
		subordinate_box: Array, task_box: Array, sent: Array) -> String:
	tab.refresh(game)
	var box_state := func(path: String) -> Array:
		var box: OptionButton = tab.get_node(path)
		return [box.item_count, box.selected, box.text]
	return _first_error([
		_expect("%s: entries" % label, _entries(tab), _new_entries(game) + later_entries),
		_expect("%s: subordinate box" % label, box_state.call("%SubordinateBox"), subordinate_box),
		_expect("%s: task box" % label, box_state.call("%TaskBox"), task_box),
		_expect("%s: Assign" % label, _press_assign(tab), [sent]),
	])


func test_t58_tasks_that_arrive() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	var illyana := [3, ILLYANA_INDEX, "Courtier Illyana"]
	var harvest := "Hydroponics Harvest"
	var courting := "Court the Noble Houses"
	tab.refresh(game)
	_choose(tab, "%SubordinateBox", ILLYANA_INDEX)
	_choose(tab, "%TaskBox", 1)

	var errors := []
	var later := []
	for row: Array in [
		["informants", "Informant Network (Intelligence)", "0/10 (0.0%)"],
		["garrison", "Court the Garrison (Intelligence)", "0/15 (0.0%)"],
		["nobles", "Court the Noble Houses (Intelligence)", "0/20 (0.0%)"],
	]:
		_add_later_task(game, row[0])
		later.append([row[1], row[2], "Description: " + game.tasks[-1].description])
		errors.append(_check_tab("T58 (add %s)" % row[0], tab, game, later, illyana,
			[3 + later.size(), 1, harvest], ["illyana", "harvest"]))

	var nobles: SimTask = game.tasks[-1]
	nobles.progress = 12
	errors.append_array([
		_expect("T58: korrath to nobles", game.assign_subordinate_to_task("korrath", "nobles"), true),
		_expect("T58: vex to nobles", game.assign_subordinate_to_task("vex", "nobles"), true),
	])
	later[2] = ["Court the Noble Houses (Intelligence)", "12/20 (60.0%)",
		"Assigned to: Strategos Korrath, Administrator Vex",
		"Description: Win a favour from the noble houses"]
	errors.append(_check_tab("T58 (two workers)", tab, game, later, illyana, [6, 1, harvest],
		["illyana", "harvest"]))

	_choose(tab, "%TaskBox", 5)
	errors.append(_check_tab("T58 (chosen)", tab, game, later, illyana, [6, 5, courting],
		["illyana", "nobles"]))

	# What finishing it does.
	for subordinate in game.subordinates:
		subordinate.current_task = ""
	nobles.assigned_subordinates.clear()
	nobles.progress = 0
	nobles.required_progress = 30
	later[2] = ["Court the Noble Houses (Intelligence)", "0/30 (0.0%)",
		"Description: " + nobles.description]
	errors.append(_check_tab("T58 (finished)", tab, game, later, illyana, [6, 5, courting],
		["illyana", "nobles"]))
	tab.free()
	return _first_error(errors)


func test_t59_a_garrison_call_that_ends_the_threat() -> String:
	var game := _new_game()
	game.rng.seed = 63
	game.advance_tick()
	var ids := game.tasks.map(func(task: SimTask) -> String: return task.id)
	var error := _expect("T59: tasks after the tick", ids,
		["quota", "harvest", "audit", "response", "informants"])
	if error != "":
		return error
	_add_later_task(game, "garrison")
	game.soldiers_favours = 1

	var tab: Control = TAB.instantiate()
	var raid := "Stop the Gang Raid"
	var korrath := [3, 1, "Strategos Korrath"]
	var sent := ["korrath", "response"]
	var response_entry := [raid + " (Security)", "0/12 (0.0%)", "Assigned to: Strategos Korrath",
		"Description: " + game.tasks[3].description]
	var later := [
		["Informant Network (Intelligence)", "0/10 (0.0%)", "Description: " + game.tasks[4].description],
		["Court the Garrison (Intelligence)", "0/15 (0.0%)", "Description: " + game.tasks[5].description],
	]
	tab.refresh(game)
	_choose(tab, "%SubordinateBox", 1)
	_choose(tab, "%TaskBox", 3)
	var errors := [
		_expect("T59: korrath to response", game.assign_subordinate_to_task("korrath", "response"), true),
		_check_tab("T59 (before the call)", tab, game, [response_entry] + later, korrath, [6, 3, raid], sent),
		_expect("T59: the call", game.call_in_garrison(), true),
		# No tick between the call and this refresh.
		_check_tab("T59 (after the call)", tab, game, later, korrath, [5, -1, raid], sent),
		_expect("T59: still the same day", game.day, 2),
	]
	tab.free()
	return _first_error(errors)


func test_t37_unknown_id_on_a_paying_task() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	game.tasks[0].assigned_subordinates = ["ghost"]
	tab.refresh(game)
	var error := _expect("T37 unknown id", _entries(tab), _new_entries(game, "Assigned to: ghost"))
	game.tasks[0].assigned_subordinates = ["vex", "ghost"]
	tab.refresh(game)
	if error == "":
		error = _expect("T37 known and unknown id", _entries(tab),
			_new_entries(game, "Assigned to: Administrator Vex, ghost"))
	tab.free()
	return error


func test_m8_a_paying_task_that_has_just_paid() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	game.tasks[0].progress = 14
	game.assign_subordinate_to_task("vex", "quota")
	tab.refresh(game)
	var error := _expect("M8 before the payout", _entries(tab)[0].slice(1, 4),
		["14/15 (93.3%)", "Pays: 12 Materials", "Assigned to: Administrator Vex"])
	game.advance_tick()
	tab.refresh(game)
	if error == "":
		error = _first_error([
			_expect("M8 it has paid",
				game.events_log.has("Day 2: Task 'Foundry Quota' completed! +12 Materials."), true),
			_expect("M8 after the payout", _entries(tab), _new_entries(game)),
		])
	tab.free()
	return error


func test_edge_unknown_subordinate_id() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	game.tasks[0].assigned_subordinates = ["ghost"]
	tab.refresh(game)
	var error := _expect("Edge case, unknown id", _entries(tab)[0][3], "Assigned to: ghost")
	tab.free()
	return error


func test_edge_no_subordinates_and_no_tasks() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	# From full to empty, so nothing may be left over.
	tab.refresh(game)
	game.subordinates.clear()
	game.tasks.clear()
	tab.refresh(game)
	var error := _first_error([
		_expect("Edge case, empty: entries", _entries(tab), []),
		_expect("Edge case, empty: subordinates", _choices(tab, "%SubordinateBox"), []),
		_expect("Edge case, empty: tasks", _choices(tab, "%TaskBox"), []),
		_expect("Edge case, empty: selected", _selected(tab), [-1, -1]),
		_expect("Edge case, empty: Assign", _press_assign(tab), [["", ""]]),
	])
	tab.free()
	return error


func test_m8_m9_fixed_texts_and_layout() -> String:
	var tab: Control = TAB.instantiate()
	tab.refresh(_new_game())
	var subordinate_box: Node = tab.get_node("%SubordinateBox")
	var task_box: Node = tab.get_node("%TaskBox")
	var assign_button: Button = tab.get_node("%AssignButton")
	var row := subordinate_box.get_parent()
	var heading: Label = tab.get_child(0)
	var name_label: Node = tab.get_node("%List").find_children("*", "Label", true, false)[0]
	var parts := row.get_children().map(
		func(node: Node) -> Variant: return node.text if node is Label else node)
	var error := _first_error([
		_expect("M8: heading", heading.text, "ACTIVE TASKS"),
		_expect("M8: heading style", heading.theme_type_variation, &"HeadingLabel"),
		_expect("M8: name style", name_label.theme_type_variation, &"NameLabel"),
		_expect("M9: row", parts, ["Assign Task:", subordinate_box, "to", task_box, assign_button]),
		_expect("M9: button", assign_button.text, "Assign"),
		_expect("M8: the row is below the heading", row.get_index(), 1),
		_expect("M8: the list scrolls", tab.get_node("%List").get_parent() is ScrollContainer, true),
		_expect("M8: the list is below the row", tab.get_node("%List").get_parent().get_index(), 2),
	])
	tab.free()
	return error


func test_m1_the_game_is_only_read() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	game.assign_subordinate_to_task("vex", "quota")
	var before := _snapshot(game)
	tab.refresh(game)
	var error := _expect("M1: after refresh", _snapshot(game), before)
	_choose(tab, "%SubordinateBox", ILLYANA_INDEX)
	_choose(tab, "%TaskBox", AUDIT_INDEX)
	_press_assign(tab)
	tab.refresh(game)
	if error == "":
		error = _expect("M1: after Assign", _snapshot(game), before)
	tab.free()
	return error
