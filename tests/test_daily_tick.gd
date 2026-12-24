extends RefCounted
## Tests T1 to T23 of hub/specs/daily-tick.md. T24 and T25 are not here: they
## belong in tests/test_balance.gd.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const LOGISTICS := Subordinate.GovernanceArea.LOGISTICS
const SECURITY := Subordinate.GovernanceArea.SECURITY
const MATERIALS := ResourceStockpile.ResourceType.MATERIALS
const BIOLOGICS := ResourceStockpile.ResourceType.BIOLOGICS
const MINERALS := ResourceStockpile.ResourceType.MINERALS
const NONE := GameState.GameOverCause.NONE
const TRIBUTE := GameState.GameOverCause.TRIBUTE
const FAMINE := GameState.GameOverCause.FAMINE

# Scenarios A, B and C, copied from "The recorded scenarios" in the spec. They
# are recordings of this game. Never adjust them to fit the code.
#
# Each row of a DRAWS table is one tick: the sides of each die rolled for tasks,
# what those dice gave, the resource draws, and the event draws. The dice of all
# workers on all tasks are in one list, in the order they are rolled. No event
# draws means that the event check is not made.

## One row per starting subordinate.
const A_CONSTRUCTION_DRAWS := [
	[0, 1, 0, 0.4666, 0.8261, 0.8535, 5],
	[1, 0, 1, 0.3074, 0.9763, 0.7287, 0],
	[1, 0, 2, 0.9225, 0.5616, 0.5898, 4],
]

const A_DRAWS := [
	[[3, 6], [3, 5], [3, 2, 1], [0.9520]],
	[[3, 6], [2, 3], [1, 2, 2], [0.6786]],
	[[3, 6], [1, 2], [1, 2, 0], [0.3235]],
	[[3, 6], [1, 2], [3, 2, 2], [0.0196, 2, 6]],
	[[3, 6], [1, 4], [3, 1, 0], [0.4722]],
	[[3, 6, 6], [2, 4, 3], [1, 2, 1], [0.6749]],
	[[3, 6], [1, 6], [3, 2, 1], [0.0867, 4]],
	[[3, 6, 6], [3, 5, 2], [1, 2, 0], [0.0374, 1, 6]],
	[[3, 6, 6], [1, 1, 3], [3, 2, 0], [0.8253]],
	[[3, 6, 6], [3, 3, 6], [2, 1, 1], [0.7737]],
	[[3, 6, 6], [1, 3, 3], [2, 2, 0], [0.0259, 0, 7]],
	[[3, 6, 6], [2, 4, 3], [2, 2, 1], [0.2520]],
	[[3, 6, 6], [2, 1, 6], [2, 1, 0], [0.3189]],
	[[3, 6], [3, 5], [1, 1, 0], [0.7063]],
	[[3, 6, 6], [1, 1, 1], [1, 1, 2], [0.7516]],
	[[3, 6, 6], [2, 3, 4], [2, 1, 2], [0.2435]],
	[[3, 6, 6], [2, 5, 5], [2, 2, 0], [0.0838, 1, 5]],
	[[3, 6], [2, 4], [3, 2, 1], [0.0883, 3]],
]

const A_TASKS: Array[String] = ["quota", "harvest", "audit"]

## Day, the progress of the tasks above in order, Materials, Biologics, Minerals,
## days until due, amount, hungry days.
const A_STATES := [
	[2, 3, 5, 1, 53, 28, 21, 6, 30, 0],
	[3, 5, 8, 2, 54, 26, 23, 5, 30, 0],
	[4, 6, 10, 3, 55, 24, 23, 4, 30, 0],
	[5, 7, 12, 4, 52, 22, 25, 3, 30, 0],
	[6, 8, 0, 5, 55, 31, 25, 2, 30, 0],
	[7, 14, 3, 5, 56, 29, 26, 1, 30, 0],
	[8, 0, 9, 5, 41, 27, 27, 10, 40, 0],
	[9, 8, 11, 5, 42, 19, 27, 9, 40, 0],
	[10, 10, 14, 5, 45, 17, 27, 8, 40, 0],
	[11, 0, 0, 5, 59, 26, 28, 7, 40, 0],
	[12, 4, 3, 5, 61, 24, 35, 6, 40, 0],
	[13, 10, 6, 5, 63, 22, 36, 5, 40, 0],
	[14, 13, 12, 5, 65, 19, 36, 4, 40, 0],
	[15, 0, 0, 5, 78, 28, 36, 3, 40, 0],
	[16, 2, 1, 5, 79, 25, 38, 2, 40, 0],
	[17, 7, 5, 5, 81, 22, 40, 1, 40, 0],
	[18, 14, 10, 5, 43, 15, 40, 10, 50, 0],
	[19, 0, 14, 5, 58, 13, 41, 9, 50, 0],
]

