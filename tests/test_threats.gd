extends RefCounted
## Tests T1 to T31 from hub/specs/threats.md.
## Expected values are for today's numbers in Balance.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const GANG := Threat.Kind.GANG_RAID
const BANDIT := Threat.Kind.BANDIT_RAID
const RIOT := Threat.Kind.RIOT

const LOGISTICS := Subordinate.GovernanceArea.LOGISTICS
const SECURITY := Subordinate.GovernanceArea.SECURITY
const INTELLIGENCE := Subordinate.GovernanceArea.INTELLIGENCE
const MATERIALS := ResourceStockpile.ResourceType.MATERIALS

## The seeds of the T4 table: a threat forms on the first day of a test state.
const SMALL_GANG := 63
const LARGE_GANG := 24
const SMALL_BANDIT := 85
const LARGE_BANDIT := 2
const SMALL_RIOT := 18
const LARGE_RIOT := 480

const CONSTANTS := {
	"THREAT_CHANCE": 0.08,
	"THREAT_CHANCE_HUNGRY": 0.24,
	"RIOT_SHARE": 0.5,
	"RIOT_SHARE_HUNGRY": 0.75,
	"GANG_SHARE": 0.5,
	"LARGE_SHARE": 0.3,
	"WARNING_DAYS_SMALL": 3,
	"WARNING_DAYS_LARGE": 4,
	"RESPONSE_PROGRESS_SMALL": 12,
	"RESPONSE_PROGRESS_LARGE": 24,
	"RAID_LOSS_SMALL": 15,
	"RAID_LOSS_LARGE": 30,
	"RIOT_FOOD_SHARE": 0.5,
	"RIOT_FREEZE_SHARE": 0.35,
	"RIOT_INJURY_SHARE": 0.15,
	"RIOT_FOOD_SMALL": 6,
	"RIOT_FOOD_LARGE": 10,
	"RIOT_FOOD_GROWTH": 2,
	"FREEZE_DAYS": 1,
	"INJURY_DAYS": 3,
}

## The first T2 table: hungry, seed, [kind, is_large, days_left, riot_days] or
## null, and the next randi_range(1, 1000).
const FORMED := [
	[false, 1, null, 790],
	[false, 144, [GANG, false, 3, 0], 276],
	[false, 28, [GANG, true, 4, 0], 170],
	[false, 122, [BANDIT, false, 3, 0], 264],
	[false, 76, [BANDIT, true, 4, 0], 189],
	[false, 13, [RIOT, false, 3, 0], 431],
	[false, 105, [RIOT, true, 4, 0], 749],
	[true, 1, null, 790],
	[true, 74, [GANG, false, 3, 0], 743],
	[true, 28, [GANG, true, 4, 0], 170],
	[true, 122, [BANDIT, false, 3, 0], 264],
	[true, 150, [BANDIT, true, 4, 0], 412],
	[true, 76, [RIOT, false, 3, 0], 587],
	[true, 42, [RIOT, true, 4, 0], 499],
]

## The second T2 table: hungry, seed, whether a threat forms.
const THRESHOLDS := [
	[false, 16917, true],
	[false, 17834, false],
	[true, 2994, true],
	[true, 6938, false],
]

## The T3 table: null, then small and large gang, bandit and riot.
const ODDS := {
	false: [9209, 142, 55, 140, 62, 265, 127],
	true: [7631, 187, 88, 215, 105, 1208, 566],
}


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_t1_constants() -> String:
	var actual: Dictionary = (Balance as Script).get_script_constant_map()
	for constant: String in CONSTANTS:
		if not actual.has(constant):
			return "T1: Balance has no %s" % constant
		if actual[constant] != CONSTANTS[constant]:
			return "T1 %s: expected %s, got %s" % [
				constant, CONSTANTS[constant], actual[constant]
			]
	var sum := Balance.RIOT_FOOD_SHARE + Balance.RIOT_FREEZE_SHARE + Balance.RIOT_INJURY_SHARE
	if not is_equal_approx(sum, 1.0):
		return "T1: the riot shares add up to %s, not 1" % sum
	return ""


func test_t2_form_every_kind_and_size() -> String:
	for row: Array in FORMED:
		var label := "T2 seed %d, hungry %s" % [row[1], row[0]]
		var rng := _rng(row[1])
		var threat := Threat.form(rng, row[0])
		var actual: Variant = null
		if threat != null:
			actual = [threat.kind, threat.is_large, threat.days_left, threat.riot_days]
		if actual != row[2]:
			return "%s: expected %s, got %s" % [label, row[2], actual]
		var next := rng.randi_range(1, 1000)
		if next != row[3]:
			return "%s: expected next draw %d, got %d" % [label, row[3], next]
	return ""


func test_t22_form_with_informants() -> String:
	# The same seeds as T2, with 6 days for a small threat and 7 for a large one.
	for row: Array in FORMED:
		var label := "T22 seed %d, hungry %s " % [row[1], row[0]]
		var expected: Variant = null
		if row[2] != null:
			expected = [row[2][0], row[2][1], 7 if row[2][1] else 6, 0]
		var rng := _rng(row[1])
		var threat := Threat.form(rng, row[0], true)
		var without := _rng(row[1])
		Threat.form(without, row[0])
		var error := _expect_all([
			[label + "threat", _fields(threat), expected],
			[label + "rng.state", rng.state, without.state],
			[label + "Next", rng.randi_range(1, 1000), row[3]],
		])
		if error != "":
			return error
	return ""


func test_t2_thresholds() -> String:
	for row: Array in THRESHOLDS:
		var formed := Threat.form(_rng(row[1]), row[0]) != null
		if formed != row[2]:
			return "T2 threshold, seed %d, hungry %s: expected formed %s, got %s" % [
				row[1], row[0], row[2], formed
			]
	return ""


func test_t3_odds() -> String:
	for hungry: bool in ODDS:
		var counts := [0, 0, 0, 0, 0, 0, 0]
		for seed_value in range(1, 10001):
			var threat := Threat.form(_rng(seed_value), hungry)
			if threat == null:
				counts[0] += 1
			else:
				counts[1 + 2 * [GANG, BANDIT, RIOT].find(threat.kind) + int(threat.is_large)] += 1
		if counts != ODDS[hungry]:
			return "T3 hungry %s: expected %s, got %s" % [hungry, ODDS[hungry], counts]
	return ""


# Whole days.

func _subordinate(id: String, display_name: String, sides: int) -> Subordinate:
	var pools: Array[DicePool] = []
	for i in 3:
		var pool := DicePool.new()
		pool.dice = [sides]
		pools.append(pool)
	return Subordinate.new(id, display_name, pools[0], pools[1], pools[2])


## The spec's standard setup.
func _state() -> GameState:
	var state := GameState.new(RandomNumberGenerator.new())
	state.subordinates = [
		_subordinate("agent", "Test Administrator", 6),
		_subordinate("second", "Second Administrator", 10),
		_subordinate("third", "Third Administrator", 3),
	]
	state.tasks = []
	return state


## The spec's formed setup, for the threat of this seed. It is day 2, and the
## places are 0 forge, 1 drill, 2 response and 3 informants. The next tick is the
## strike day.
func _formed(threat_seed: int) -> GameState:
	var state := _state()
	state.add_task("forge", "Forge", LOGISTICS, 100, "", -1, MATERIALS, 5)
	state.add_task("drill", "Drill", SECURITY, 10, "", 5)
	state.rng.seed = threat_seed
	state.advance_tick()
	state.resources.materials = 100
	state.resources.biologics = 100
	state.resources.minerals = 20
	state.tribute.days_until_due = 100
	state.events_log.clear()
	state.threat.days_left = 1
	return state


