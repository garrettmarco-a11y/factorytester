extends RefCounted
## Tests T1, T10 to T13, T16 to T18 and T20 of hub/specs/favours.md, and T2
## without the calls.
## Expected values are for today's numbers in Balance.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const LOGISTICS := Subordinate.GovernanceArea.LOGISTICS
const INTELLIGENCE := Subordinate.GovernanceArea.INTELLIGENCE
const MATERIALS := ResourceStockpile.ResourceType.MATERIALS

const CONSTANTS := {
	"INFORMANT_PROGRESS": 10,
	"INFORMANT_DAYS": 15,
	"INFORMANT_WARNING_DAYS": 3,
	"GARRISON_PROGRESS": 15,
	"GARRISON_RESPONSE": 12,
	"NOBLES_PROGRESS": 20,
	"NOBLES_PROGRESS_GROWTH": 10,
	"FAVOUR_LIMIT": 2,
	"TRIBUTE_DELAY_DAYS": 5,
}

const INFORMANTS_DONE := "Day 2: Task 'Informant Network' completed! Informants are active for 15 days."


func _subordinate(id: String, display_name: String, sides: int) -> Subordinate:
	var pools: Array[DicePool] = []
	for i in 3:
		var pool := DicePool.new()
		pool.dice = [sides]
		pools.append(pool)
	return Subordinate.new(id, display_name, pools[0], pools[1], pools[2])


## The spec's "Standard setup". Each test sets its own seed.
func _state() -> GameState:
	var state := GameState.new(RandomNumberGenerator.new())
	state.subordinates = [
		_subordinate("agent", "Test Administrator", 6),
		_subordinate("second", "Second Administrator", 10),
		_subordinate("third", "Third Administrator", 3),
	]
	state.tasks = []
	state.resources.materials = 100
	state.resources.biologics = 100
	state.resources.minerals = 20
	state.tribute.days_until_due = 100
	return state


## The spec's "Add `informants`", and the same for the other two. Returns the task.
func _add(state: GameState, id: String) -> SimTask:
	match id:
		"informants":
			state.add_task(id, "Informant Network", INTELLIGENCE, Balance.INFORMANT_PROGRESS,
					"Build a web of informants who warn of threats sooner",
					-1, -1, 0, false, SimTask.Grant.INFORMANTS)
		"garrison":
			state.add_task(id, "Court the Garrison", INTELLIGENCE, Balance.GARRISON_PROGRESS,
					"Win a favour from the soldiers of the garrison",
					-1, -1, 0, false, SimTask.Grant.SOLDIERS_FAVOUR)
		"nobles":
			state.add_task(id, "Court the Noble Houses", INTELLIGENCE, Balance.NOBLES_PROGRESS,
					"Win a favour from the noble houses",
					-1, -1, 0, false, SimTask.Grant.NOBLES_FAVOUR)
	return state.tasks.back()


func _amounts(state: GameState) -> Array:
	return [state.resources.materials, state.resources.biologics, state.resources.minerals]


func _current_tasks(state: GameState) -> Array:
	return state.subordinates.map(func(each: Subordinate) -> String: return each.current_task)


## The id, the progress, the requirement and the workers of each task.
func _work(state: GameState) -> Array:
	return Array(state.tasks).map(func(task: SimTask) -> Array:
		return [task.id, task.progress, task.required_progress,
				Array(task.assigned_subordinates.duplicate())])


## Everything an assignment could change.
func _snapshot(state: GameState) -> Array:
	return [state.day, state.rng.state, state.events_log.size(), _amounts(state),
			state.informant_days, state.soldiers_favours, state.nobles_favours,
			_current_tasks(state), _work(state)]


## The spec's "Next". It moves the generator, so take it last.
func _next(state: GameState) -> int:
	return state.rng.randi_range(1, 1000)


## Returns "" if type and value are equal, or a message starting with the label.
func _expect(label: String, actual: Variant, expected: Variant) -> String:
	if typeof(actual) == typeof(expected) and actual == expected:
		return ""
	return "%s: expected %s, got %s" % [label, str(expected), str(actual)]