const A_LOG := [
	"Day 2: Administrator Vex made 3 progress on Foundry Quota",
	"Day 2: Strategos Korrath made 5 progress on Hydroponics Harvest",
	"Day 2: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 3: Administrator Vex made 2 progress on Foundry Quota",
	"Day 3: Strategos Korrath made 3 progress on Hydroponics Harvest",
	"Day 3: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 4: Administrator Vex made 1 progress on Foundry Quota",
	"Day 4: Strategos Korrath made 2 progress on Hydroponics Harvest",
	"Day 4: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 5: Administrator Vex made 1 progress on Foundry Quota",
	"Day 5: Strategos Korrath made 2 progress on Hydroponics Harvest",
	"Day 5: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 5: Equipment malfunction - materials needed for repairs.",
	"Day 6: Administrator Vex made 1 progress on Foundry Quota",
	"Day 6: Strategos Korrath made 4 progress on Hydroponics Harvest",
	"Day 6: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 6: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 6: Task 'Test Action: Administrative Audit' completed!",
	"Day 7: Administrator Vex made 2 progress on Foundry Quota",
	"Day 7: Courtier Illyana made 4 progress on Foundry Quota",
	"Day 7: Strategos Korrath made 3 progress on Hydroponics Harvest",
	"Day 8: Administrator Vex made 1 progress on Foundry Quota",
	"Day 8: Task 'Foundry Quota' completed! +12 Materials.",
	"Day 8: Strategos Korrath made 6 progress on Hydroponics Harvest",
	"Day 8: Imperial tribute of 30 Materials paid.",
	"Day 8: Heretic cell discovered in the manufacturing district.",
	"Day 9: Administrator Vex made 3 progress on Foundry Quota",
	"Day 9: Courtier Illyana made 5 progress on Foundry Quota",
	"Day 9: Strategos Korrath made 2 progress on Hydroponics Harvest",
	"Day 9: Food riots in the lower sectors - biologics consumed.",
	"Day 10: Administrator Vex made 1 progress on Foundry Quota",
	"Day 10: Courtier Illyana made 1 progress on Foundry Quota",
	"Day 10: Strategos Korrath made 3 progress on Hydroponics Harvest",
	"Day 11: Administrator Vex made 3 progress on Foundry Quota",
	"Day 11: Courtier Illyana made 3 progress on Foundry Quota",
	"Day 11: Task 'Foundry Quota' completed! +12 Materials.",
	"Day 11: Strategos Korrath made 6 progress on Hydroponics Harvest",
	"Day 11: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 12: Administrator Vex made 1 progress on Foundry Quota",
	"Day 12: Courtier Illyana made 3 progress on Foundry Quota",
	"Day 12: Strategos Korrath made 3 progress on Hydroponics Harvest",
	"Day 12: Asteroid mining yields extra minerals!",
	"Day 13: Administrator Vex made 2 progress on Foundry Quota",
	"Day 13: Courtier Illyana made 4 progress on Foundry Quota",
	"Day 13: Strategos Korrath made 3 progress on Hydroponics Harvest",
	"Day 14: Administrator Vex made 2 progress on Foundry Quota",
	"Day 14: Courtier Illyana made 1 progress on Foundry Quota",
	"Day 14: Strategos Korrath made 6 progress on Hydroponics Harvest",
	"Day 15: Administrator Vex made 3 progress on Foundry Quota",
	"Day 15: Task 'Foundry Quota' completed! +12 Materials.",
	"Day 15: Strategos Korrath made 5 progress on Hydroponics Harvest",
	"Day 15: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 16: Administrator Vex made 1 progress on Foundry Quota",
	"Day 16: Courtier Illyana made 1 progress on Foundry Quota",
	"Day 16: Strategos Korrath made 1 progress on Hydroponics Harvest",
	"Day 17: Administrator Vex made 2 progress on Foundry Quota",
	"Day 17: Courtier Illyana made 3 progress on Foundry Quota",
	"Day 17: Strategos Korrath made 4 progress on Hydroponics Harvest",
	"Day 18: Administrator Vex made 2 progress on Foundry Quota",
	"Day 18: Courtier Illyana made 5 progress on Foundry Quota",
	"Day 18: Strategos Korrath made 5 progress on Hydroponics Harvest",
	"Day 18: Imperial tribute of 40 Materials paid.",
	"Day 18: Food riots in the lower sectors - biologics consumed.",
	"Day 19: Administrator Vex made 2 progress on Foundry Quota",
	"Day 19: Task 'Foundry Quota' completed! +12 Materials.",
	"Day 19: Strategos Korrath made 4 progress on Hydroponics Harvest",
	"Day 19: Merchant convoy arrives with trade opportunities.",
]

const B_DRAWS := [
	[[3, 10, 10, 6], [1, 1, 4, 4], [1, 1, 2], [0.7581]],
	[[3, 10, 10, 6], [3, 3, 9, 3], [1, 1, 0], [0.2051]],
	[[3, 10, 10, 6], [2, 7, 7, 4], [1, 1, 2], [0.0967, 2, 3]],
	[[3, 10, 10, 6], [2, 9, 7, 2], [1, 1, 2], [0.0358, 1, 8]],
	[[10, 6, 6], [5, 2, 5], [3, 1, 2], [0.7581]],
	[[10, 6], [9, 6], [2, 1, 1], [0.0030, 3]],
	[[10, 6, 6], [3, 5, 6], [1, 2, 1], []],
]

const B_TASKS: Array[String] = ["sweep", "crop"]

const B_STATES := [
	[2, 2, 10, 15, 0, 2, 6, 30, 1],
	[3, 8, 24, 16, 0, 2, 5, 30, 2],
	[4, 17, 0, 14, 22, 4, 4, 30, 0],
	[5, 25, 11, 15, 11, 6, 3, 30, 0],
	[6, 25, 25, 18, 8, 8, 2, 30, 0],
	[7, 25, 0, 20, 30, 9, 1, 30, 0],
	[8, 25, 16, 21, 28, 10, 0, 30, 0],
]

const B_LOG := [
	"Day 2: Agent Two made 2 progress on Sweep",
	"Day 2: Agent One made 10 progress on Crop",
	"Day 2: The city went hungry. It needed 4 Biologics and had 1.",
	"Day 3: Agent Two made 6 progress on Sweep",
	"Day 3: Agent One made 14 progress on Crop",
	"Day 3: The city went hungry. It needed 4 Biologics and had 1.",
	"Day 4: Agent Two made 9 progress on Sweep",
	"Day 4: Agent One made 13 progress on Crop",
	"Day 4: Task 'Crop' completed! +25 Biologics.",
	"Day 4: Equipment malfunction - materials needed for repairs.",
	"Day 5: Agent Two made 11 progress on Sweep",
	"Day 5: Task 'Sweep' completed!",
	"Day 5: Agent One made 11 progress on Crop",
	"Day 5: Food riots in the lower sectors - biologics consumed.",
	"Day 6: Agent One made 9 progress on Crop",
	"Day 6: Agent Two made 5 progress on Crop",
	"Day 7: Agent One made 17 progress on Crop",
	"Day 7: Task 'Crop' completed! +25 Biologics.",
	"Day 7: Merchant convoy arrives with trade opportunities.",
	"Day 8: Agent One made 10 progress on Crop",
	"Day 8: Agent Two made 6 progress on Crop",
	"Day 8: WARNING: Failed to pay Imperial tribute! Consequences incoming...",
]

const C_DRAWS := [
	[[10, 6], [8, 1], [2, 1, 0], [0.7897]],
	[[10, 6], [10, 4], [3, 2, 1], [0.6731]],
	[[10, 6], [4, 4], [1, 1, 2], [0.2961]],
	[[10, 6], [1, 6], [2, 1, 2], [0.7277]],
	[[10, 6], [7, 3], [3, 2, 2], [0.2663]],
	[[10, 6], [8, 4], [3, 2, 2], [0.8281]],
	[[10, 6], [2, 3], [3, 1, 2], [0.0064, 1, 10]],
	[[10, 6, 6], [7, 5, 1], [2, 2, 1], [0.6481]],
	[[10, 6], [5, 2], [3, 2, 1], [0.9643]],
	[[10, 6, 6], [10, 1, 2], [2, 2, 2], [0.1624]],
	[[10, 6], [8, 4], [1, 2, 1], []],
]

const C_TASKS: Array[String] = ["ore", "tally"]