func _amounts(state: GameState) -> Array:
	return [state.resources.materials, state.resources.biologics, state.resources.minerals]


func _injured_days(state: GameState) -> Array:
	return state.subordinates.map(func(each: Subordinate) -> int: return each.injured_days)


func _current_tasks(state: GameState) -> Array:
	return state.subordinates.map(func(each: Subordinate) -> String: return each.current_task)


func _ids(tasks: Array[SimTask]) -> Array:
	return Array(tasks).map(func(task: SimTask) -> String: return task.id)


## The id, the progress and the workers of each task.
func _work(state: GameState) -> Array:
	return Array(state.tasks).map(func(task: SimTask) -> Array:
		return [task.id, task.progress, Array(task.assigned_subordinates.duplicate())])


## The kind, is_large, days_left and riot_days, or null for no threat.
func _fields(threat: Threat) -> Variant:
	if threat == null:
		return null
	return [threat.kind, threat.is_large, threat.days_left, threat.riot_days]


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


func test_t4_forming_within_a_day() -> String:
	# Seed, threat, its name, task name, description, required, resources, Next.
	for row: Array in [
		[SMALL_GANG, [GANG, false, 3, 0], "small underhive gang raid", "Stop the Gang Raid",
				"Hunt down the underhive gang before it raids the Biologics stores", 12, [52, 27, 20], 588],
		[LARGE_GANG, [GANG, true, 4, 0], "large underhive gang raid", "Stop the Gang Raid",
				"Hunt down the underhive gang before it raids the Biologics stores", 24, [51, 28, 21], 288],
		[SMALL_BANDIT, [BANDIT, false, 3, 0], "small outland bandit raid", "Stop the Bandit Raid",
				"Drive off the outland bandits before they raid the Materials stores", 12, [51, 27, 21], 589],
		[LARGE_BANDIT, [BANDIT, true, 4, 0], "large outland bandit raid", "Stop the Bandit Raid",
				"Drive off the outland bandits before they raid the Materials stores", 24, [52, 28, 20], 781],
		[SMALL_RIOT, [RIOT, false, 3, 0], "small riot", "Put Down the Riot",
				"Restore order in the streets", 12, [51, 27, 21], 206],
		[LARGE_RIOT, [RIOT, true, 4, 0], "large riot", "Put Down the Riot",
				"Restore order in the streets", 24, [51, 27, 20], 965],
	]:
		var state := _state()
		state.rng.seed = row[0]
		state.advance_tick()
		var label := "T4 seed %d " % row[0]
		var error := _expect_all([
			[label + "log", Array(state.events_log), [
				"Day 2: THREAT: A %s is forming. It strikes in %d days." % [row[2], row[1][2]],
				"Day 2: NEW TASK: Informant Network is now available.",
			]],
			[label + "threat", _fields(state.threat), row[1]],
			[label + "tasks", _work(state), [["response", 0, []], ["informants", 0, []]]],
			[label + "resources", _amounts(state), row[6]],
			[label + "Next", _next(state), row[7]],
		])
		if error != "":
			return error
		var task := state.tasks[0]
		error = _expect(label + "task",
				[task.name, task.description, task.area, task.required_progress, task.is_response,
				task.duration_ticks, task.payout_type, task.payout_amount],
				[row[3], row[4], SECURITY, row[5], true, -1, -1, 0])
		if error != "":
			return error
	return ""


func test_t4_forming_on_a_hungry_day() -> String:
	var fed := _state()
	fed.rng.seed = 3
	fed.advance_tick()
	var hungry := _state()
	hungry.resources.biologics = 0
	hungry.rng.seed = 3
	hungry.advance_tick()
	return _expect_all([
		["T4 fed, log", Array(fed.events_log), []],
		["T4 fed, threat", _fields(fed.threat), null],
		["T4 hungry, log", Array(hungry.events_log), [
			"Day 2: The city went hungry. It needed 4 Biologics and had 1.",
			"Day 2: THREAT: A small riot is forming. It strikes in 3 days.",
			"Day 2: NEW TASK: Informant Network is now available.",
		]],
		["T4 hungry, hungry_days", hungry.population.hungry_days, 1],
		["T4 hungry, resources", _amounts(hungry), [51, 0, 20]],
		["T4 hungry, Next", _next(hungry), 345],
	])


func test_t5_draws_by_hand() -> String:
	for biologics: int in [30, 0]:
		var chance := 0.08 if biologics > 0 else 0.24
		var riot_share := 0.5 if biologics > 0 else 0.75
		for seed_value in range(1, 501):
			var state := _state()
			state.resources.biologics = biologics
			state.rng.seed = seed_value
			state.advance_tick()

			var by_hand := _rng(seed_value)
			by_hand.randi_range(1, 3)
			by_hand.randi_range(1, 2)
			by_hand.randi_range(0, 2)
			var forms := by_hand.randf() < chance
			if forms:
				if by_hand.randf() >= riot_share:
					by_hand.randf()
				by_hand.randf()
			if by_hand.randf() < 0.1:
				if by_hand.randi_range(0, 2) == 0:
					by_hand.randi_range(3, 8)
			var error := _expect("T5 seed %d, Biologics %d [threat is set, rng.state]" % [seed_value, biologics],
					[state.threat != null, state.rng.state], [forms, by_hand.state])
			if error != "":
				return error
	return ""


func test_t6_the_countdown() -> String:
	# Seed, days_left after each day before the strike, resources, Next, log.
	for row: Array in [
		[SMALL_GANG, [3, 2, 1], [58, 4, 22], 447, [
			"Day 5: THREAT: A small underhive gang raid is forming. It strikes in 3 days.",
			"Day 5: NEW TASK: Informant Network is now available.",
			"Day 8: The small underhive gang raid struck and took 15 Biologics.",
			"Day 8: NEW TASK: Court the Garrison is now available.",
		]],
		[LARGE_BANDIT, [4, 3, 2, 1], [30, 16, 25], 627, [
			"Day 5: THREAT: A large outland bandit raid is forming. It strikes in 4 days.",
			"Day 5: NEW TASK: Informant Network is now available.",
			"Day 9: The large outland bandit raid struck and took 30 Materials.",
			"Day 9: NEW TASK: Court the Garrison is now available.",
		]],
	]:
		var label := "T6 seed %d " % row[0]
		var state := _state()
		state.day = 4
		state.rng.seed = row[0]
		for days_left: int in row[1]:
			state.advance_tick()
			if state.threat == null:
				return label + "day %d: there is no threat" % state.day
			var error := _expect(label + "day %d [days_left, tasks]" % state.day,
					[state.threat.days_left, _ids(state.tasks)], [days_left, ["response", "informants"]])
			if error != "":
				return error
		state.advance_tick()
		var error := _expect_all([
			[label + "threat", _fields(state.threat), null],
			[label + "tasks", _ids(state.tasks), ["informants", "garrison"]],
			[label + "log", Array(state.events_log), row[4]],
			[label + "resources", _amounts(state), row[2]],
			[label + "Next", _next(state), row[3]],
		])
		if error != "":
			return error
	return ""


