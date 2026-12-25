extends RefCounted
## Tests T1 to T36 of hub/specs/favours.md.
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

## The three calls, as the methods are named after "can_call_in_" and "call_in_".
const GARRISON := "garrison"
const DELAY := "tribute_delay"
const HOLD := "tribute_hold"
const CALLS := [GARRISON, DELAY, HOLD]

const INFORMANTS_ARRIVE := "Day %d: NEW TASK: Informant Network is now available."
const GARRISON_ARRIVES := "Day %d: NEW TASK: Court the Garrison is now available."
const NOBLES_ARRIVE := "Day %d: NEW TASK: Court the Noble Houses is now available."
const GARRISON_LINE := "Day %d: A soldiers' favour was called in. The garrison made 12 progress on %s."
const DELAY_LINE := "Day %d: A nobles' favour was called in. The tribute is due 5 days later."
const HOLD_LINE := "Day %d: A nobles' favour was called in. The next tribute paid will not make the amount grow."
const PAID_LINE := "Day %d: Imperial tribute of 30 Materials paid."
const MISSED_LINE := "Day %d: WARNING: Failed to pay Imperial tribute! Consequences incoming..."
## The garrison ends the small gang raid of seed 63 on day 2.
const GANG_RAID_ENDED := [
	"Day 2: A soldiers' favour was called in. The garrison made 12 progress on Stop the Gang Raid.",
	"Day 2: Task 'Stop the Gang Raid' completed!",
	"Day 2: The small underhive gang raid was averted.",
]

## The tasks as they arrive, in the order of _fields_of.
const ARRIVED := {
	"informants": ["Informant Network", INTELLIGENCE, 10,
			"Build a web of informants who warn of threats sooner", SimTask.Grant.INFORMANTS,
			-1, -1, 0, false, 0, []],
	"garrison": ["Court the Garrison", INTELLIGENCE, 15,
			"Win a favour from the soldiers of the garrison", SimTask.Grant.SOLDIERS_FAVOUR,
			-1, -1, 0, false, 0, []],
	"nobles": ["Court the Noble Houses", INTELLIGENCE, 20,
			"Win a favour from the noble houses", SimTask.Grant.NOBLES_FAVOUR,
			-1, -1, 0, false, 0, []],
}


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


## The spec's "Threat setup". `riot_day` makes it a riot on that day.
func _threat_state(threat_seed: int, riot_day: int = 0) -> GameState:
	var state := _state()
	state.rng.seed = threat_seed
	state.advance_tick()
	state.resources.materials = 100
	state.resources.biologics = 100
	state.resources.minerals = 20
	state.tribute.days_until_due = 100
	state.events_log.clear()
	if riot_day > 0:
		state.threat.days_left = 0
		state.threat.riot_days = riot_day
	return state


func _response(state: GameState) -> SimTask:
	for task in state.tasks:
		if task.is_response:
			return task
	return null


func _fields_of(task: SimTask) -> Array:
	return [task.name, task.area, task.required_progress, task.description, task.grant,
			task.duration_ticks, task.payout_type, task.payout_amount, task.is_response,
			task.progress, Array(task.assigned_subordinates.duplicate())]


## Checks that the task with this id has just arrived, with every value in F1.
func _check_arrived(label: String, state: GameState, id: String) -> String:
	for task in state.tasks:
		if task.id == id:
			return _expect(label + id, _fields_of(task), ARRIVED[id])
	return "%s%s is not in tasks" % [label, id]


## [days_left, riot_days], or null for no threat.
func _threat(state: GameState) -> Variant:
	return null if state.threat == null else [state.threat.days_left, state.threat.riot_days]


func _tribute(state: GameState) -> Array:
	var tribute := state.tribute
	return [tribute.days_until_due, tribute.amount, tribute.failed, tribute.is_delayed, tribute.is_held]


## The spec's "Every call": asks the can_ method, then makes the call. Both must
## return `accepted` and make no draws. The question must change nothing, and
## neither must a refused call. Returns "" or a message.
func _call_in(label: String, state: GameState, which: String, accepted: bool) -> String:
	var before := _snapshot(state)
	var rng_state := state.rng.state
	var can: Variant = state.call("can_call_in_" + which)
	var error := _expect("%s, state after can_call_in_%s" % [label, which], _snapshot(state), before)
	if error != "":
		return error
	var called: Variant = state.call("call_in_" + which)
	error = _expect_all([
		["%s [can_call_in_%s, call_in_%s]" % [label, which, which], [can, called], [accepted, accepted]],
		["%s, rng.state after call_in_%s" % [label, which], state.rng.state, rng_state],
	])
	if error == "" and not accepted:
		error = _expect("%s, state after a refused call_in_%s" % [label, which], _snapshot(state), before)
	return error