const C_STATES := [
	[2, 11, 1, 12, 17, 0, 6, 30, 0],
	[3, 0, 2, 25, 15, 1, 5, 30, 0],
	[4, 10, 3, 26, 12, 3, 4, 30, 0],
	[5, 19, 4, 28, 9, 5, 3, 30, 0],
	[6, 0, 5, 41, 7, 7, 2, 30, 0],
	[7, 14, 6, 44, 5, 9, 1, 30, 0],
	[8, 0, 6, 27, 2, 11, 10, 40, 0],
	[9, 15, 6, 29, 0, 12, 9, 40, 0],
	[10, 0, 6, 42, 0, 13, 8, 40, 1],
	[11, 15, 6, 44, 0, 15, 7, 40, 2],
	[12, 0, 6, 55, 0, 16, 6, 40, 3],
]

const C_LOG := [
	"Day 2: Agent One made 11 progress on Ore",
	"Day 2: Agent Two made 1 progress on Tally",
	"Day 3: Agent One made 16 progress on Ore",
	"Day 3: Task 'Ore' completed! +10 Materials.",
	"Day 3: Agent Two made 1 progress on Tally",
	"Day 4: Agent One made 10 progress on Ore",
	"Day 4: Agent Two made 1 progress on Tally",
	"Day 5: Agent One made 9 progress on Ore",
	"Day 5: Agent Two made 1 progress on Tally",
	"Day 6: Agent One made 12 progress on Ore",
	"Day 6: Task 'Ore' completed! +10 Materials.",
	"Day 6: Agent Two made 1 progress on Tally",
	"Day 7: Agent One made 14 progress on Ore",
	"Day 7: Agent Two made 1 progress on Tally",
	"Day 7: Task 'Tally' completed!",
	"Day 8: Agent One made 7 progress on Ore",
	"Day 8: Task 'Ore' completed! +10 Materials.",
	"Day 8: Imperial tribute of 30 Materials paid.",
	"Day 8: Food riots in the lower sectors - biologics consumed.",
	"Day 9: Agent One made 14 progress on Ore",
	"Day 9: Agent Two made 1 progress on Ore",
	"Day 10: Agent One made 9 progress on Ore",
	"Day 10: Task 'Ore' completed! +10 Materials.",
	"Day 10: The city went hungry. It needed 4 Biologics and had 2.",
	"Day 11: Agent One made 13 progress on Ore",
	"Day 11: Agent Two made 2 progress on Ore",
	"Day 11: The city went hungry. It needed 4 Biologics and had 2.",
	"Day 12: Agent One made 14 progress on Ore",
	"Day 12: Task 'Ore' completed! +10 Materials.",
	"Day 12: The city went hungry. It needed 4 Biologics and had 2.",
	"Day 12: FAMINE: The city has starved.",
]

const MISSED_DAY_2 := "Day 2: WARNING: Failed to pay Imperial tribute! Consequences incoming..."
const PAID_DAY_2 := "Day 2: Imperial tribute of 30 Materials paid."
const HUNGRY_DAY_2 := "Day 2: The city went hungry. It needed 4 Biologics and had %d."
const FAMINE_DAY_2 := "Day 2: FAMINE: The city has starved."
const MALFUNCTION_DAY_2 := "Day 2: Equipment malfunction - materials needed for repairs."

## Lowest and highest size for each event that has one, by its position in the draw.
const EVENT_SIZES := {0: [3, 8], 1: [5, 10], 2: [3, 7]}


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _pool(dice: Array[int]) -> DicePool:
	var pool := DicePool.new()
	pool.dice = dice
	return pool


## The spec's standard setup: one subordinate and no tasks.
func _state() -> GameState:
	var state := GameState.new(RandomNumberGenerator.new())
	state.subordinates = [
		Subordinate.new("agent", "Test Administrator", _pool([6]), _pool([6]), _pool([6])),
	]
	state.tasks = []
	return state


func _amounts(state: GameState) -> Array:
	return [state.resources.materials, state.resources.biologics, state.resources.minerals]


func _task_ids(tasks: Array[SimTask]) -> Array:
	var ids := []
	for task in tasks:
		ids.append(task.id)
	return ids


func _subordinate_ids(state: GameState) -> Array:
	var ids := []
	for subordinate in state.subordinates:
		ids.append(subordinate.id)
	return ids


## Which tasks are active, and who is on each.
func _workers(state: GameState) -> Array:
	var rows := []
	for task in state.tasks:
		rows.append([task.id, task.assigned_subordinates.duplicate()])
	return rows


func _current_tasks(state: GameState) -> Array:
	var ids := []
	for subordinate in state.subordinates:
		ids.append(subordinate.current_task)
	return ids


func _lines_with(state: GameState, text: String) -> Array:
	var lines := []
	for line in state.events_log:
		if line.contains(text):
			lines.append(line)
	return lines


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


## Every value of a new game in G1, except the generator.
func _check_new_game(label: String, state: GameState) -> String:
	var tasks := []
	for task in state.tasks:
		tasks.append([task.id, task.progress, task.assigned_subordinates.duplicate()])
	return _expect_all([
		[label + " day", state.day, 1],
		[label + " resources", _amounts(state), [50, 30, 20]],
		[label + " population size", state.population.size, 4000],
		[label + " hungry_days", state.population.hungry_days, 0],
		[label + " starved", state.population.starved, false],
		[label + " subordinates", _subordinate_ids(state), ["vex", "korrath", "illyana"]],
		[label + " current tasks", _current_tasks(state), ["", "", ""]],
		[label + " tasks", tasks, [["quota", 0, []], ["harvest", 0, []], ["audit", 0, []]]],
		[label + " completed_tasks", state.completed_tasks.size(), 0],
		[label + " events_log", state.events_log.size(), 0],
		[label + " days until due", state.tribute.days_until_due, 7],
		[label + " amount", state.tribute.amount, 30],
		[label + " failed", state.tribute.failed, false],
		[label + " cause", state.game_over_cause(), NONE],
		[label + " is_game_over", state.is_game_over(), false],
	])


func test_t1_new_game() -> String:
	var rng := _rng(8)
	var state := GameState.new(rng)
	var error := _check_new_game("T1", state)
	if error != "":
		return error
	return _expect_all([
		["T1 rng is the one passed in", state.rng == rng, true],
		["T1 next draw", rng.randi_range(1, 1000), 10],
	])


func test_t2_test_state_does_not_leak() -> String:
	var state := _state()
	var other := GameState.new(RandomNumberGenerator.new())
	return _expect_all([
		["T2 subordinates", _subordinate_ids(state), ["agent"]],
		["T2 tasks", _task_ids(state.tasks), []],
		["T2 other subordinates", _subordinate_ids(other), ["vex", "korrath", "illyana"]],
		["T2 other tasks", _task_ids(other.tasks), ["quota", "harvest", "audit"]],
	])