func test_t7_averted_on_the_last_possible_day() -> String:
	# Seed, workers, progress after each day before the strike day, resources, Next, log.
	for row: Array in [
		[300, ["agent"], [5, 10], [55, 20, 23], 670, [
			"Day 5: THREAT: A small riot is forming. It strikes in 3 days.",
			"Day 5: NEW TASK: Informant Network is now available.",
			"Day 6: Test Administrator made 5 progress on Put Down the Riot",
			"Day 7: Test Administrator made 5 progress on Put Down the Riot",
			"Day 8: Test Administrator made 4 progress on Put Down the Riot",
			"Day 8: Task 'Put Down the Riot' completed!",
			"Day 8: The small riot was averted.",
			"Day 8: NEW TASK: Court the Garrison is now available.",
		]],
		[4188, ["agent", "second"], [3, 11, 19], [60, 18, 25], 64, [
			"Day 5: THREAT: A large underhive gang raid is forming. It strikes in 4 days.",
			"Day 5: NEW TASK: Informant Network is now available.",
			"Day 6: Test Administrator made 2 progress on Stop the Gang Raid",
			"Day 6: Second Administrator made 1 progress on Stop the Gang Raid",
			"Day 7: Test Administrator made 5 progress on Stop the Gang Raid",
			"Day 7: Second Administrator made 3 progress on Stop the Gang Raid",
			"Day 8: Test Administrator made 1 progress on Stop the Gang Raid",
			"Day 8: Second Administrator made 7 progress on Stop the Gang Raid",
			"Day 9: Test Administrator made 3 progress on Stop the Gang Raid",
			"Day 9: Second Administrator made 10 progress on Stop the Gang Raid",
			"Day 9: Task 'Stop the Gang Raid' completed!",
			"Day 9: The large underhive gang raid was averted.",
			"Day 9: NEW TASK: Court the Garrison is now available.",
		]],
	]:
		var label := "T7 seed %d " % row[0]
		var state := _state()
		state.day = 4
		state.rng.seed = row[0]
		state.advance_tick()
		for id: String in row[1]:
			var refused := _assign(state, [[id, "response"]])
			if refused != "":
				return label + refused
		for progress: int in row[2]:
			state.advance_tick()
			var error := _expect(label + "day %d work" % state.day, _work(state),
					[["response", progress, row[1]], ["informants", 0, []]])
			if error != "":
				return error
		state.advance_tick()
		var error := _expect_all([
			[label + "log", Array(state.events_log), row[5]],
			[label + "threat", _fields(state.threat), null],
			[label + "tasks", _ids(state.tasks), ["informants", "garrison"]],
			[label + "completed_tasks", _ids(state.completed_tasks), []],
			[label + "current tasks", _current_tasks(state), ["", "", ""]],
			[label + "resources", _amounts(state), row[3]],
			[label + "Next", _next(state), row[4]],
		])
		if error != "":
			return error
	return ""


func test_t8_a_new_threat_on_the_day_one_is_averted() -> String:
	var state := _formed(SMALL_GANG)
	state.threat.days_left = 2
	state.tasks[2].progress = 11
	var error := _assign(state, [["agent", "response"]])
	if error != "":
		return "T8: " + error
	state.rng.seed = 215
	state.advance_tick()
	error = _expect_all([
		["T8 log", Array(state.events_log), [
			"Day 3: Test Administrator made 2 progress on Stop the Gang Raid",
			"Day 3: Task 'Stop the Gang Raid' completed!",
			"Day 3: The small underhive gang raid was averted.",
			"Day 3: NEW TASK: Court the Garrison is now available.",
			"Day 3: THREAT: A large outland bandit raid is forming. It strikes in 4 days.",
		]],
		["T8 threat", _fields(state.threat), [BANDIT, true, 4, 0]],
		["T8 work", _work(state), [["forge", 0, []], ["drill", 0, []], ["informants", 0, []],
				["garrison", 0, []], ["response", 0, []]]],
	])
	if error != "":
		return error
	return _expect_all([
		["T8 task name", state.tasks[4].name, "Stop the Bandit Raid"],
		["T8 required", state.tasks[4].required_progress, 24],
		["T8 current tasks", _current_tasks(state), ["", "", ""]],
		["T8 resources", _amounts(state), [101, 98, 22]],
		["T8 Next", _next(state), 519],
	])


func test_t9_what_a_raid_takes() -> String:
	# Seed of the threat, then [start, taken, left] for each case.
	for raid: Array in [
		[SMALL_GANG, [[22, 15, 5], [17, 15, 0], [16, 14, 0], [2, 0, 0]]],
		[LARGE_GANG, [[37, 30, 5], [32, 30, 0], [31, 29, 0], [2, 0, 0]]],
		[SMALL_BANDIT, [[19, 15, 5], [14, 15, 0], [13, 14, 0], [-1, 0, 0]]],
		[LARGE_BANDIT, [[34, 30, 5], [29, 30, 0], [28, 29, 0], [-1, 0, 0]]],
	]:
		for case: Array in raid[1]:
			var state := _formed(raid[0])
			var is_gang := state.threat.kind == GANG
			var size := "large" if state.threat.is_large else "small"
			var label := "T9 %s %s from %d, " % [size, "gang" if is_gang else "bandit", case[0]]
			if is_gang:
				state.resources.biologics = case[0]
			else:
				state.resources.materials = case[0]
			var error := _assign(state, [["agent", "response"]])
			if error != "":
				return label + error
			state.rng.seed = 1
			state.advance_tick()
			var lines := [
				"Day 3: Test Administrator made 4 progress on Stop the Gang Raid",
				"Day 3: The %s underhive gang raid struck and took %d Biologics." % [size, case[1]],
			] if is_gang else [
				"Day 3: Test Administrator made 4 progress on Stop the Bandit Raid",
				"Day 3: The %s outland bandit raid struck and took %d Materials." % [size, case[1]],
			]
			lines.append("Day 3: NEW TASK: Court the Garrison is now available.")
			error = _expect_all([
				[label + "log", Array(state.events_log), lines],
				[label + "resources", _amounts(state), [101, case[2], 21] if is_gang else [case[2], 98, 21]],
				[label + "threat", _fields(state.threat), null],
				[label + "work", _work(state), [["forge", 0, []], ["drill", 0, []], ["informants", 0, []],
						["garrison", 0, []]]],
				[label + "completed_tasks", _ids(state.completed_tasks), []],
				[label + "current tasks", _current_tasks(state), ["", "", ""]],
				[label + "Next", _next(state), 926],
			])
			if error != "":
				return error
	return ""