## Makes each of these calls, which must all be refused.
func _check_refused(label: String, state: GameState, calls: Array) -> String:
	for which: String in calls:
		var error := _call_in(label, state, which, false)
		if error != "":
			return error
	return ""


func _amounts(state: GameState) -> Array:
	return [state.resources.materials, state.resources.biologics, state.resources.minerals]


func _current_tasks(state: GameState) -> Array:
	return state.subordinates.map(func(each: Subordinate) -> String: return each.current_task)


## The id, the progress, the requirement and the workers of each task.
func _work(state: GameState) -> Array:
	return Array(state.tasks).map(func(task: SimTask) -> Array:
		return [task.id, task.progress, task.required_progress,
				Array(task.assigned_subordinates.duplicate())])


## Everything an assignment or a call could change. A threat is compared as an
## object, and by its fields.
func _snapshot(state: GameState) -> Array:
	return [state.day, state.rng.state, state.events_log.size(), _amounts(state),
			state.informant_days, state.soldiers_favours, state.nobles_favours,
			_current_tasks(state), _work(state), _tribute(state), state.threat, _threat(state),
			state.frozen_days, state.completed_tasks.size()]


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
	var error := _expect_all([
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
	if error != "":
		return error
	return _check_refused("T2", state, CALLS)


## `has_task` looks only at `tasks`.
func test_has_task_does_not_look_at_completed_tasks() -> String:
	var state := _state()
	state.completed_tasks.append(SimTask.new("done", "Done", LOGISTICS))
	return _expect("has_task of a completed task", state.has_task("done"), false)


# Arrival.

func test_t3_informants_arrive_once() -> String:
	# Seed, forming line, required progress of the response, resources, Next.
	for row: Array in [
		[63, "Day 2: THREAT: A small underhive gang raid is forming. It strikes in 3 days.", 12, [102, 97, 20], 588],
		[2, "Day 2: THREAT: A large outland bandit raid is forming. It strikes in 4 days.", 24, [102, 98, 20], 781],
	]:
		var label := "T3 seed %d " % row[0]
		var state := _state()
		state.rng.seed = row[0]
		state.advance_tick()
		var error := _expect_all([
			[label + "log", Array(state.events_log), [row[1], INFORMANTS_ARRIVE % 2]],
			[label + "work", _work(state), [["response", 0, row[2], []], ["informants", 0, 10, []]]],
			[label + "resources", _amounts(state), row[3]],
			[label + "Next", _next(state), row[4]],
		])
		if error == "":
			error = _check_arrived(label, state, "informants")
		if error != "":
			return error

	var again := _state()
	_add(again, "informants")
	again.rng.seed = 63
	again.advance_tick()
	return _expect_all([
		["T3 already there, log", Array(again.events_log),
				["Day 2: THREAT: A small underhive gang raid is forming. It strikes in 3 days."]],
		["T3 already there, work", _work(again), [["informants", 0, 10, []], ["response", 0, 12, []]]],
		["T3 already there, Next", _next(again), 588],
	])


func test_t4_the_garrison_arrives_after_task_work() -> String:
	var state := _threat_state(63)
	_response(state).progress = 11
	var error := _assign(state, [["agent", "response"], ["second", "informants"]])
	if error != "":
		return "T4: " + error
	state.rng.seed = 1
	state.advance_tick()
	error = _expect_all([
		["T4 log", Array(state.events_log), [
			"Day 3: Test Administrator made 4 progress on Stop the Gang Raid",
			"Day 3: Task 'Stop the Gang Raid' completed!",
			"Day 3: The small underhive gang raid was averted.",
			"Day 3: Second Administrator made 9 progress on Informant Network",
			GARRISON_ARRIVES % 3,
		]],
		["T4 work", _work(state), [["informants", 9, 10, ["second"]], ["garrison", 0, 15, []]]],
		["T4 resources", _amounts(state), [102, 97, 20]],
		["T4 Next", _next(state), 588],
	])
	if error != "":
		return error
	return _check_arrived("T4 ", state, "garrison")


func test_t5_the_garrison_arrives_after_a_riot_after_a_raid_and_once() -> String:
	var struck := "Day 3: The small underhive gang raid struck and took 15 Biologics."
	# Seed of the threat, day of the riot, progress of the response, whether agent is
	# on it, whether garrison is there already, resources, Next, log.
	for row: Array in [
		[18, 2, 11, true, false, [101, 98, 21], 52, [
			"Day 3: Test Administrator made 4 progress on Put Down the Riot",
			"Day 3: Task 'Put Down the Riot' completed!",
			"Day 3: The small riot was put down after 2 days.",
			GARRISON_ARRIVES % 3,
		]],
		[63, 0, 0, true, false, [101, 83, 21], 926, [
			"Day 3: Test Administrator made 4 progress on Stop the Gang Raid",
			struck,
			GARRISON_ARRIVES % 3,
		]],
		[63, 0, 0, false, true, [101, 82, 21], 730, [struck]],
	]:
		var label := "T5 setup %d, garrison there %s, " % [row[0], row[4]]
		var state := _threat_state(row[0], row[1])
		if row[1] == 0:
			state.threat.days_left = 1
		_response(state).progress = row[2]
		if row[4]:
			_add(state, "garrison")
		var error := _assign(state, [["agent", "response"]] if row[3] else [])
		if error != "":
			return label + error
		state.rng.seed = 1
		state.advance_tick()
		error = _expect_all([
			[label + "log", Array(state.events_log), row[7]],
			[label + "threat", _threat(state), null],
			[label + "work", _work(state), [["informants", 0, 10, []], ["garrison", 0, 15, []]]],
			[label + "current tasks", _current_tasks(state), ["", "", ""]],
			[label + "resources", _amounts(state), row[5]],
			[label + "Next", _next(state), row[6]],
		])
		if error != "":
			return error
	return ""


func test_t6_a_riot_that_breaks_out_is_not_over() -> String:
	var state := _threat_state(18)
	state.threat.days_left = 1
	state.rng.seed = 22
	state.advance_tick()
	return _expect_all([
		["T6 log", Array(state.events_log),
				["Day 3: The small riot has broken out.", "Day 3: The riot destroyed 6 Biologics."]],
		["T6 work", _work(state), [["response", 0, 12, []], ["informants", 0, 10, []]]],
		["T6 resources", _amounts(state), [101, 91, 20]],
		["T6 Next", _next(state), 438],
	])


func test_t7_over_and_a_new_threat_the_same_day() -> String:
	var state := _threat_state(63)
	state.threat.days_left = 2
	_response(state).progress = 11
	var error := _assign(state, [["agent", "response"]])
	if error != "":
		return "T7: " + error
	state.rng.seed = 215
	state.advance_tick()
	return _expect_all([
		["T7 log", Array(state.events_log), [
			"Day 3: Test Administrator made 2 progress on Stop the Gang Raid",
			"Day 3: Task 'Stop the Gang Raid' completed!",
			"Day 3: The small underhive gang raid was averted.",
			GARRISON_ARRIVES % 3,
			"Day 3: THREAT: A large outland bandit raid is forming. It strikes in 4 days.",
		]],
		["T7 work", _work(state),
				[["informants", 0, 10, []], ["garrison", 0, 15, []], ["response", 0, 24, []]]],
		["T7 resources", _amounts(state), [101, 98, 22]],
		["T7 Next", _next(state), 519],
	])


func test_t8_the_nobles_arrive_when_a_tribute_is_paid_once() -> String:
	var nobles := [["nobles", 0, 20, []]]
	# Materials, whether nobles is there already, work, resources, Next, log.
	for row: Array in [
		[100, false, nobles, [71, 97, 21], 130, [PAID_LINE % 2, NOBLES_ARRIVE % 2]],
		[100, true, nobles, [71, 97, 21], 130, [PAID_LINE % 2]],
		[5, false, [], [6, 97, 21], 730, [MISSED_LINE % 2]],
	]:
		var label := "T8 Materials %d, nobles there %s, " % [row[0], row[1]]
		var state := _state()
		state.tribute.days_until_due = 1
		state.resources.materials = row[0]
		if row[1]:
			_add(state, "nobles")
		state.rng.seed = 1
		state.advance_tick()
		var error := _expect_all([
			[label + "log", Array(state.events_log), row[5]],
			[label + "work", _work(state), row[2]],
			[label + "resources", _amounts(state), row[3]],
			[label + "Next", _next(state), row[4]],
		])
		if error == "" and not row[2].is_empty():
			error = _check_arrived(label, state, "nobles")
		if error != "":
			return error
	return ""


func test_t9_all_three_in_a_real_game() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var state := GameState.new(rng)
	for i in 7:
		state.advance_tick()
	return _expect_all([
		["T9 log", Array(state.events_log), [
			"Day 5: THREAT: A small underhive gang raid is forming. It strikes in 3 days.",
			INFORMANTS_ARRIVE % 5,
			"Day 8: The small underhive gang raid struck and took 13 Biologics.",
			GARRISON_ARRIVES % 8,
			PAID_LINE % 8,
			NOBLES_ARRIVE % 8,
		]],
		["T9 [id, progress]", Array(state.tasks).map(
				func(task: SimTask) -> Array: return [task.id, task.progress]),
				[["quota", 0], ["harvest", 0], ["audit", 0], ["informants", 0], ["garrison", 0], ["nobles", 0]]],
		["T9 resources", _amounts(state), [35, 0, 29]],
		["T9 Next", _next(state), 172],
	])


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


func test_t14_from_the_announcement_to_the_strike() -> String:
	var state := _state()
	_add(state, "informants").progress = 9
	var error := _assign(state, [["agent", "informants"]])
	if error != "":
		return "T14: " + error
	state.rng.seed = 115
	for days_left: int in [6, 5, 4, 3, 2, 1]:
		state.advance_tick()
		error = _expect("T14 day %d threat" % state.day, _threat(state), [days_left, 0])
		if error != "":
			return error
	state.advance_tick()
	return _expect_all([
		["T14 log", Array(state.events_log), [
			"Day 2: Test Administrator made 6 progress on Informant Network",
			INFORMANTS_DONE,
			"Day 2: THREAT: A small outland bandit raid is forming. It strikes in 6 days.",
			"Day 8: The small outland bandit raid struck and took 15 Materials.",
			GARRISON_ARRIVES % 8,
		]],
		["T14 informant_days", state.informant_days, 9],
		["T14 resources", _amounts(state), [103, 83, 28]],
		["T14 Next", _next(state), 488],
	])


func test_t15_a_threat_already_announced() -> String:
	var state := _threat_state(63)
	state.tasks[1].progress = 9
	var error := _assign(state, [["agent", "informants"]])
	if error != "":
		return "T15: " + error
	state.rng.seed = 1
	state.advance_tick()
	return _expect_all([
		["T15 log", Array(state.events_log), [
			"Day 3: Test Administrator made 4 progress on Informant Network",
			"Day 3: Task 'Informant Network' completed! Informants are active for 15 days.",
		]],
		["T15 threat", _threat(state), [2, 0]],
		["T15 informant_days", state.informant_days, 15],
		["T15 resources", _amounts(state), [101, 98, 21]],
		["T15 Next", _next(state), 926],
	])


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


func test_t19_four_nobles_favours_in_a_row() -> String:
	var state := _state()
	var task := _add(state, "nobles")
	state.rng.seed = 1
	var lines := []
	# Roll, required_progress and nobles_favours after the tick, call, its line.
	for row: Array in [
		[4, 30, 1, "", ""],
		[4, 40, 2, HOLD, HOLD_LINE % 3],
		[1, 50, 2, DELAY, DELAY_LINE % 4],
		[1, 60, 2, "", ""],
	]:
		task.progress = task.required_progress - 1
		var error := _assign(state, [["agent", "nobles"]])
		if error != "":
			return "T19: " + error
		state.advance_tick()
		var label := "T19 day %d " % state.day
		lines.append("Day %d: Test Administrator made %d progress on Court the Noble Houses" % [state.day, row[0]])
		lines.append("Day %d: Task 'Court the Noble Houses' completed! +1 nobles' favour." % state.day)
		error = _expect(label + "[required_progress, nobles_favours]",
				[task.required_progress, state.nobles_favours], [row[1], row[2]])
		if error == "" and row[3] != "":
			error = _call_in(label, state, row[3], true)
			lines.append(row[4])
			if error == "":
				error = _expect(label + "after the call [required_progress, nobles_favours]",
						[task.required_progress, state.nobles_favours], [row[1], 1])
		if error != "":
			return error
	return _expect_all([
		["T19 day", state.day, 5],
		["T19 log", Array(state.events_log), lines],
		["T19 tribute", _tribute(state), [101, 30, false, true, true]],
		["T19 resources", _amounts(state), [108, 90, 24]],
		["T19 Next", _next(state), 233],
	])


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


# Calling in the garrison.

func test_t21_short_exact_and_too_much_before_and_during_a_riot() -> String:
	var gang := "Stop the Gang Raid"
	var bandits := "Stop the Bandit Raid"
	var riot := "Put Down the Riot"
	# Seed of the threat, day of the riot, progress before, task name, required, last
	# line, or "" if the garrison falls short.
	for row: Array in [
		[63, 0, 0, gang, 12, "Day 2: The small underhive gang raid was averted."],
		[63, 0, 1, gang, 12, "Day 2: The small underhive gang raid was averted."],
		[2, 0, 11, bandits, 24, ""],
		[2, 0, 12, bandits, 24, "Day 2: The large outland bandit raid was averted."],
		[2, 0, 13, bandits, 24, "Day 2: The large outland bandit raid was averted."],
		[18, 0, 0, riot, 12, "Day 2: The small riot was averted."],
		[18, 1, 0, riot, 12, "Day 2: The small riot was put down after 1 day."],
		[18, 3, 0, riot, 12, "Day 2: The small riot was put down after 3 days."],
		[480, 2, 11, riot, 24, ""],
		[480, 2, 20, riot, 24, "Day 2: The large riot was put down after 2 days."],
	]:
		var label := "T21 setup %d, riot day %d, from %d, " % [row[0], row[1], row[2]]
		var state := _threat_state(row[0], row[1])
		_add(state, "garrison")
		state.soldiers_favours = 2
		_response(state).progress = row[2]
		var threat := state.threat
		var fields: Variant = _threat(state)
		var error := _call_in(label, state, GARRISON, true)
		if error != "":
			return error
		var later := [["informants", 0, 10, []], ["garrison", 0, 15, []]]
		var line: String = GARRISON_LINE % [2, row[3]]
		if row[5] == "":
			error = _expect_all([
				[label + "log", Array(state.events_log), [line]],
				[label + "is the same threat", state.threat == threat, true],
				[label + "threat", _threat(state), fields],
				[label + "work", _work(state), [["response", row[2] + 12, row[4], []]] + later],
			])
		else:
			error = _expect_all([
				[label + "log", Array(state.events_log),
						[line, "Day 2: Task '%s' completed!" % row[3], row[5]]],
				[label + "threat", _threat(state), null],
				[label + "work", _work(state), later],
			])
		if error == "":
			error = _expect_all([
				[label + "soldiers_favours", state.soldiers_favours, 1],
				[label + "day", state.day, 2],
				[label + "resources", _amounts(state), [100, 100, 20]],
				[label + "completed_tasks", state.completed_tasks.size(), 0],
			])
		if error != "":
			return error
	return ""


func test_t22_two_on_one_day() -> String:
	var state := _threat_state(2)
	_add(state, "garrison")
	state.soldiers_favours = 2
	var error := _call_in("T22 first", state, GARRISON, true)
	if error == "":
		error = _expect("T22 work after the first", _work(state),
				[["response", 12, 24, []], ["informants", 0, 10, []], ["garrison", 0, 15, []]])
	if error == "":
		error = _call_in("T22 second", state, GARRISON, true)
	if error != "":
		return error
	return _expect_all([
		["T22 log", Array(state.events_log), [
			GARRISON_LINE % [2, "Stop the Bandit Raid"],
			GARRISON_LINE % [2, "Stop the Bandit Raid"],
			"Day 2: Task 'Stop the Bandit Raid' completed!",
			"Day 2: The large outland bandit raid was averted.",
		]],
		["T22 threat", _threat(state), null],
		["T22 soldiers_favours", state.soldiers_favours, 0],
	])


func test_t23_with_subordinates_on_the_response_task() -> String:
	# Seed of the threat, current tasks after the call, work after the call and after
	# the tick, threat after the tick, resources, Next, log.
	for row: Array in [
		[63, ["", "", "informants"],
				[["informants", 0, 10, ["third"]], ["garrison", 0, 15, []]],
				[["informants", 1, 10, ["third"]], ["garrison", 0, 15, []]],
				null, [101, 98, 21], 52,
				GANG_RAID_ENDED + ["Day 3: Third Administrator made 1 progress on Informant Network"]],
		[2, ["response", "response", "informants"],
				[["response", 12, 24, ["second", "agent"]], ["informants", 0, 10, ["third"]],
				["garrison", 0, 15, []]],
				[["response", 21, 24, ["second", "agent"]], ["informants", 2, 10, ["third"]],
				["garrison", 0, 15, []]],
				[3, 0], [102, 98, 22], 52, [
			GARRISON_LINE % [2, "Stop the Bandit Raid"],
			"Day 3: Second Administrator made 8 progress on Stop the Bandit Raid",
			"Day 3: Test Administrator made 1 progress on Stop the Bandit Raid",
			"Day 3: Third Administrator made 2 progress on Informant Network",
		]],
	]:
		var label := "T23 setup %d " % row[0]
		var state := _threat_state(row[0])
		_add(state, "garrison")
		state.soldiers_favours = 1
		var error := _assign(state, [["second", "response"], ["agent", "response"], ["third", "informants"]])
		if error != "":
			return label + error
		state.rng.seed = 1
		error = _call_in(label, state, GARRISON, true)
		if error == "":
			error = _expect_all([
				[label + "current tasks after the call", _current_tasks(state), row[1]],
				[label + "work after the call", _work(state), row[2]],
			])
		if error != "":
			return error
		state.advance_tick()
		error = _expect_all([
			[label + "log", Array(state.events_log), row[7]],
			[label + "work", _work(state), row[3]],
			[label + "threat", _threat(state), row[4]],
			[label + "resources", _amounts(state), row[5]],
			[label + "Next", _next(state), row[6]],
		])
		if error != "":
			return error
	return ""


func test_t24_the_day_after() -> String:
	# Seed, lines after the three of the call, threat, resources, Next.
	for row: Array in [
		[1, [], null, [101, 97, 21], 130],
		[2, ["Day 3: THREAT: A large outland bandit raid is forming. It strikes in 4 days."],
				[4, 0], [102, 98, 20], 781],
	]:
		var label := "T24 seed %d " % row[0]
		var state := _threat_state(63)
		_add(state, "garrison")
		state.soldiers_favours = 1
		state.threat.days_left = 1
		state.rng.seed = row[0]
		var error := _call_in(label, state, GARRISON, true)
		if error != "":
			return error
		state.advance_tick()
		error = _expect_all([
			[label + "log", Array(state.events_log), GANG_RAID_ENDED + row[1]],
			[label + "threat", _threat(state), row[2]],
			[label + "resources", _amounts(state), row[3]],
			[label + "Next", _next(state), row[4]],
		])
		if error != "":
			return error
	return ""


func test_t25_a_riot_that_goes_on_then_ends() -> String:
	var later := [["informants", 0, 10, []], ["garrison", 0, 15, []]]
	# Progress of the response, or -1 once it is gone, threat, soldiers_favours,
	# resources, Next.
	var rows := [
		["the first tick", 12, [0, 2], 1, [101, 85, 20], 438],
		["the second call", -1, null, 0, [101, 85, 20], 438],
		["the second tick", -1, null, 0, [103, 83, 21], 925],
	]
	var state := _threat_state(480, 1)
	_add(state, "garrison")
	state.soldiers_favours = 2
	state.rng.seed = 22
	var error := _call_in("T25 first call", state, GARRISON, true)
	for i in rows.size():
		if error != "":
			return error
		if i == 1:
			error = _call_in("T25 second call", state, GARRISON, true)
			if error != "":
				return error
		else:
			state.advance_tick()
		var row: Array = rows[i]
		var label := "T25 after %s, " % row[0]
		# Next moves the generator, so put it back for the steps to come.
		var rng_state := state.rng.state
		error = _expect_all([
			[label + "work", _work(state), later if row[1] < 0 else [["response", row[1], 24, []]] + later],
			[label + "threat", _threat(state), row[2]],
			[label + "soldiers_favours", state.soldiers_favours, row[3]],
			[label + "resources", _amounts(state), row[4]],
			[label + "Next", _next(state), row[5]],
		])
		state.rng.state = rng_state
	if error != "":
		return error
	return _expect("T25 log", Array(state.events_log), [
		GARRISON_LINE % [2, "Put Down the Riot"],
		"Day 3: The riot destroyed 12 Biologics.",
		GARRISON_LINE % [3, "Put Down the Riot"],
		"Day 3: Task 'Put Down the Riot' completed!",
		"Day 3: The large riot was put down after 2 days.",
	])


func test_t26_without_the_garrison_in_the_list() -> String:
	var state := _threat_state(63)
	state.soldiers_favours = 1
	var error := _call_in("T26", state, GARRISON, true)
	if error == "":
		error = _expect_all([
			["T26 log", Array(state.events_log), GANG_RAID_ENDED + [GARRISON_ARRIVES % 2]],
			["T26 work", _work(state), [["informants", 0, 10, []], ["garrison", 0, 15, []]]],
		])
	if error != "":
		return error
	return _check_arrived("T26 ", state, "garrison")


func test_t27_a_favour_earned_on_the_strike_day() -> String:
	var state := _threat_state(63)
	_add(state, "garrison").progress = 14
	var error := _assign(state, [["agent", "garrison"]])
	if error != "":
		return "T27: " + error
	state.threat.days_left = 1
	state.rng.seed = 1
	state.advance_tick()
	error = _expect_all([
		["T27 log", Array(state.events_log), [
			"Day 3: Test Administrator made 4 progress on Court the Garrison",
			"Day 3: Task 'Court the Garrison' completed! +1 soldiers' favour.",
			"Day 3: The small underhive gang raid struck and took 15 Biologics.",
		]],
		["T27 soldiers_favours", state.soldiers_favours, 1],
		["T27 threat", _threat(state), null],
		["T27 resources", _amounts(state), [101, 83, 21]],
	])
	if error == "":
		error = _check_refused("T27", state, [GARRISON])
	if error != "":
		return error
	return _expect("T27 Next", _next(state), 926)


func test_t28_the_garrison_refused() -> String:
	var no_favour := _threat_state(63)
	no_favour.nobles_favours = 2
	var no_threat := _state()
	no_threat.soldiers_favours = 2
	return _first_error([
		_check_refused("T28 no soldiers' favour", no_favour, [GARRISON]),
		_check_refused("T28 no threat", no_threat, [GARRISON]),
	])


func _first_error(errors: Array) -> String:
	for error: String in errors:
		if error != "":
			return error
	return ""


# Calling in on the tribute.

func test_t29_a_delay() -> String:
	for before: int in [10, 4, 3, 2, 1]:
		var label := "T29 from %d" % before
		var state := _state()
		_add(state, "nobles")
		state.nobles_favours = 2
		state.tribute.days_until_due = before
		var error := _call_in(label, state, DELAY, true)
		if error == "":
			error = _expect_all([
				[label + ", log", Array(state.events_log), [DELAY_LINE % 1]],
				[label + ", nobles_favours", state.nobles_favours, 1],
				[label + ", tribute", _tribute(state), [before + 5, 30, false, true, false]],
				[label + ", resources", _amounts(state), [100, 100, 20]],
				[label + ", day", state.day, 1],
			])
		if error == "":
			error = _check_refused(label + ", again", state, [DELAY])
		if error != "":
			return error
	return ""


func test_t30_a_delay_then_the_payment() -> String:
	# days_until_due before, seed, ticks in all, resources, Next.
	for row: Array in [
		[1, 3, 6, [73, 85, 25], 71],
		[3, 3, 8, [72, 80, 26], 209],
		[4, 4, 9, [72, 79, 29], 93],
	]:
		var label := "T30 from %d" % row[0]
		var state := _state()
		_add(state, "nobles")
		state.nobles_favours = 1
		state.resources.materials = 0
		state.tribute.days_until_due = row[0]
		state.rng.seed = row[1]
		var error := _call_in(label, state, DELAY, true)
		if error != "":
			return error
		for i in row[2] - 1:
			state.advance_tick()
		error = _expect(label + ", tribute the day before", _tribute(state), [1, 30, false, true, false])
		if error != "":
			return error
		state.resources.materials = 100
		state.advance_tick()
		error = _expect_all([
			[label + ", log", Array(state.events_log), [DELAY_LINE % 1, PAID_LINE % (row[2] + 1)]],
			[label + ", tribute", _tribute(state), [10, 40, false, false, false]],
			[label + ", resources", _amounts(state), row[3]],
			[label + ", Next", _next(state), row[4]],
		])
		if error != "":
			return error
	return ""


func test_t31_the_alert_after_a_delay() -> String:
	# days_until_due before, Materials before the call and before each tick, the
	# alert before the call, days_until_due after it, ticks, the ticks after which
	# the alert is given.
	for row: Array in [
		[4, 0, 0, false, 9, 8, [6]],
		[3, 0, 0, true, 8, 7, [5]],
		[1, 0, 0, false, 6, 5, [3]],
		[3, 30, 0, false, 8, 7, [5]],
		[3, 0, 30, true, 8, 7, []],
	]:
		var label := "T31 from %d with %d, then %d" % [row[0], row[1], row[2]]
		var state := _state()
		_add(state, "nobles")
		state.nobles_favours = 1
		state.resources.materials = row[1]
		state.tribute.days_until_due = row[0]
		state.rng.seed = 1
		var error := _expect(label + ", alert before the call",
				state.tribute.is_low_materials_alert(state.resources), row[3])
		if error == "":
			error = _call_in(label, state, DELAY, true)
		if error == "":
			error = _expect(label + ", after the call [alert, days_until_due]",
					[state.tribute.is_low_materials_alert(state.resources), state.tribute.days_until_due],
					[false, row[4]])
		if error != "":
			return error
		var alerts := []
		for tick in range(1, row[5] + 1):
			state.resources.materials = row[2]
			state.resources.biologics = 1000
			state.advance_tick()
			if state.tribute.is_low_materials_alert(state.resources):
				alerts.append(tick)
				error = _expect(label + ", days_until_due at the alert", state.tribute.days_until_due, 3)
			if error == "":
				error = _expect(label + ", amount after tick %d" % tick, state.tribute.amount, 30)
			if error != "":
				return error
		error = _expect_all([
			[label + ", ticks with the alert", alerts, row[6]],
			[label + ", days_until_due at the end", state.tribute.days_until_due, 1],
		])
		if error != "":
			return error
	return ""


func test_t32_a_hold() -> String:
	var state := _state()
	_add(state, "nobles")
	state.nobles_favours = 2
	var error := _call_in("T32", state, HOLD, true)
	if error == "":
		error = _expect_all([
			["T32 log", Array(state.events_log), [HOLD_LINE % 1]],
			["T32 nobles_favours", state.nobles_favours, 1],
			["T32 tribute", _tribute(state), [100, 30, false, false, true]],
		])
	if error != "":
		return error
	return _check_refused("T32 again", state, [HOLD])


func test_t33_a_hold_alone_and_with_a_delay() -> String:
	# Calls, ticks, the days of the payments, nobles_favours, resources, Next.
	for row: Array in [
		[[HOLD], 11, [2, 12], 1, [61, 73, 33], 723],
		[[HOLD, DELAY], 16, [7, 17], 0, [73, 59, 38], 65],
		[[DELAY, HOLD], 16, [7, 17], 0, [73, 59, 38], 65],
	]:
		var label := "T33 %s" % [row[0]]
		var state := _state()
		_add(state, "nobles")
		state.nobles_favours = 2
		state.tribute.days_until_due = 1
		state.rng.seed = 4
		var lines := []
		for which: String in row[0]:
			var error := _call_in(label, state, which, true)
			if error != "":
				return error
			lines.append((HOLD_LINE if which == HOLD else DELAY_LINE) % 1)
		for i in row[1]:
			state.advance_tick()
			if state.day == row[2][0]:
				var error := _expect(label + ", tribute after the first payment", _tribute(state),
						[10, 30, false, false, false])
				if error != "":
					return error
		for day: int in row[2]:
			lines.append(PAID_LINE % day)
		var error := _expect_all([
			[label + ", log", Array(state.events_log), lines],
			[label + ", tribute after the second payment", _tribute(state), [10, 40, false, false, false]],
			[label + ", nobles_favours", state.nobles_favours, row[3]],
			[label + ", resources", _amounts(state), row[4]],
			[label + ", Next", _next(state), row[5]],
		])
		if error != "":
			return error
	return ""


func test_t34_a_favour_earned_on_the_day_a_tribute_is_due() -> String:
	# Materials, third line, tribute, resources, Next.
	for row: Array in [
		[100, PAID_LINE % 2, [10, 40, false, false, false], [71, 98, 21], 52],
		[5, MISSED_LINE % 2, [0, 30, true, false, false], [6, 98, 21], 926],
	]:
		var is_paid: bool = row[0] == 100
		var label := "T34 Materials %d" % row[0]
		var state := _state()
		_add(state, "nobles").progress = 19
		var error := _assign(state, [["agent", "nobles"]])
		if error != "":
			return "%s: %s" % [label, error]
		state.tribute.days_until_due = 1
		state.resources.materials = row[0]
		state.rng.seed = 1
		state.advance_tick()
		var lines := [
			"Day 2: Test Administrator made 4 progress on Court the Noble Houses",
			"Day 2: Task 'Court the Noble Houses' completed! +1 nobles' favour.",
			row[1],
		]
		error = _expect_all([
			[label + ", log", Array(state.events_log), lines],
			[label + ", nobles_favours", state.nobles_favours, 1],
			[label + ", work", _work(state), [["nobles", 0, 30, []]]],
			[label + ", tribute", _tribute(state), row[2]],
			[label + ", resources", _amounts(state), row[3]],
		])
		if error == "" and is_paid:
			error = _call_in(label, state, HOLD, true)
			if error == "":
				error = _expect_all([
					[label + ", log after the hold", Array(state.events_log), lines + [HOLD_LINE % 2]],
					[label + ", tribute after the hold", _tribute(state), [10, 40, false, false, true]],
					[label + ", nobles_favours after the hold", state.nobles_favours, 0],
				])
		elif error == "":
			error = _check_refused(label, state, [HOLD, DELAY])
		if error == "":
			error = _expect(label + ", Next", _next(state), row[4])
		if error != "":
			return error
	return ""


func test_t35_refused_after_each_kind_of_game_over() -> String:
	# Cause, threat, days_until_due, resources, log. Next is 749 in both.
	for row: Array in [
		[GameState.GameOverCause.TRIBUTE, [2, 0], 0, [6, 97, 21], [MISSED_LINE % 3]],
		[GameState.GameOverCause.FAMINE, [3, 0], 99, [101, 0, 21], [
			"Day 3: The city went hungry. It needed 4 Biologics and had 1.",
			"Day 3: FAMINE: The city has starved.",
		]],
	]:
		var is_famine: bool = row[0] == GameState.GameOverCause.FAMINE
		var label := "T35 %s" % ("famine" if is_famine else "tribute")
		var state := _threat_state(63)
		_add(state, "garrison")
		_add(state, "nobles")
		state.soldiers_favours = 1
		state.nobles_favours = 2
		if is_famine:
			state.resources.biologics = 0
			state.population.hungry_days = 2
		else:
			state.tribute.days_until_due = 1
			state.resources.materials = 5
		state.rng.seed = 1
		state.advance_tick()
		var error := _expect_all([
			[label + ", log", Array(state.events_log), row[4]],
			[label + ", cause", state.game_over_cause(), row[0]],
			[label + ", threat", _threat(state), row[1]],
			[label + ", days_until_due", state.tribute.days_until_due, row[2]],
			[label + ", resources", _amounts(state), row[3]],
		])
		if error == "":
			error = _check_refused(label, state, CALLS)
		if error == "":
			error = _expect_all([
				[label + ", favours", [state.soldiers_favours, state.nobles_favours], [1, 2]],
				[label + ", Next", _next(state), 749],
			])
		if error != "":
			return error
	return ""


func test_t36_refused_without_a_nobles_favour_or_when_already_in_use() -> String:
	# soldiers_favours, nobles_favours, is_delayed, is_held, delay and hold accepted.
	for row: Array in [
		[2, 0, false, false, false, false],
		[0, 1, true, false, false, true],
		[0, 1, false, true, true, false],
	]:
		for i in 2:
			var state := _state()
			_add(state, "nobles")
			state.soldiers_favours = row[0]
			state.nobles_favours = row[1]
			state.tribute.is_delayed = row[2]
			state.tribute.is_held = row[3]
			var error := _call_in("T36 %s" % [row.slice(0, 4)], state, [DELAY, HOLD][i], row[4 + i])
			if error != "":
				return error
	return ""