func _second() -> Subordinate:
	return Subordinate.new("second", "Second Administrator", _pool([10]), _pool([10]), _pool([10]))


## The setup of T3 with these payouts, after its one tick. Null if an assignment
## was refused.
func _forge_and_farm_after_tick(forge_pays: int, farm_pays: int) -> GameState:
	var state := _state()
	state.subordinates.append(_second())
	state.resources.materials = 22
	state.resources.biologics = 0
	state.population.hungry_days = 2
	state.tribute.days_until_due = 1
	state.add_task("forge", "Forge", LOGISTICS, 1, "", -1, MATERIALS, forge_pays)
	state.add_task("farm", "Farm", LOGISTICS, 1, "", -1, BIOLOGICS, farm_pays)
	for pair: Array in [["agent", "forge"], ["second", "farm"]]:
		if not state.assign_subordinate_to_task(pair[0], pair[1]):
			return null
	state.rng.seed = 112
	state.advance_tick()
	return state


func test_t3_step_order() -> String:
	var state := _forge_and_farm_after_tick(5, 3)
	if state == null:
		return "T3: an assignment was refused"
	var progress := []
	for task in state.tasks:
		progress.append(task.progress)
	return _expect_all([
		["T3 log", Array(state.events_log), [
			"Day 2: Test Administrator made 4 progress on Forge",
			"Day 2: Task 'Forge' completed! +5 Materials.",
			"Day 2: Second Administrator made 1 progress on Farm",
			"Day 2: Task 'Farm' completed! +3 Biologics.",
			"Day 2: Imperial tribute of 30 Materials paid.",
			"Day 2: Equipment malfunction - materials needed for repairs.",
		]],
		["T3 day", state.day, 2],
		["T3 tasks", _workers(state), [["forge", []], ["farm", []]]],
		["T3 progress", progress, [0, 0]],
		["T3 current tasks", _current_tasks(state), ["", ""]],
		["T3 completed_tasks", _task_ids(state.completed_tasks), []],
		["T3 days until due", state.tribute.days_until_due, 10],
		["T3 amount", state.tribute.amount, 40],
		["T3 hungry_days", state.population.hungry_days, 0],
		["T3 cause", state.game_over_cause(), NONE],
		["T3 resources", _amounts(state), [0, 0, 21]],
		["T3 next draw", state.rng.randi_range(1, 1000), 172],
	])


func test_t4_income_counts_for_any_roll() -> String:
	for seed_value in range(1, 101):
		var state := _state()
		state.resources.materials = 29
		state.tribute.days_until_due = 1
		state.rng.seed = seed_value
		state.advance_tick()
		var error := _expect("T4 seed %d first line" % seed_value,
				Array(state.events_log.slice(0, 1)), ["Day 2: Imperial tribute of 30 Materials paid."])
		if error != "":
			return error
	return ""


func test_t5_not_due_yet() -> String:
	var state := _state()
	state.tribute.days_until_due = 2
	state.rng.seed = 1
	state.advance_tick()
	var error := _expect_all([
		["T5 tick 1 days until due", state.tribute.days_until_due, 1],
		["T5 tick 1 tribute lines", _lines_with(state, "tribute"), []],
	])
	if error != "":
		return error
	state.advance_tick()
	return _expect_all([
		["T5 tick 2 days until due", state.tribute.days_until_due, 10],
		["T5 tick 2 amount", state.tribute.amount, 40],
		["T5 tick 2 number of tribute lines", _lines_with(state, "Imperial tribute").size(), 1],
	])


func test_t6_overdue_counter() -> String:
	var state := _state()
	state.tribute.days_until_due = 0
	state.rng.seed = 1
	state.advance_tick()
	var error := _expect_all([
		["T6 tribute lines", _lines_with(state, "tribute"), [PAID_DAY_2]],
		["T6 days until due", state.tribute.days_until_due, 10],
		["T6 amount", state.tribute.amount, 40],
	])
	if error != "":
		return error

	state = _state()
	state.tribute.days_until_due = 0
	state.resources.materials = 0
	state.rng.seed = 1
	state.advance_tick()
	return _expect_all([
		["T6 missed, log", Array(state.events_log), [MISSED_DAY_2]],
		["T6 missed, days until due", state.tribute.days_until_due, -1],
		["T6 missed, amount", state.tribute.amount, 30],
		["T6 missed, cause", state.game_over_cause(), TRIBUTE],
	])


func test_t7_draw_table() -> String:
	var turns_not_taken := 0
	for seed_value in range(1, 101):
		var state := _state()
		state.subordinates.append(_second())
		state.subordinates.append(
				Subordinate.new("third", "Third Administrator", _pool([3]), _pool([3]), _pool([3])))
		state.add_task("a", "A", LOGISTICS, 100)
		state.add_task("b", "B", LOGISTICS, 100)
		state.add_task("c", "C", LOGISTICS, 8, "", -1, MINERALS, 1)
		for pair: Array in [["agent", "a"], ["second", "c"], ["third", "c"]]:
			if not state.assign_subordinate_to_task(pair[0], pair[1]):
				return "T7: assigning %s to %s was refused" % pair
		state.rng.seed = seed_value
		state.advance_tick()

		var by_hand := _rng(seed_value)
		var roll := by_hand.randi_range(1, 6)
		var c_progress := by_hand.randi_range(1, 10)
		if c_progress < 8:
			c_progress += by_hand.randi_range(1, 3)
		else:
			turns_not_taken += 1
		if c_progress >= 8:
			c_progress = 0
		by_hand.randi_range(1, 3)
		by_hand.randi_range(1, 2)
		by_hand.randi_range(0, 2)
		if by_hand.randf() < 0.1:
			var event := by_hand.randi_range(0, 4)
			if EVENT_SIZES.has(event):
				by_hand.randi_range(EVENT_SIZES[event][0], EVENT_SIZES[event][1])
		var error := _expect_all([
			["T7 seed %d progress of a" % seed_value, state.tasks[0].progress, roll],
			["T7 seed %d progress of b" % seed_value, state.tasks[1].progress, 0],
			["T7 seed %d progress of c" % seed_value, state.tasks[2].progress, c_progress],
			["T7 seed %d rng.state" % seed_value, state.rng.state, by_hand.state],
		])
		if error != "":
			return error
	return _expect("T7 seeds in which third takes no turn", turns_not_taken, 32)