func test_t10_a_riot_of_several_days() -> String:
	var state := _formed(SMALL_RIOT)
	var error := _assign(state, [["agent", "forge"]])
	if error != "":
		return "T10: " + error
	state.rng.seed = 1989
	# Day, riot_days, frozen_days, injured_days, work of forge, resources.
	for row: Array in [
		[3, 1, 1, [0, 0, 0], ["forge", 3, ["agent"]], [101, 98, 22]],
		[4, 2, 0, [0, 0, 0], ["forge", 3, ["agent"]], [103, 88, 23]],
		[5, 3, 0, [3, 0, 0], ["forge", 8, []], [105, 85, 24]],
		[6, 4, 0, [2, 0, 0], ["forge", 8, []], [108, 70, 24]],
		[7, 5, 0, [1, 0, 0], ["forge", 8, []], [111, 54, 25]],
	]:
		state.advance_tick()
		error = _expect_all([
			["T10 day", state.day, row[0]],
			["T10 day %d threat" % row[0], _fields(state.threat), [RIOT, false, 0, row[1]]],
			["T10 day %d frozen_days" % row[0], state.frozen_days, row[2]],
			["T10 day %d injured_days" % row[0], _injured_days(state), row[3]],
			["T10 day %d work" % row[0], _work(state),
					[row[4], ["drill", 0, []], ["response", 0, []], ["informants", 0, []]]],
			["T10 day %d resources" % row[0], _amounts(state), row[5]],
		])
		if error != "":
			return error
	return _expect_all([
		["T10 required", state.tasks[2].required_progress, 12],
		["T10 log", Array(state.events_log), [
			"Day 3: Test Administrator made 3 progress on Forge",
			"Day 3: The small riot has broken out.",
			"Day 3: The riot froze work. Paying tasks will not advance tomorrow.",
			"Day 4: The riot destroyed 8 Biologics.",
			"Day 5: Test Administrator made 5 progress on Forge",
			"Day 5: The riot injured Test Administrator, who cannot be assigned for 3 days.",
			"Day 6: The riot destroyed 12 Biologics.",
			"Day 7: The riot destroyed 14 Biologics.",
		]],
		["T10 Next", _next(state), 635],
	])


func test_t11_food_on_three_days_then_put_down() -> String:
	# Size, seed of the threat, destroyed, Biologics after each day, resources at the end.
	for row: Array in [
		["small", SMALL_RIOT, [6, 8, 10], [91, 81, 69], [108, 67, 23]],
		["large", LARGE_RIOT, [10, 12, 14], [87, 73, 57], [108, 55, 23]],
	]:
		var label := "T11 %s " % row[0]
		var state := _formed(row[1])
		state.rng.seed = 22
		var lines := ["Day 3: The %s riot has broken out." % row[0]]
		for i in 3:
			state.advance_tick()
			lines.append("Day %d: The riot destroyed %d Biologics." % [i + 3, row[2][i]])
			var error := _expect(label + "Biologics after day %d" % (i + 3), state.resources.biologics, row[3][i])
			if error != "":
				return error
		state.tasks[2].progress = state.tasks[2].required_progress - 1
		var error := _assign(state, [["agent", "response"]])
		if error != "":
			return label + error
		state.advance_tick()
		lines.append_array([
			"Day 6: Test Administrator made 2 progress on Put Down the Riot",
			"Day 6: Task 'Put Down the Riot' completed!",
			"Day 6: The %s riot was put down after 3 days." % row[0],
			"Day 6: NEW TASK: Court the Garrison is now available.",
		])
		error = _expect_all([
			[label + "log", Array(state.events_log), lines],
			[label + "threat", _fields(state.threat), null],
			[label + "current tasks", _current_tasks(state), ["", "", ""]],
			[label + "work", _work(state), [["forge", 0, []], ["drill", 0, []], ["informants", 0, []],
					["garrison", 0, []]]],
			[label + "resources", _amounts(state), row[4]],
			[label + "Next", _next(state), 475],
		])
		if error != "":
			return error
	return ""


func test_t12_too_little_food() -> String:
	# Size, seed of the threat, Biologics at the start, taken. None are left.
	for row: Array in [
		["small", SMALL_RIOT, 9, 6],
		["small", SMALL_RIOT, 8, 5],
		["small", SMALL_RIOT, 3, 0],
		["large", LARGE_RIOT, 13, 10],
		["large", LARGE_RIOT, 12, 9],
		["large", LARGE_RIOT, 3, 0],
	]:
		var label := "T12 %s from %d, " % [row[0], row[2]]
		var state := _formed(row[1])
		state.resources.biologics = row[2]
		state.rng.seed = 22
		state.advance_tick()
		var error := _expect_all([
			[label + "log", Array(state.events_log), [
				"Day 3: The %s riot has broken out." % row[0],
				"Day 3: The riot destroyed %d Biologics." % row[3],
			]],
			[label + "Biologics", state.resources.biologics, 0],
			[label + "Next", _next(state), 438],
		])
		if error != "":
			return error
	return ""


func test_t13_who_is_injured() -> String:
	# Seed, place of the injured, current tasks after, work of forge and of
	# response, resources, Next after three more days.
	for row: Array in [
		[317, 0, ["", "response", ""], ["forge", 4, []], ["response", 3, ["second"]], [102, 98, 22], 824],
		[75, 1, ["forge", "", ""], ["forge", 3, ["agent"]], ["response", 4, []], [101, 98, 20], 532],
		[627, 2, ["forge", "response", ""], ["forge", 5, ["agent"]], ["response", 2, ["second"]], [103, 97, 21], 785],
	]:
		var label := "T13 seed %d " % row[0]
		var state := _formed(LARGE_RIOT)
		var error := _assign(state, [["agent", "forge"], ["second", "response"]])
		if error != "":
			return label + error
		var injured := state.subordinates[row[1]]
		state.rng.seed = row[0]
		state.advance_tick()
		var injured_days := [0, 0, 0]
		injured_days[row[1]] = 3
		error = _expect_all([
			[label + "injured_days", _injured_days(state), injured_days],
			[label + "current tasks", _current_tasks(state), row[2]],
			[label + "work", _work(state), [row[3], ["drill", 0, []], row[4], ["informants", 0, []]]],
			[label + "resources", _amounts(state), row[5]],
			[label + "last line", state.events_log[-1],
					"Day 3: The riot injured %s, who cannot be assigned for 3 days." % injured.name],
		])
		if error == "":
			error = _check_refused(label + "day 3 ", state, injured.id)
		if error != "":
			return error
		for i in 3:
			state.advance_tick()
			injured_days[row[1]] = 2 - i
			var day_label := label + "day %d " % (i + 4)
			error = _expect_all([
				[day_label + "injured_days", _injured_days(state), injured_days],
				[day_label + "last line", state.events_log[-1],
						"Day %d: The riot destroyed %d Biologics." % [i + 4, 12 + 2 * i]],
			])
			if error == "" and i < 2:
				error = _check_refused(day_label, state, injured.id)
			if error != "":
				return error
		error = _expect_all([
			[label + "Next", _next(state), row[6]],
			[label + "to forge again", state.assign_subordinate_to_task(injured.id, "forge"), true],
		])
		if error != "":
			return error
	return ""


## Every task refuses this subordinate, and nothing changes.
func _check_refused(label: String, state: GameState, id: String) -> String:
	var before := [_work(state), _current_tasks(state), _injured_days(state),
			state.events_log.duplicate(), state.rng.state]
	for task_id: String in ["forge", "drill", "response"]:
		var accepted := state.assign_subordinate_to_task(id, task_id)
		var after := [_work(state), _current_tasks(state), _injured_days(state),
				state.events_log.duplicate(), state.rng.state]
		var error := _expect("%s%s to %s [accepted, state]" % [label, id, task_id],
				[accepted, after], [false, before])
		if error != "":
			return error
	return ""