## Takes [label, actual, expected] rows and returns the first difference.
func _expect_all(rows: Array) -> String:
	for row: Array in rows:
		var error := _expect(row[0], row[1], row[2])
		if error != "":
			return error
	return ""


## Makes each [subordinate, task] assignment. Returns "" if all were accepted.
func _assign(state: GameState, pairs: Array) -> String:
	for pair: Array in pairs:
		if not state.assign_subordinate_to_task(pair[0], pair[1]):
			return "assigning %s to %s was refused" % pair
	return ""


func test_t1_constants() -> String:
	var actual: Dictionary = (Balance as Script).get_script_constant_map()
	for constant: String in CONSTANTS:
		var error := _expect("T1 " + constant, actual.get(constant), CONSTANTS[constant])
		if error != "":
			return error
	return ""


func test_t2_a_new_game() -> String:
	var state := GameState.new(RandomNumberGenerator.new())
	return _expect_all([
		["T2 [informant_days, soldiers_favours, nobles_favours]",
				[state.informant_days, state.soldiers_favours, state.nobles_favours], [0, 0, 0]],
		["T2 [is_delayed, is_held]", [state.tribute.is_delayed, state.tribute.is_held], [false, false]],
		["T2 [id, grant]", Array(state.tasks).map(
				func(task: SimTask) -> Array: return [task.id, task.grant]),
				[["quota", SimTask.Grant.NONE], ["harvest", SimTask.Grant.NONE],
				["audit", SimTask.Grant.NONE]]],
		["T2 has_task", ["quota", "informants", "garrison", "nobles", ""].map(state.has_task),
				[true, false, false, false, false]],
	])


## `has_task` looks only at `tasks`.
func test_has_task_does_not_look_at_completed_tasks() -> String:
	var state := _state()
	state.completed_tasks.append(SimTask.new("done", "Done", LOGISTICS))
	return _expect("has_task of a completed task", state.has_task("done"), false)


# Informants.

func test_t10_finished_by_two_workers() -> String:
	var state := _state()
	_add(state, "informants").progress = 7
	var error := _assign(state, [["agent", "informants"], ["second", "informants"]])
	if error != "":
		return "T10: " + error
	state.rng.seed = 3
	state.advance_tick()
	return _expect_all([
		["T10 log", Array(state.events_log), [
			"Day 2: Test Administrator made 1 progress on Informant Network",
			"Day 2: Second Administrator made 9 progress on Informant Network",
			INFORMANTS_DONE,
		]],
		["T10 informant_days", state.informant_days, 15],
		["T10 work", _work(state), [["informants", 0, 10, []]]],
		["T10 current tasks", _current_tasks(state), ["", "", ""]],
		["T10 completed_tasks", state.completed_tasks.size(), 0],
		["T10 resources", _amounts(state), [101, 98, 22]],
		["T10 Next", _next(state), 377],
	])


func test_t11_set_not_added_to() -> String:
	for before: int in [0, 1, 8]:
		var label := "T11 from %d " % before
		var state := _state()
		_add(state, "informants").progress = 9
		var error := _assign(state, [["agent", "informants"]])
		if error != "":
			return label + error
		state.informant_days = before
		state.rng.seed = 1
		state.advance_tick()
		error = _expect_all([
			[label + "log", Array(state.events_log), [
				"Day 2: Test Administrator made 4 progress on Informant Network", INFORMANTS_DONE]],
			[label + "informant_days", state.informant_days, 15],
			[label + "resources", _amounts(state), [101, 98, 21]],
			[label + "Next", _next(state), 52],
		])
		if error != "":
			return error
	return ""