## A new game with seed 8, played for 40 ticks. Everyone who is free is assigned
## before each tick. Returns [label, value] rows, or an empty list if an
## assignment was refused.
func _play_t8() -> Array:
	var state := GameState.new(_rng(8))
	var all_tasks := state.tasks.duplicate()
	var materials_after_tribute := []
	for tick in range(1, 41):
		for subordinate in state.subordinates:
			if subordinate.current_task != "":
				continue
			var task_id := "quota" if subordinate.id == "vex" else "harvest"
			if not state.assign_subordinate_to_task(subordinate.id, task_id):
				return []
		state.advance_tick()
		if tick in [7, 17, 27, 37]:
			materials_after_tribute.append(state.resources.materials)
	var progress := []
	for task: SimTask in all_tasks:
		progress.append(task.progress)
	return [
		["day", state.day],
		["cause", state.game_over_cause()],
		["hungry lines", _lines_with(state, "went hungry")],
		["resources", _amounts(state)],
		["days until due", state.tribute.days_until_due],
		["amount", state.tribute.amount],
		["tribute lines", _lines_with(state, "tribute")],
		["Materials after ticks 7, 17, 27 and 37", materials_after_tribute],
		["hungry_days", state.population.hungry_days],
		["events_log", Array(state.events_log)],
		["progress", progress],
		["completed_tasks", _task_ids(state.completed_tasks)],
		["rng.state", state.rng.state],
	]


func test_t8_same_seed_same_result() -> String:
	var first := _play_t8()
	var second := _play_t8()
	if first.is_empty() or second.is_empty():
		return "T8: an assignment was refused"
	# The first rows of _play_t8, in the same order.
	var expected := [41, NONE, [], [194, 48, 64], 7, 70, [
		"Day 8: Imperial tribute of 30 Materials paid.",
		"Day 18: Imperial tribute of 40 Materials paid.",
		"Day 28: Imperial tribute of 50 Materials paid.",
		"Day 38: Imperial tribute of 60 Materials paid.",
	], [82, 121, 154, 165], 0]
	for i in expected.size():
		var error := _expect("T8 " + first[i][0], first[i][1], expected[i])
		if error != "":
			return error
	for i in first.size():
		var error := _expect("T8 second run, %s" % first[i][0], second[i][1], first[i][1])
		if error != "":
			return error
	return ""


func test_t9_log_is_never_trimmed() -> String:
	var state := _state()
	state.add_task("watch", "Long Watch", LOGISTICS, 10, "", 1000)
	if not state.assign_subordinate_to_task("agent", "watch"):
		return "T9: assigning agent to watch was refused"
	state.rng.seed = 1
	for tick in range(1, 201):
		var before := state.events_log.duplicate()
		# So that no tribute is missed and no day is hungry, whatever the seed.
		state.resources.materials = 1000
		state.resources.biologics = 1000
		state.advance_tick()
		if state.events_log.slice(0, before.size()) != before:
			return "T9 tick %d: earlier log lines changed" % tick
	for line in state.events_log:
		if not line.begins_with("Day "):
			return "T9: line does not start with 'Day ': %s" % line
	return _expect_all([
		["T9 number of lines", state.events_log.size(), 245],
		["T9 first line", state.events_log[0],
				"Day 2: Test Administrator made 1 progress on Long Watch"],
		["T9 day", state.day, 201],
		["T9 amount", state.tribute.amount, 230],
		["T9 is_game_over", state.is_game_over(), false],
	])


func test_t10_no_scene() -> String:
	if (Engine.get_main_loop() as SceneTree).current_scene != null:
		return "T10: a scene is loaded, so this test shows nothing"
	var state := GameState.new(RandomNumberGenerator.new())
	state.advance_tick()
	return _expect("T10 day", state.day, 2)


# The recorded scenarios.

## Compares one draw with the table. The message blames the generator, because
## the simulation is not involved.
func _check_draw(label: String, actual: Variant, expected: Variant) -> String:
	var same: bool
	if expected is float:
		same = absf(actual - expected) <= 0.0001
	else:
		same = actual == expected
	if same:
		return ""
	return ("%s: GODOT'S GENERATOR HAS CHANGED, the simulation is not at fault. "
			+ "Record the tables again (hub/specs/daily-tick.md). Expected %s, got %s") % [
			label, str(expected), str(actual)]


## Makes the draws of three starting subordinates and compares them.
func _check_construction_draws(label: String, rng: RandomNumberGenerator, rows: Array) -> String:
	for row: Array in rows:
		for i in row.size():
			var actual: Variant
			if row[i] is float:
				actual = rng.randf()
			else:
				# The last draw is the need. The others are die types.
				actual = rng.randi_range(0, 5 if i == row.size() - 1 else 2)
			var error := _check_draw("%s construction draw %s" % [label, str(row)], actual, row[i])
			if error != "":
				return error
	return ""


## Makes the draws of every tick in the table and compares them.
func _check_tick_draws(label: String, rng: RandomNumberGenerator, rows: Array) -> String:
	for tick in range(1, rows.size() + 1):
		var row: Array = rows[tick - 1]
		var actual := []
		for sides: int in row[0]:
			actual.append(rng.randi_range(1, sides))
		actual.append(rng.randi_range(1, 3))
		actual.append(rng.randi_range(1, 2))
		actual.append(rng.randi_range(0, 2))
		var event: Array = row[3]
		if not event.is_empty():
			actual.append(rng.randf())
		if event.size() > 1:
			actual.append(rng.randi_range(0, 4))
		if event.size() > 2:
			var sizes: Array = EVENT_SIZES[event[1]]
			actual.append(rng.randi_range(sizes[0], sizes[1]))
		var expected: Array = row[1] + row[2] + event
		for i in expected.size():
			var error := _check_draw("%s tick %d draw %d" % [label, tick, i + 1], actual[i], expected[i])
			if error != "":
				return error
	return ""


## Ticks once per row of `states`, comparing every column after each tick.
## `assignments` maps a tick to the [subordinate, task] pairs assigned after it.
## The game must be over, with this cause, from tick `over_from` on, or never if
## that is 0.
func _check_ticks(label: String, state: GameState, task_ids: Array[String], states: Array, assignments: Dictionary, over_from: int = 0, cause: GameState.GameOverCause = NONE) -> String:
	# Completed tasks leave `tasks`, so keep hold of them from the start.
	var by_id := {}
	for task in state.tasks + state.completed_tasks:
		by_id[task.id] = task
	var columns: Array = ["day"] + Array(task_ids) + ["Materials", "Biologics", "Minerals",
			"days until due", "amount", "hungry days"]
	for tick in range(1, states.size() + 1):
		state.advance_tick()
		var actual := [state.day]
		for id in task_ids:
			actual.append(by_id[id].progress)
		actual.append_array(_amounts(state))
		actual.append(state.tribute.days_until_due)
		actual.append(state.tribute.amount)
		actual.append(state.population.hungry_days)
		for i in columns.size():
			var error := _expect("%s tick %d, %s" % [label, tick, columns[i]], actual[i], states[tick - 1][i])
			if error != "":
				return error
		var cause_error := _expect("%s tick %d, game_over_cause" % [label, tick],
				state.game_over_cause(), cause if over_from > 0 and tick >= over_from else NONE)
		if cause_error != "":
			return cause_error
		var refused := _assign_all("%s after tick %d" % [label, tick], state, assignments.get(tick, []))
		if refused != "":
			return refused
	return ""