func test_t14_counting_only_the_uninjured() -> String:
	# injured_days before and after, Biologics, second line, Next.
	for row: Array in [
		[[0, 0, 0], [0, 0, 3], 97,
				"Day 3: The riot injured Third Administrator, who cannot be assigned for 3 days.", 84],
		[[2, 0, 0], [1, 3, 0], 97,
				"Day 3: The riot injured Second Administrator, who cannot be assigned for 3 days.", 84],
		[[2, 0, 2], [1, 3, 1], 97,
				"Day 3: The riot injured Second Administrator, who cannot be assigned for 3 days.", 474],
		[[2, 2, 2], [1, 1, 1], 91, "Day 3: The riot destroyed 6 Biologics.", 474],
	]:
		var label := "T14 %s " % [row[0]]
		var state := _formed(SMALL_RIOT)
		for i in 3:
			state.subordinates[i].injured_days = row[0][i]
		state.rng.seed = 39
		state.advance_tick()
		var error := _expect_all([
			[label + "injured_days", _injured_days(state), row[1]],
			[label + "Biologics", state.resources.biologics, row[2]],
			[label + "log", Array(state.events_log), ["Day 3: The small riot has broken out.", row[3]]],
			[label + "Next", _next(state), row[4]],
		])
		if error != "":
			return error
	return ""


func test_t15_a_freeze_and_the_day_after() -> String:
	var state := _formed(LARGE_RIOT)
	var error := _assign(state, [["agent", "forge"], ["second", "drill"], ["third", "response"]])
	if error != "":
		return "T15: " + error
	state.rng.seed = 3
	# frozen_days, progress of forge, drill and response, resources.
	for row: Array in [
		[1, 1, 1, 1, [101, 98, 22]],
		[0, 1, 2, 3, [104, 83, 22]],
		[0, 4, 3, 6, [107, 66, 24]],
	]:
		state.advance_tick()
		var label := "T15 day %d " % state.day
		error = _expect_all([
			[label + "frozen_days", state.frozen_days, row[0]],
			[label + "work", _work(state), [
				["forge", row[1], ["agent"]], ["drill", row[2], ["second"]], ["response", row[3], ["third"]],
				["informants", 0, []],
			]],
			[label + "current tasks", _current_tasks(state), ["forge", "drill", "response"]],
			[label + "resources", _amounts(state), row[4]],
		])
		if error != "":
			return error
	return _expect_all([
		["T15 log", Array(state.events_log), [
			"Day 3: Test Administrator made 1 progress on Forge",
			"Day 3: Second Administrator made 1 progress on Drill",
			"Day 3: Third Administrator made 1 progress on Put Down the Riot",
			"Day 3: The large riot has broken out.",
			"Day 3: The riot froze work. Paying tasks will not advance tomorrow.",
			"Day 4: Second Administrator made 1 progress on Drill",
			"Day 4: Third Administrator made 2 progress on Put Down the Riot",
			"Day 4: The riot destroyed 12 Biologics.",
			"Day 5: Test Administrator made 3 progress on Forge",
			"Day 5: Second Administrator made 1 progress on Drill",
			"Day 5: Third Administrator made 3 progress on Put Down the Riot",
			"Day 5: The riot destroyed 14 Biologics.",
		]],
		["T15 Next", _next(state), 294],
	])


func test_t16_put_down_after_one_day() -> String:
	var state := _formed(SMALL_RIOT)
	state.tasks[2].progress = 5
	var error := _assign(state, [["agent", "response"], ["second", "forge"]])
	if error != "":
		return "T16: " + error
	state.rng.seed = 1
	state.advance_tick()
	error = _expect("T16 response after day 3", state.tasks[2].progress, 6)
	if error != "":
		return error
	state.advance_tick()
	state.advance_tick()
	return _expect_all([
		["T16 log", Array(state.events_log), [
			"Day 3: Second Administrator made 8 progress on Forge",
			"Day 3: Test Administrator made 1 progress on Put Down the Riot",
			"Day 3: The small riot has broken out.",
			"Day 3: The riot froze work. Paying tasks will not advance tomorrow.",
			"Day 4: Test Administrator made 6 progress on Put Down the Riot",
			"Day 4: Task 'Put Down the Riot' completed!",
			"Day 4: The small riot was put down after 1 day.",
			"Day 4: NEW TASK: Court the Garrison is now available.",
			"Day 5: Second Administrator made 1 progress on Forge",
		]],
		["T16 resources", _amounts(state), [107, 92, 22]],
		["T16 Next", _next(state), 506],
	])


func test_t17_effect_odds() -> String:
	# Food, freeze, injury.
	var counts := [0, 0, 0]
	for seed_value in range(1, 1001):
		var state := _formed(SMALL_RIOT)
		state.rng.seed = seed_value
		state.advance_tick()
		# The line after the outbreak.
		var line := state.events_log[1]
		for i in 3:
			if line.contains(["The riot destroyed", "The riot froze work", "The riot injured"][i]):
				counts[i] += 1
	return _expect("T17 [food, freeze, injury]", counts, [514, 319, 167])


func test_t18_no_second_threat() -> String:
	# Seed of the threat, days_left and riot_days before the tick, fields after it.
	for row: Array in [
		[SMALL_GANG, 3, 0, [GANG, false, 2, 0]],
		[SMALL_RIOT, 0, 1, [RIOT, false, 0, 2]],
	]:
		for seed_value in range(1, 201):
			var state := _formed(row[0])
			var threat := state.threat
			threat.days_left = row[1]
			threat.riot_days = row[2]
			state.resources.biologics = 0
			state.rng.seed = seed_value
			state.advance_tick()
			var label := "T18 threat %d, seed %d " % [row[0], seed_value]
			var error := _expect_all([
				[label + "is the same object", state.threat == threat, true],
				[label + "fields", _fields(state.threat), row[3]],
				[label + "hungry_days", state.population.hungry_days, 1],
				[label + "tasks", _ids(state.tasks), ["forge", "drill", "response", "informants"]],
				[label + "has a THREAT line", state.events_log.any(
						func(line: String) -> bool: return line.contains("THREAT")), false],
			])
			if error != "":
				return error
	return ""


func test_t19_over_long_games() -> String:
	var totals := {"informants": 0, "garrison": 0, "nobles": 0, "calls": 0, "ended": 0}
	var error := _play_long_games("T19", false, totals)
	if error != "":
		return error
	return _expect("T19 games with each task, and calls", totals,
			{"informants": 50, "garrison": 17, "nobles": 50, "calls": 0, "ended": 0})