func test_t12_the_first_and_last_covered_day_and_the_day_after() -> String:
	# Seed, day it forms, roll, is_large, days_left, informant_days, resources, Next.
	for row: Array in [
		[12, 2, 6, false, 6, 15, [103, 98, 22], 375],
		[29, 2, 2, true, 7, 15, [101, 97, 20], 778],
		[169, 16, 4, false, 6, 1, [127, 61, 36], 161],
		[2087, 16, 5, true, 7, 1, [128, 61, 33], 445],
		[343, 17, 5, false, 3, 0, [135, 60, 33], 38],
		[1856, 17, 5, true, 4, 0, [132, 60, 37], 806],
	]:
		var label := "T12 seed %d " % row[0]
		var state := _state()
		_add(state, "informants").progress = 9
		var error := _assign(state, [["agent", "informants"]])
		if error != "":
			return label + error
		state.rng.seed = row[0]
		for day in range(2, row[1] + 1):
			state.advance_tick()
			error = _expect_all([
				[label + "[day, informant_days]", [state.day, state.informant_days], [day, 17 - day]],
				[label + "day %d has a threat" % day, state.threat != null, day == row[1]],
			])
			if error != "":
				return error
		error = _expect_all([
			[label + "log", Array(state.events_log), [
				"Day 2: Test Administrator made %d progress on Informant Network" % row[2],
				INFORMANTS_DONE,
				"Day %d: THREAT: A %s riot is forming. It strikes in %d days."
						% [row[1], "large" if row[3] else "small", row[4]],
			]],
			[label + "[kind, is_large, days_left]",
					[state.threat.kind, state.threat.is_large, state.threat.days_left],
					[Threat.Kind.RIOT, row[3], row[4]]],
			[label + "informant_days", state.informant_days, row[5]],
			[label + "resources", _amounts(state), row[6]],
			[label + "Next", _next(state), row[7]],
		])
		if error != "":
			return error
	return ""


func test_t13_the_count_as_the_day_starts() -> String:
	# Seed, the threat, Next, days_left without informants.
	for threat: Array in [
		[63, "small underhive gang raid", 588, 3],
		[2, "large outland bandit raid", 781, 4],
	]:
		# informant_days before and after, days added.
		for row: Array in [[3, 2, 3], [2, 1, 3], [1, 0, 0], [0, 0, 0]]:
			var label := "T13 seed %d, from %d " % [threat[0], row[0]]
			var state := _state()
			_add(state, "informants")
			state.informant_days = row[0]
			state.rng.seed = threat[0]
			state.advance_tick()
			var days_left: int = threat[3] + row[2]
			var error := _expect_all([
				[label + "log", Array(state.events_log), [
					"Day 2: THREAT: A %s is forming. It strikes in %d days." % [threat[1], days_left]]],
				[label + "informant_days", state.informant_days, row[1]],
				[label + "days_left", state.threat.days_left, days_left],
				[label + "Next", _next(state), threat[2]],
			])
			if error != "":
				return error
	return ""


func test_t16_the_draws_do_not_change() -> String:
	var formed := 0
	for seed_value in range(1, 10001):
		for hungry: bool in [false, true]:
			var label := "T16 seed %d, hungry %s " % [seed_value, hungry]
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			var other := RandomNumberGenerator.new()
			other.seed = seed_value
			var without := Threat.form(rng, hungry)
			var with := Threat.form(other, hungry, true)
			if rng.state != other.state:
				return label + "the generators differ"
			if (without == null) != (with == null):
				return label + "only one threat formed"
			if without == null:
				continue
			formed += 1
			var error := _expect(label + "[kind, is_large, riot_days, days_left]",
					[with.kind, with.is_large, without.riot_days, with.riot_days, with.days_left],
					[without.kind, without.is_large, 0, 0, without.days_left + 3])
			if error != "":
				return error
	return _expect("T16 threats formed", formed, 3160)


# Banking.