## Makes each [subordinate, task] assignment in turn. Returns "" if all were
## accepted.
func _assign_all(label: String, state: GameState, pairs: Array) -> String:
	for pair: Array in pairs:
		if not state.assign_subordinate_to_task(pair[0], pair[1]):
			return "%s: assigning %s to %s was refused" % [label, pair[0], pair[1]]
	return ""


func _check_end(label: String, state: GameState, log_lines: Array, completed: Array, by_hand: RandomNumberGenerator) -> String:
	for i in mini(state.events_log.size(), log_lines.size()):
		var error := _expect("%s log line %d" % [label, i + 1], state.events_log[i], log_lines[i])
		if error != "":
			return error
	return _expect_all([
		[label + " number of log lines", state.events_log.size(), log_lines.size()],
		[label + " completed_tasks", _task_ids(state.completed_tasks), completed],
		[label + " final rng.state (a draw was missed or added)", state.rng.state, by_hand.state],
	])


func test_t11_scenario_a() -> String:
	var by_hand := _rng(1678)
	var error := _check_construction_draws("T11", by_hand, A_CONSTRUCTION_DRAWS)
	if error == "":
		error = _check_tick_draws("T11", by_hand, A_DRAWS)
	if error != "":
		return error

	var state := GameState.new(_rng(1678))
	error = _assign_all("T11 at the start", state,
			[["vex", "quota"], ["korrath", "harvest"], ["illyana", "audit"]])
	if error == "":
		error = _check_ticks("T11", state, A_TASKS, A_STATES, {
			5: [["korrath", "harvest"], ["illyana", "quota"]],
			7: [["vex", "quota"], ["illyana", "quota"]],
			10: [["vex", "quota"], ["korrath", "harvest"], ["illyana", "quota"]],
			14: [["vex", "quota"], ["korrath", "harvest"], ["illyana", "quota"]],
		})
	if error == "":
		error = _check_end("T11", state, A_LOG, ["audit"], by_hand)
	if error != "":
		return error
	return _expect("T11 tasks at the end", _workers(state), [["quota", []], ["harvest", ["korrath"]]])


## The subordinates of scenarios B and C, with no tasks and no Minerals.
func _agents_state(materials: int, biologics: int) -> GameState:
	var state := GameState.new(RandomNumberGenerator.new())
	var one := Subordinate.new("one", "Agent One", _pool([10, 6]), _pool([6]), _pool([3]), "Rare spices")
	one.need_fulfilled = true
	var two := Subordinate.new("two", "Agent Two", _pool([6]), _pool([3, 10]), _pool([6]))
	state.subordinates = [one, two]
	state.tasks = []
	state.resources.materials = materials
	state.resources.biologics = biologics
	state.resources.minerals = 0
	return state


func test_t12_scenario_b() -> String:
	var by_hand := _rng(1897)
	var error := _check_tick_draws("T12", by_hand, B_DRAWS)
	if error != "":
		return error

	var state := _agents_state(14, 0)
	state.add_task("sweep", "Sweep", SECURITY, 25)
	state.add_task("crop", "Crop", LOGISTICS, 30, "", -1, BIOLOGICS, 25)
	error = _assign_all("T12 at the start", state, [["one", "crop"], ["two", "sweep"]])
	if error != "":
		return error
	state.rng.seed = 1897
	error = _check_ticks("T12", state, B_TASKS, B_STATES, {
		3: [["one", "crop"]],
		4: [["two", "crop"]],
		6: [["one", "crop"], ["two", "crop"]],
	}, 7, TRIBUTE)
	if error == "":
		error = _check_end("T12", state, B_LOG, ["sweep"], by_hand)
	if error == "":
		error = _expect("T12 tasks at the end", _workers(state), [["crop", ["one", "two"]]])
	if error == "":
		error = _check_ten_more_ticks("T12", state, B_TASKS, B_STATES.back(), TRIBUTE)
	if error != "":
		return error
	return _check_end("T12 after ten more ticks,", state, B_LOG, ["sweep"], by_hand)


func test_t13_scenario_c() -> String:
	var by_hand := _rng(1)
	var error := _check_tick_draws("T13", by_hand, C_DRAWS)
	if error != "":
		return error

	var state := _agents_state(10, 20)
	state.add_task("ore", "Ore", LOGISTICS, 20, "", -1, MATERIALS, 10)
	state.add_task("tally", "Tally", LOGISTICS, 10, "", 6)
	error = _assign_all("T13 at the start", state, [["one", "ore"], ["two", "tally"]])
	if error != "":
		return error
	state.rng.seed = 1
	error = _check_ticks("T13", state, C_TASKS, C_STATES, {
		2: [["one", "ore"]],
		5: [["one", "ore"]],
		6: [["two", "ore"]],
		7: [["one", "ore"], ["two", "ore"]],
		9: [["one", "ore"], ["two", "ore"]],
	}, 11, FAMINE)
	if error == "":
		error = _check_end("T13", state, C_LOG, ["tally"], by_hand)
	if error == "":
		error = _expect_all([
			["T13 tasks at the end", _workers(state), [["ore", []]]],
			["T13 current tasks at the end", _current_tasks(state), ["", ""]],
		])
	if error == "":
		error = _assign_all("T13 after the famine", state, [["one", "ore"]])
	if error == "":
		error = _check_ten_more_ticks("T13", state, C_TASKS, C_STATES.back(), FAMINE)
	if error != "":
		return error
	return _check_end("T13 after ten more ticks,", state, C_LOG, ["tally"], by_hand)


## Ticks ten times after the end of the game. Every column stays as in `row`.
func _check_ten_more_ticks(label: String, state: GameState, task_ids: Array[String], row: Array, cause: GameState.GameOverCause) -> String:
	var same_rows := []
	for i in 10:
		same_rows.append(row)
	return _check_ticks(label + " after the end,", state, task_ids, same_rows, {}, 1, cause)