## Plays the 50 games of T19 and checks `tasks` after every tick. With calls, the
## garrison is called in after every fifth tick if there is a threat, and `tasks`
## is checked again. Adds to the totals: the games that have each task after the
## last tick, the calls made and the calls that ended the threat.
func _play_long_games(test: String, with_calls: bool, totals: Dictionary) -> String:
	for seed_value in range(1, 51):
		var state := GameState.new(_rng(seed_value))
		var expected := ["quota", "harvest", "audit"]
		for tick in range(1, 201):
			state.resources.materials = 5000
			state.resources.biologics = 0 if tick % 2 == 1 else 500
			var threat := state.threat
			var amount := state.tribute.amount
			state.advance_tick()
			# Nobody is assigned, so in a tick a threat ends only by a raid, and
			# then no threat forms the same day.
			if threat != null and state.threat != threat:
				expected.erase("response")
				_append_new(expected, "garrison")
			if state.threat != null and state.threat != threat:
				expected.append("response")
				_append_new(expected, "informants")
			if state.tribute.amount != amount:
				_append_new(expected, "nobles")
			var still_injured := 0
			for days: int in _injured_days(state):
				if days == 1 or days == 2:
					still_injured += 1
			var label := "%s seed %d, tick %d " % [test, seed_value, tick]
			var error := _check_long_game_tasks(label, state, expected)
			if error == "":
				error = _expect(label + "at most two still injured", still_injured <= 2, true)
			if error != "":
				return error

			if with_calls and tick % 5 == 0 and state.threat != null:
				state.soldiers_favours = 1
				error = _call_in_garrison(label, state)
				totals["calls"] += 1
				if state.threat == null:
					totals["ended"] += 1
					expected.erase("response")
					_append_new(expected, "garrison")
				if error == "":
					error = _check_long_game_tasks(label + "after the call, ", state, expected)
				if error != "":
					return error
		var error := _expect("%s seed %d [day, over]" % [test, seed_value],
				[state.day, state.is_game_over()], [201, false])
		if error != "":
			return error
		for id: String in ["informants", "garrison", "nobles"]:
			totals[id] += int(state.has_task(id))
	return ""


func _check_long_game_tasks(label: String, state: GameState, expected: Array) -> String:
	var responses := state.tasks.filter(func(task: SimTask) -> bool: return task.is_response)
	return _expect_all([
		[label + "tasks", _ids(state.tasks), expected],
		[label + "response tasks", _ids(responses), [] if state.threat == null else ["response"]],
	])


func _append_new(ids: Array, id: String) -> void:
	if not ids.has(id):
		ids.append(id)


func test_t20_famine_stops_the_threat_step() -> String:
	var state := _formed(SMALL_GANG)
	state.resources.biologics = 0
	state.population.hungry_days = 2
	state.rng.seed = 1
	state.advance_tick()
	return _expect_all([
		["T20 log", Array(state.events_log), [
			"Day 3: The city went hungry. It needed 4 Biologics and had 1.",
			"Day 3: FAMINE: The city has starved.",
		]],
		["T20 threat", _fields(state.threat), [GANG, false, 1, 0]],
		["T20 tasks", _ids(state.tasks), ["forge", "drill", "response", "informants"]],
		["T20 Next", _next(state), 749],
	])


func test_t21_a_bandit_raid_on_tribute_day() -> String:
	# Materials at the start, lines after the first two, Materials after, failed, Next.
	for row: Array in [
		[43, ["Day 3: WARNING: Failed to pay Imperial tribute! Consequences incoming..."], 29, true, 749],
		[44, ["Day 3: Imperial tribute of 30 Materials paid.",
				"Day 3: NEW TASK: Court the Noble Houses is now available."], 0, false, 730],
	]:
		var label := "T21 from %d, " % row[0]
		var state := _formed(SMALL_BANDIT)
		state.tribute.days_until_due = 1
		state.resources.materials = row[0]
		state.rng.seed = 1
		state.advance_tick()
		var error := _expect_all([
			[label + "log", Array(state.events_log), [
				"Day 3: The small outland bandit raid struck and took 15 Materials.",
				"Day 3: NEW TASK: Court the Garrison is now available.",
			] + row[1]],
			[label + "Materials", state.resources.materials, row[2]],
			[label + "failed", state.tribute.failed, row[3]],
			[label + "Next", _next(state), row[4]],
		])
		if error != "":
			return error
	return ""


# Informants, arriving tasks and the garrison.

## The spec's "Add `garrison`".
func _add_garrison(state: GameState) -> void:
	state.add_task("garrison", "Court the Garrison", INTELLIGENCE, Balance.GARRISON_PROGRESS,
			"Win a favour from the soldiers of the garrison",
			-1, -1, 0, false, SimTask.Grant.SOLDIERS_FAVOUR)


## Calls in the garrison the way the spec says every call is made. Returns "" if it
## was accepted, made no draws and left a response task exactly if a threat is left.
func _call_in_garrison(label: String, state: GameState) -> String:
	var rng_state := state.rng.state
	var can_call := state.can_call_in_garrison()
	var called := state.call_in_garrison()
	return _expect_all([
		[label + "[can call, called]", [can_call, called], [true, true]],
		[label + "rng.state after the call", state.rng.state, rng_state],
		[label + "has response after the call", state.has_task("response"), state.threat != null],
	])


func test_t23_a_countdown_with_informants() -> String:
	# Seed, days_left after each day before the strike, informant_days at the end
	# if they start at 15, resources, Next, log.
	for row: Array in [
		[SMALL_GANG, [6, 5, 4, 3, 2, 1], 8, [114, 66, 28], 867, [
			"Day 5: THREAT: A small underhive gang raid is forming. It strikes in 6 days.",
			"Day 5: NEW TASK: Informant Network is now available.",
			"Day 11: The small underhive gang raid struck and took 15 Biologics.",
			"Day 11: NEW TASK: Court the Garrison is now available.",
		]],
		[LARGE_BANDIT, [7, 6, 5, 4, 3, 2, 1], 7, [87, 80, 25], 66, [
			"Day 5: THREAT: A large outland bandit raid is forming. It strikes in 7 days.",
			"Day 5: NEW TASK: Informant Network is now available.",
			"Day 12: The large outland bandit raid struck and took 30 Materials.",
			"Day 12: NEW TASK: Court the Garrison is now available.",
		]],
	]:
		# With 2 days they run out on Day 6, and nothing else changes.
		for start: int in [15, 2]:
			var label := "T23 seed %d, informant_days %d, " % [row[0], start]
			var state := _state()
			state.day = 4
			state.resources.materials = 100
			state.resources.biologics = 100
			state.resources.minerals = 20
			state.tribute.days_until_due = 100
			state.informant_days = start
			state.rng.seed = row[0]
			for days_left: int in row[1]:
				state.advance_tick()
				if state.threat == null:
					return label + "day %d: there is no threat" % state.day
				var error := _expect(label + "day %d [days_left, informant_days, tasks]" % state.day,
						[state.threat.days_left, state.informant_days, _ids(state.tasks)],
						[days_left, maxi(0, start - (state.day - 4)), ["response", "informants"]])
				if error != "":
					return error
			state.advance_tick()
			var error := _expect_all([
				[label + "threat", _fields(state.threat), null],
				[label + "tasks", _ids(state.tasks), ["informants", "garrison"]],
				[label + "log", Array(state.events_log), row[5]],
				[label + "informant_days at the end", state.informant_days, row[2] if start == 15 else 0],
				[label + "resources", _amounts(state), row[3]],
				[label + "Next", _next(state), row[4]],
			])
			if error != "":
				return error
	return ""


func test_t24_informants_on_their_last_days() -> String:
	# Seed, informant_days before and after, threat, its name, resources, Next.
	for row: Array in [
		[SMALL_GANG, 1, 0, [GANG, false, 3, 0], "small underhive gang raid", [52, 27, 20], 588],
		[SMALL_GANG, 2, 1, [GANG, false, 6, 0], "small underhive gang raid", [52, 27, 20], 588],
		[LARGE_BANDIT, 1, 0, [BANDIT, true, 4, 0], "large outland bandit raid", [52, 28, 20], 781],
		[LARGE_BANDIT, 2, 1, [BANDIT, true, 7, 0], "large outland bandit raid", [52, 28, 20], 781],
	]:
		var label := "T24 seed %d, informant_days %d, " % [row[0], row[1]]
		var state := _state()
		state.informant_days = row[1]
		state.rng.seed = row[0]
		state.advance_tick()
		var error := _expect_all([
			[label + "informant_days after", state.informant_days, row[2]],
			[label + "threat", _fields(state.threat), row[3]],
			[label + "log", Array(state.events_log), [
				"Day 2: THREAT: A %s is forming. It strikes in %d days." % [row[4], row[3][2]],
				"Day 2: NEW TASK: Informant Network is now available.",
			]],
			[label + "resources", _amounts(state), row[5]],
			[label + "Next", _next(state), row[6]],
		])
		if error != "":
			return error
	return ""