func test_t17_earned_from_0_by_three_workers() -> String:
	var state := _state()
	_add(state, "garrison")
	var error := _assign(state, [["second", "garrison"], ["agent", "garrison"], ["third", "garrison"]])
	if error != "":
		return "T17: " + error
	state.rng.seed = 3
	state.advance_tick()
	state.advance_tick()
	return _expect_all([
		["T17 log", Array(state.events_log), [
			"Day 2: Second Administrator made 5 progress on Court the Garrison",
			"Day 2: Test Administrator made 1 progress on Court the Garrison",
			"Day 2: Third Administrator made 1 progress on Court the Garrison",
			"Day 3: Second Administrator made 6 progress on Court the Garrison",
			"Day 3: Test Administrator made 5 progress on Court the Garrison",
			"Day 3: Task 'Court the Garrison' completed! +1 soldiers' favour.",
		]],
		["T17 favours", [state.soldiers_favours, state.nobles_favours], [1, 0]],
		["T17 work", _work(state), [["garrison", 0, 15, []]]],
		["T17 current tasks", _current_tasks(state), ["", "", ""]],
		["T17 completed_tasks", state.completed_tasks.size(), 0],
		["T17 resources", _amounts(state), [102, 96, 22]],
		["T17 Next", _next(state), 922],
	])


func test_t18_both_limits() -> String:
	# Task, the other task, its bank, the other bank, name, faction,
	# required_progress after each time.
	for row: Array in [
		["garrison", "nobles", "soldiers_favours", "nobles_favours",
				"Court the Garrison", "soldiers'", [15, 15]],
		["nobles", "garrison", "nobles_favours", "soldiers_favours",
				"Court the Noble Houses", "nobles'", [30, 40]],
	]:
		var id: String = row[0]
		var label := "T18 %s " % id
		var state := _state()
		var garrison := _add(state, "garrison")
		var nobles := _add(state, "nobles")
		var task := garrison if id == "garrison" else nobles
		state.rng.seed = 1
		var lines := []
		for time in 2:
			task.progress = task.required_progress - 1
			var refused := _assign(state, [["agent", id]])
			if refused != "":
				return label + refused
			state.advance_tick()
			lines.append("Day %d: Test Administrator made 4 progress on %s" % [state.day, row[4]])
			lines.append("Day %d: Task '%s' completed! +1 %s favour." % [state.day, row[4], row[5]])
			var wrong := _expect(label + "time %d [favours, the other's, required]" % (time + 1),
					[state.get(row[2]), state.get(row[3]), task.required_progress],
					[time + 1, 0, row[6][time]])
			if wrong != "":
				return wrong
		var error := _expect_all([
			[label + "[day, log]", [state.day, Array(state.events_log)], [3, lines]],
			[label + "resources", _amounts(state), [104, 96, 22]],
			[label + "Next", _next(state), 459],
		])
		if error != "":
			return error

		var before := _snapshot(state)
		for who: String in ["agent", "second", "third"]:
			error = _expect_all([
				[label + "full, " + who, state.assign_subordinate_to_task(who, id), false],
				[label + "state after " + who, _snapshot(state), before],
			])
			if error != "":
				return error
		error = _expect(label + "third to the other task",
				state.assign_subordinate_to_task("third", row[1]), true)
		if error != "":
			return error
		state.set(row[2], 1)
		error = _expect(label + "one favour used", state.assign_subordinate_to_task("agent", id), true)
		if error != "":
			return error
	return ""


func test_t20_a_freeze() -> String:
	var state := _state()
	state.add_task("forge", "Forge", LOGISTICS, 100, "", -1, MATERIALS, 5)
	_add(state, "informants")
	_add(state, "garrison")
	state.frozen_days = 1
	var error := _assign(state, [["agent", "forge"], ["second", "garrison"], ["third", "informants"]])
	if error != "":
		return "T20: " + error
	state.rng.seed = 1
	state.advance_tick()
	return _expect_all([
		["T20 log", Array(state.events_log), [
			"Day 2: Third Administrator made 1 progress on Informant Network",
			"Day 2: Second Administrator made 9 progress on Court the Garrison",
		]],
		["T20 work", _work(state), [["forge", 0, 100, ["agent"]], ["informants", 1, 10, ["third"]],
				["garrison", 9, 15, ["second"]]]],
		["T20 frozen_days", state.frozen_days, 0],
		["T20 resources", _amounts(state), [102, 97, 20]],
		["T20 Next", _next(state), 588],
	])