# Game over.

const PUSH_LINES := [
	"Day 2: Test Administrator made 4 progress on Last Push",
	"Day 2: Task 'Last Push' completed!",
]


## The setup of T14 with these values, after its one tick. Null if the
## assignment was refused.
func _push_state_after_tick(materials: int, biologics: int = 30, hungry_days: int = 0, days_until_due: int = 1) -> GameState:
	var state := _state()
	state.resources.materials = materials
	state.resources.biologics = biologics
	state.population.hungry_days = hungry_days
	state.tribute.days_until_due = days_until_due
	state.add_task("push", "Last Push", LOGISTICS, 1)
	if not state.assign_subordinate_to_task("agent", "push"):
		return null
	state.rng.seed = 198
	state.advance_tick()
	return state


## The state of the generator after the draws of that tick: without the event
## draws if the game ended on it.
func _push_rng_state(game_ended: bool) -> int:
	var by_hand := _rng(198)
	by_hand.randi_range(1, 6)
	by_hand.randi_range(1, 3)
	by_hand.randi_range(1, 2)
	by_hand.randi_range(0, 2)
	if not game_ended:
		by_hand.randf()
		by_hand.randi_range(0, 4)
		by_hand.randi_range(3, 7)
	return by_hand.state


## Everything about that tick. `log_end` is what follows the two task lines.
func _check_push(label: String, state: GameState, resources: Array, days_until_due: int, amount: int, hungry_days: int, cause: GameState.GameOverCause, log_end: Array) -> String:
	var over := cause != NONE
	return _expect_all([
		[label + "day", state.day, 2],
		[label + "resources", _amounts(state), resources],
		[label + "days until due", state.tribute.days_until_due, days_until_due],
		[label + "amount", state.tribute.amount, amount],
		[label + "failed", state.tribute.failed, cause == TRIBUTE],
		[label + "population size", state.population.size, 4000],
		[label + "hungry_days", state.population.hungry_days, hungry_days],
		[label + "starved", state.population.starved, cause == FAMINE],
		[label + "cause", state.game_over_cause(), cause],
		[label + "is_game_over", state.is_game_over(), over],
		[label + "tasks", _task_ids(state.tasks), []],
		[label + "completed_tasks", _task_ids(state.completed_tasks), ["push"]],
		[label + "current_task", _current_tasks(state), [""]],
		[label + "log", Array(state.events_log), PUSH_LINES + log_end],
		[label + "rng.state", state.rng.state, _push_rng_state(over)],
		[label + "next draw", state.rng.randi_range(1, 1000), 1 if over else 836],
	])


func test_t14_failing_tick() -> String:
	# [materials, resources after, days until due, amount, cause, end of the log]
	for case: Array in [
		[26, [29, 28, 21], 0, 30, TRIBUTE, [MISSED_DAY_2]],
		[27, [0, 28, 21], 10, 40, NONE, [PAID_DAY_2, MALFUNCTION_DAY_2]],
	]:
		var state := _push_state_after_tick(case[0])
		if state == null:
			return "T14: assigning agent to push was refused"
		var error := _check_push("T14 Materials %d, " % case[0], state, case[1], case[2], case[3],
				0, case[4], case[5])
		if error != "":
			return error
	return ""


## Everything that must stay the same after game over, as [label, value] rows.
func _snapshot(state: GameState) -> Array:
	var tasks := []
	for task in state.tasks:
		tasks.append([task.id, task.progress, task.assigned_subordinates.duplicate()])
	var subordinates := []
	for subordinate in state.subordinates:
		subordinates.append([subordinate.id, subordinate.current_task])
	return [
		["day", state.day],
		["days until due", state.tribute.days_until_due],
		["amount", state.tribute.amount],
		["failed", state.tribute.failed],
		["population size", state.population.size],
		["hungry_days", state.population.hungry_days],
		["starved", state.population.starved],
		["cause", state.game_over_cause()],
		["resources", _amounts(state)],
		["tasks", tasks],
		["completed_tasks", _task_ids(state.completed_tasks)],
		["subordinates", subordinates],
		["events_log", state.events_log.duplicate()],
		["rng.state", state.rng.state],
	]


## Ticks this many times. Everything in _snapshot must stay as it was.
func _check_nothing_changes(label: String, state: GameState, ticks: int) -> String:
	var noted := _snapshot(state)
	for tick in range(1, ticks + 1):
		state.advance_tick()
		var now := _snapshot(state)
		for i in noted.size():
			var error := _expect("%s extra tick %d, %s" % [label, tick, noted[i][0]], now[i][1], noted[i][1])
			if error != "":
				return error
	return ""


## Adds task `later` to a game that is over and ticks ten more times.
func _check_later_is_not_worked(label: String, state: GameState) -> String:
	state.add_task("later", "Later", LOGISTICS, 10)
	if not state.assign_subordinate_to_task("agent", "later"):
		return label + ": assigning agent to later was refused"
	var error := _check_nothing_changes(label, state, 10)
	if error != "":
		return error
	return _expect_all([
		[label + " progress of later", state.tasks[0].progress, 0],
		[label + " later is assigned to", _workers(state), [["later", ["agent"]]]],
	])


func test_t15_nothing_changes_after_a_miss() -> String:
	var state := _push_state_after_tick(26)
	if state == null:
		return "T15: assigning agent to push was refused"
	var error := _check_later_is_not_worked("T15", state)
	if error != "":
		return error
	return _expect_all([
		["T15 day", state.day, 2],
		["T15 days until due", state.tribute.days_until_due, 0],
		["T15 resources", _amounts(state), [29, 28, 21]],
		["T15 number of log lines", state.events_log.size(), 3],
		["T15 last line", state.events_log[-1], MISSED_DAY_2],
	])


func test_t16_a_miss_for_any_roll() -> String:
	for seed_value in range(1, 101):
		var state := _state()
		state.resources.materials = 26
		state.tribute.days_until_due = 1
		state.rng.seed = seed_value
		state.advance_tick()

		var by_hand := _rng(seed_value)
		var income := by_hand.randi_range(1, 3)
		by_hand.randi_range(1, 2)
		by_hand.randi_range(0, 2)
		var error := _expect_all([
			["T16 seed %d log" % seed_value, Array(state.events_log), [MISSED_DAY_2]],
			["T16 seed %d Materials" % seed_value, state.resources.materials, 26 + income],
			["T16 seed %d rng.state" % seed_value, state.rng.state, by_hand.state],
		])
		if error != "":
			return error
	return ""