func test_t24_informants_change_no_draws() -> String:
	for seed_value in range(1, 501):
		var without := _state()
		without.rng.seed = seed_value
		without.advance_tick()
		var with := _state()
		with.informant_days = 15
		with.rng.seed = seed_value
		with.advance_tick()
		var error := _expect("T24 seed %d [threat is set, resources, rng.state]" % seed_value,
				[with.threat != null, _amounts(with), with.rng.state],
				[without.threat != null, _amounts(without), without.rng.state])
		if error != "":
			return error
	return ""


func test_t25_the_first_threat_and_the_second() -> String:
	var state := _state()
	state.rng.seed = 1479
	# Day, tasks.
	for row: Array in [
		[2, ["response", "informants"]],
		[3, ["response", "informants"]],
		[4, ["response", "informants"]],
		[5, ["informants", "garrison"]],
		[6, ["informants", "garrison", "response"]],
	]:
		state.advance_tick()
		var error := _expect("T25 [day, tasks]", [state.day, _ids(state.tasks)], row)
		if error != "":
			return error
	return _expect_all([
		["T25 log", Array(state.events_log), [
			"Day 2: THREAT: A small outland bandit raid is forming. It strikes in 3 days.",
			"Day 2: NEW TASK: Informant Network is now available.",
			"Day 5: The small outland bandit raid struck and took 15 Materials.",
			"Day 5: NEW TASK: Court the Garrison is now available.",
			"Day 6: THREAT: A small outland bandit raid is forming. It strikes in 3 days.",
		]],
		["T25 threat", _fields(state.threat), [BANDIT, false, 3, 0]],
		["T25 resources", _amounts(state), [46, 17, 24]],
		["T25 Next", _next(state), 270],
	])


func test_t26_where_garrison_arrives_after_a_raid() -> String:
	# Case, days_left, progress of the response task, resources, Next, log.
	for row: Array in [
		["averted", 2, 11, [102, 97, 20], 588, [
			"Day 3: Test Administrator made 4 progress on Stop the Gang Raid",
			"Day 3: Task 'Stop the Gang Raid' completed!",
			"Day 3: The small underhive gang raid was averted.",
			"Day 3: Second Administrator made 9 progress on Informant Network",
			"Day 3: NEW TASK: Court the Garrison is now available.",
		]],
		["struck", 1, 0, [102, 82, 20], 130, [
			"Day 3: Test Administrator made 4 progress on Stop the Gang Raid",
			"Day 3: Second Administrator made 9 progress on Informant Network",
			"Day 3: The small underhive gang raid struck and took 15 Biologics.",
			"Day 3: NEW TASK: Court the Garrison is now available.",
		]],
	]:
		var label := "T26 %s, " % row[0]
		var state := _formed(SMALL_GANG)
		state.threat.days_left = row[1]
		state.tasks[2].progress = row[2]
		var error := _assign(state, [["agent", "response"], ["second", "informants"]])
		if error != "":
			return label + error
		state.rng.seed = 1
		state.advance_tick()
		error = _expect_all([
			[label + "log", Array(state.events_log), row[5]],
			[label + "threat", _fields(state.threat), null],
			[label + "work", _work(state), [["forge", 0, []], ["drill", 0, []],
					["informants", 9, ["second"]], ["garrison", 0, []]]],
			[label + "current tasks", _current_tasks(state), ["", "informants", ""]],
			[label + "resources", _amounts(state), row[3]],
			[label + "Next", _next(state), row[4]],
		])
		if error != "":
			return error
	return ""


func test_t26_where_garrison_arrives_after_a_riot() -> String:
	var state := _formed(SMALL_RIOT)
	var error := _assign(state, [["agent", "response"], ["second", "informants"]])
	if error != "":
		return "T26 riot: " + error
	state.rng.seed = 22
	state.advance_tick()
	error = _expect_all([
		["T26 riot, day 3 threat", _fields(state.threat), [RIOT, false, 0, 1]],
		["T26 riot, day 3 work", _work(state), [["forge", 0, []], ["drill", 0, []],
				["response", 1, ["agent"]], ["informants", 3, ["second"]]]],
		["T26 riot, day 3 resources", _amounts(state), [101, 97, 21]],
	])
	if error != "":
		return error
	state.tasks[2].progress = 11
	state.advance_tick()
	return _expect_all([
		["T26 riot, log", Array(state.events_log), [
			"Day 3: Test Administrator made 1 progress on Put Down the Riot",
			"Day 3: Second Administrator made 3 progress on Informant Network",
			"Day 3: The small riot has broken out.",
			"Day 3: The riot froze work. Paying tasks will not advance tomorrow.",
			"Day 4: Test Administrator made 2 progress on Put Down the Riot",
			"Day 4: Task 'Put Down the Riot' completed!",
			"Day 4: The small riot was put down after 1 day.",
			"Day 4: Second Administrator made 4 progress on Informant Network",
			"Day 4: NEW TASK: Court the Garrison is now available.",
		]],
		["T26 riot, threat", _fields(state.threat), null],
		["T26 riot, work", _work(state), [["forge", 0, []], ["drill", 0, []],
				["informants", 7, ["second"]], ["garrison", 0, []]]],
		["T26 riot, current tasks", _current_tasks(state), ["", "informants", ""]],
		["T26 riot, resources", _amounts(state), [104, 95, 21]],
		["T26 riot, Next", _next(state), 65],
	])


func test_t27_averted_and_a_new_threat_with_informants() -> String:
	var state := _formed(SMALL_GANG)
	state.threat.days_left = 2
	state.tasks[2].progress = 11
	state.tasks[3].progress = 9
	var error := _assign(state, [["agent", "response"], ["second", "informants"]])
	if error != "":
		return "T27: " + error
	state.rng.seed = 29
	state.advance_tick()
	return _expect_all([
		["T27 log", Array(state.events_log), [
			"Day 3: Test Administrator made 2 progress on Stop the Gang Raid",
			"Day 3: Task 'Stop the Gang Raid' completed!",
			"Day 3: The small underhive gang raid was averted.",
			"Day 3: Second Administrator made 4 progress on Informant Network",
			"Day 3: Task 'Informant Network' completed! Informants are active for 15 days.",
			"Day 3: NEW TASK: Court the Garrison is now available.",
			"Day 3: THREAT: A large outland bandit raid is forming. It strikes in 7 days.",
		]],
		["T27 threat", _fields(state.threat), [BANDIT, true, 7, 0]],
		["T27 informant_days", state.informant_days, 15],
		["T27 work", _work(state), [["forge", 0, []], ["drill", 0, []], ["informants", 0, []],
				["garrison", 0, []], ["response", 0, []]]],
		["T27 current tasks", _current_tasks(state), ["", "", ""]],
		["T27 resources", _amounts(state), [103, 97, 21]],
		["T27 Next", _next(state), 127],
	])