func test_t17_new_game_after_game_over() -> String:
	# [cause, resources after the first game's tick, its log]
	for case: Array in [
		[TRIBUTE, [2, 28, 20], [MISSED_DAY_2]],
		[FAMINE, [52, 0, 20], [HUNGRY_DAY_2 % 2, FAMINE_DAY_2]],
	]:
		var label := "T17 %s" % ("tribute" if case[0] == TRIBUTE else "famine")
		var rng := _rng(8)
		var first := GameState.new(rng)
		if case[0] == TRIBUTE:
			first.resources.materials = 0
			first.tribute.days_until_due = 1
		else:
			first.resources.biologics = 0
			first.population.hungry_days = 2
		first.advance_tick()
		var error := _expect_all([
			[label + ", first game's cause", first.game_over_cause(), case[0]],
			[label + ", first game's resources", _amounts(first), case[1]],
			[label + ", first game's log", Array(first.events_log), case[2]],
		])
		if error != "":
			return error

		var second := GameState.new(rng)
		error = _check_new_game(label + ", second game's", second)
		if error != "":
			return error
		second.advance_tick()
		error = _expect_all([
			[label + ", second game's day after a tick", second.day, 2],
			[label + ", second game's days until due after a tick", second.tribute.days_until_due, 6],
			[label + ", second game's resources after a tick", _amounts(second), [53, 27, 21]],
			[label + ", second game's hungry_days after a tick", second.population.hungry_days, 0],
			[label + ", first game's day", first.day, 2],
			[label + ", first game is still over", first.game_over_cause(), case[0]],
		])
		if error != "":
			return error
	return ""


func test_t18_a_payout_saves_the_day() -> String:
	# [forge pays, farm pays, cause, resources, hungry_days, days until due,
	# amount, lines after the four task lines, next draw]
	for case: Array in [
		[5, 3, NONE, [0, 0, 21], 0, 10, 40, [PAID_DAY_2, MALFUNCTION_DAY_2], 172],
		[5, 2, FAMINE, [30, 0, 21], 3, 0, 30, [HUNGRY_DAY_2 % 3, FAMINE_DAY_2], 275],
		[4, 3, TRIBUTE, [29, 0, 21], 0, 0, 30, [MISSED_DAY_2], 275],
	]:
		var label := "T18 Forge %d, Farm %d, " % [case[0], case[1]]
		var state := _forge_and_farm_after_tick(case[0], case[1])
		if state == null:
			return label + "an assignment was refused"
		var error := _expect_all([
			[label + "cause", state.game_over_cause(), case[2]],
			[label + "resources", _amounts(state), case[3]],
			[label + "hungry_days", state.population.hungry_days, case[4]],
			[label + "days until due", state.tribute.days_until_due, case[5]],
			[label + "amount", state.tribute.amount, case[6]],
			[label + "log after the task lines", Array(state.events_log.slice(4)), case[7]],
			[label + "next draw", state.rng.randi_range(1, 1000), case[8]],
		])
		if error != "":
			return error
	return ""


# Famine.

func test_t19_starving_day() -> String:
	# [biologics, resources after, hungry_days, cause, end of the log]
	for case: Array in [
		[1, [53, 0, 21], 3, FAMINE, [HUNGRY_DAY_2 % 3, FAMINE_DAY_2]],
		[2, [49, 0, 21], 0, NONE, [MALFUNCTION_DAY_2]],
	]:
		var state := _push_state_after_tick(50, case[0], 2, 5)
		if state == null:
			return "T19: assigning agent to push was refused"
		var error := _check_push("T19 Biologics %d, " % case[0], state, case[1], 4, 30, case[2],
				case[3], case[4])
		if error != "":
			return error
	return ""


func test_t20_nothing_changes_after_a_famine() -> String:
	var state := _push_state_after_tick(50, 1, 2, 5)
	if state == null:
		return "T20: assigning agent to push was refused"
	var error := _check_later_is_not_worked("T20", state)
	if error != "":
		return error
	error = _expect_all([
		["T20 day", state.day, 2],
		["T20 days until due", state.tribute.days_until_due, 4],
		["T20 resources", _amounts(state), [53, 0, 21]],
		["T20 hungry_days", state.population.hungry_days, 3],
		["T20 starved", state.population.starved, true],
		["T20 number of log lines", state.events_log.size(), 4],
		["T20 last line", state.events_log[-1], FAMINE_DAY_2],
	])
	if error != "":
		return error
	state.resources.materials = 1000
	state.resources.biologics = 1000
	return _check_nothing_changes("T20 with late food,", state, 1)


func test_t21_famine_on_the_day_a_tribute_is_due() -> String:
	# [materials, resources after]
	for case: Array in [[1000, [1003, 0, 21]], [0, [3, 0, 21]]]:
		var state := _push_state_after_tick(case[0], 1, 2, 1)
		if state == null:
			return "T21: assigning agent to push was refused"
		var error := _check_push("T21 Materials %d, " % case[0], state, case[1], 0, 30, 3, FAMINE,
				[HUNGRY_DAY_2 % 3, FAMINE_DAY_2])
		if error != "":
			return error
	return ""


func test_t22_hungry_on_the_day_a_tribute_is_due() -> String:
	# [materials, resources after, days until due, amount, cause, lines after the hungry line]
	for case: Array in [
		[26, [29, 0, 21], 0, 30, TRIBUTE, [MISSED_DAY_2]],
		[27, [0, 0, 21], 10, 40, NONE, [PAID_DAY_2, MALFUNCTION_DAY_2]],
	]:
		var state := _push_state_after_tick(case[0], 1, 1, 1)
		if state == null:
			return "T22: assigning agent to push was refused"
		var error := _check_push("T22 Materials %d, " % case[0], state, case[1], case[2], case[3], 2,
				case[4], [HUNGRY_DAY_2 % 3] + case[5])
		if error != "":
			return error
	return ""


func test_t23_a_famine_for_any_roll() -> String:
	for seed_value in range(1, 101):
		var state := _state()
		state.resources.biologics = 1
		state.population.hungry_days = 2
		state.rng.seed = seed_value
		state.advance_tick()

		var by_hand := _rng(seed_value)
		var materials := by_hand.randi_range(1, 3)
		var biologics := by_hand.randi_range(1, 2)
		var minerals := by_hand.randi_range(0, 2)
		var error := _expect_all([
			["T23 seed %d log" % seed_value, Array(state.events_log),
					[HUNGRY_DAY_2 % (1 + biologics), FAMINE_DAY_2]],
			["T23 seed %d resources" % seed_value, _amounts(state), [50 + materials, 0, 20 + minerals]],
			["T23 seed %d rng.state" % seed_value, state.rng.state, by_hand.state],
		])
		if error != "":
			return error
	return ""