func test_t28_the_garrison_averts_a_raid() -> String:
	var state := _formed(SMALL_GANG)
	_add_garrison(state)
	state.soldiers_favours = 1
	state.tasks[2].progress = 3
	var error := _assign(state, [["agent", "response"], ["second", "forge"]])
	if error != "":
		return "T28: " + error
	state.rng.seed = 1
	error = _call_in_garrison("T28 ", state)
	if error != "":
		return error
	var lines := [
		"Day 2: A soldiers' favour was called in. The garrison made 12 progress on Stop the Gang Raid.",
		"Day 2: Task 'Stop the Gang Raid' completed!",
		"Day 2: The small underhive gang raid was averted.",
	]
	error = _expect_all([
		["T28 at once, log", Array(state.events_log), lines],
		["T28 at once, threat", _fields(state.threat), null],
		["T28 at once, work", _work(state), [["forge", 0, ["second"]], ["drill", 0, []],
				["informants", 0, []], ["garrison", 0, []]]],
		["T28 at once, current tasks", _current_tasks(state), ["", "forge", ""]],
		["T28 at once, soldiers_favours", state.soldiers_favours, 0],
		["T28 at once, completed_tasks", _ids(state.completed_tasks), []],
		["T28 at once, resources", _amounts(state), [100, 100, 20]],
	])
	if error != "":
		return error
	state.advance_tick()
	return _expect_all([
		["T28 log", Array(state.events_log),
				lines + ["Day 3: Second Administrator made 8 progress on Forge"]],
		["T28 threat", _fields(state.threat), null],
		["T28 resources", _amounts(state), [101, 98, 21]],
		["T28 Next", _next(state), 52],
	])


func test_t29_the_garrison_puts_down_a_riot() -> String:
	var state := _formed(SMALL_RIOT)
	_add_garrison(state)
	state.soldiers_favours = 1
	var error := _assign(state, [["agent", "response"], ["second", "forge"]])
	if error != "":
		return "T29: " + error
	state.rng.seed = 2
	state.advance_tick()
	error = _expect_all([
		["T29 day 3 threat", _fields(state.threat), [RIOT, false, 0, 1]],
		["T29 day 3 work", _work(state), [["forge", 1, ["second"]], ["drill", 0, []],
				["response", 4, ["agent"]], ["informants", 0, []], ["garrison", 0, []]]],
		["T29 day 3 required", state.tasks[2].required_progress, 12],
	])
	if error == "":
		error = _call_in_garrison("T29 ", state)
	if error == "":
		error = _expect_all([
			["T29 at once, threat", _fields(state.threat), null],
			["T29 at once, work", _work(state), [["forge", 1, ["second"]], ["drill", 0, []],
					["informants", 0, []], ["garrison", 0, []]]],
			["T29 at once, current tasks", _current_tasks(state), ["", "forge", ""]],
			["T29 at once, frozen_days", state.frozen_days, 1],
			["T29 at once, resources", _amounts(state), [101, 97, 21]],
		])
	if error != "":
		return error
	state.advance_tick()
	return _expect_all([
		["T29 log", Array(state.events_log), [
			"Day 3: Second Administrator made 1 progress on Forge",
			"Day 3: Test Administrator made 4 progress on Put Down the Riot",
			"Day 3: The small riot has broken out.",
			"Day 3: The riot froze work. Paying tasks will not advance tomorrow.",
			"Day 3: A soldiers' favour was called in. The garrison made 12 progress on Put Down the Riot.",
			"Day 3: Task 'Put Down the Riot' completed!",
			"Day 3: The small riot was put down after 1 day.",
			"Day 4: THREAT: A large underhive gang raid is forming. It strikes in 4 days.",
		]],
		["T29 threat", _fields(state.threat), [GANG, true, 4, 0]],
		["T29 frozen_days", state.frozen_days, 0],
		["T29 work", _work(state), [["forge", 1, ["second"]], ["drill", 0, []], ["informants", 0, []],
				["garrison", 0, []], ["response", 0, []]]],
		["T29 resources", _amounts(state), [102, 94, 23]],
		["T29 Next", _next(state), 570],
	])


func test_t30_the_garrison_falls_short() -> String:
	# Seed of the threat, workers, whether the threat is still there after the
	# tick, its fields then, work after drill, current tasks, resources, Next, log.
	for row: Array in [
		[LARGE_BANDIT, ["agent", "second"], false, null,
				[["informants", 0, []], ["garrison", 0, []]], ["", "", ""], [71, 97, 21], 438, [
			"Day 2: A soldiers' favour was called in. The garrison made 12 progress on Stop the Bandit Raid.",
			"Day 3: Test Administrator made 1 progress on Stop the Bandit Raid",
			"Day 3: Second Administrator made 3 progress on Stop the Bandit Raid",
			"Day 3: The large outland bandit raid struck and took 30 Materials.",
		]],
		[LARGE_RIOT, ["agent"], true, [RIOT, true, 0, 1],
				[["response", 18, ["agent"]], ["informants", 0, []], ["garrison", 0, []]],
				["response", "", ""], [102, 88, 20], 58, [
			"Day 2: A soldiers' favour was called in. The garrison made 12 progress on Put Down the Riot.",
			"Day 3: Test Administrator made 1 progress on Put Down the Riot",
			"Day 3: The large riot has broken out.",
			"Day 3: The riot destroyed 10 Biologics.",
		]],
	]:
		var label := "T30 threat %d, " % row[0]
		var state := _formed(row[0])
		var threat := state.threat
		var kind := threat.kind
		_add_garrison(state)
		state.soldiers_favours = 1
		state.tasks[2].progress = 5
		for id: String in row[1]:
			var refused := _assign(state, [[id, "response"]])
			if refused != "":
				return label + refused
		state.rng.seed = 22
		var error := _call_in_garrison(label, state)
		if error == "":
			error = _expect_all([
				[label + "at once, is the same object", state.threat == threat, true],
				[label + "at once, threat", _fields(state.threat), [kind, true, 1, 0]],
				[label + "at once, work", _work(state), [["forge", 0, []], ["drill", 0, []],
						["response", 17, row[1]], ["informants", 0, []], ["garrison", 0, []]]],
				[label + "at once, required", state.tasks[2].required_progress, 24],
			])
		if error != "":
			return error
		state.advance_tick()
		error = _expect_all([
			[label + "log", Array(state.events_log), row[8]],
			[label + "is the same object", state.threat == threat, row[2]],
			[label + "threat", _fields(state.threat), row[3]],
			[label + "work", _work(state), [["forge", 0, []], ["drill", 0, []]] + row[4]],
			[label + "current tasks", _current_tasks(state), row[5]],
			[label + "resources", _amounts(state), row[6]],
			[label + "Next", _next(state), row[7]],
		])
		if error != "":
			return error
	return ""


func test_t31_garrison_calls_over_long_games() -> String:
	var totals := {"informants": 0, "garrison": 0, "nobles": 0, "calls": 0, "ended": 0}
	var error := _play_long_games("T31", true, totals)
	if error != "":
		return error
	return _expect("T31 games with each task, and calls", totals,
			{"informants": 50, "garrison": 50, "nobles": 50, "calls": 1142, "ended": 855})
