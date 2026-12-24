extends RefCounted
## Tests T1 to T17 of hub/specs/daily-tick.md.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const LOGISTICS := Subordinate.GovernanceArea.LOGISTICS
const SECURITY := Subordinate.GovernanceArea.SECURITY

# The parity tables, copied from "Parity with the prototype" in the spec. They
# record what the Python prototype did with these rolls, except the end of
# scenario B, where a failed tribute now ends the game. Never adjust them to fit
# the code.
#
# Each row of a DRAWS table is one tick: the sides of each die rolled for tasks,
# what those dice gave, the resource draws, and the event draws. No event draws
# means that the event check is not made.

## One row per starting subordinate.
const A_CONSTRUCTION_DRAWS := [
	[2, 1, 2, 0.0909, 2, 0.1606, 0, 0.0870, 1, 1],
	[0, 0, 1, 0.9422, 0.3880, 0.5431, 3],
	[0, 1, 1, 0.9753, 0.3813, 0.6312, 2],
]

const A_DRAWS := [
	[[10, 10, 3], [10, 4, 1], [3, 1, 1], [0.7002]],
	[[10, 10, 3], [10, 3, 3], [2, 2, 1], [0.0435, 2, 3]],
	[[3], [3], [1, 1, 0], [0.9236]],
	[[3], [2], [2, 1, 1], [0.3404]],
	[[3], [2], [2, 1, 2], [0.5219]],
	[[3, 6], [2, 5], [2, 2, 0], [0.8340]],
	[[6], [2], [2, 2, 0], [0.0671, 0, 8]],
	[[6], [3], [1, 1, 2], [0.5602]],
	[[6], [2], [3, 1, 2], [0.7104]],
	[[6], [4], [2, 2, 1], [0.1401]],
]

const A_TASKS: Array[String] = ["mining", "patrol", "nobles", "audit"]

## Day, the tasks above in order, Materials, Biologics, Minerals, days until due.
const A_STATES := [
	[2, 14, 1, 0, 1, 53, 31, 21, 6],
	[3, 15, 4, 0, 2, 52, 33, 22, 5],
	[4, 15, 7, 0, 3, 53, 34, 22, 4],
	[5, 15, 9, 0, 4, 55, 35, 23, 3],
	[6, 15, 11, 0, 5, 57, 36, 25, 2],
	[7, 15, 12, 5, 5, 59, 38, 25, 1],
	[8, 15, 12, 7, 5, 31, 40, 33, 30],
	[9, 15, 12, 10, 5, 32, 41, 35, 29],
	[10, 15, 12, 12, 5, 35, 42, 37, 28],
	[11, 15, 12, 16, 5, 37, 44, 38, 27],
]

const A_LOG := [
	"Day 2: Administrator Vex made 14 progress on Improve Mining Operations",
	"Day 2: Strategos Korrath made 1 progress on Security Patrol Schedule",
	"Day 2: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 3: Administrator Vex made 13 progress on Improve Mining Operations",
	"Day 3: Task 'Improve Mining Operations' completed!",
	"Day 3: Strategos Korrath made 3 progress on Security Patrol Schedule",
	"Day 3: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 3: Equipment malfunction - materials needed for repairs.",
	"Day 4: Strategos Korrath made 3 progress on Security Patrol Schedule",
	"Day 4: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 5: Strategos Korrath made 2 progress on Security Patrol Schedule",
	"Day 5: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 6: Strategos Korrath made 2 progress on Security Patrol Schedule",
	"Day 6: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 6: Task 'Test Action: Administrative Audit' completed!",
	"Day 7: Strategos Korrath made 2 progress on Security Patrol Schedule",
	"Day 7: Task 'Security Patrol Schedule' completed!",
	"Day 7: Courtier Illyana made 5 progress on Noble Relations",
	"Day 8: Courtier Illyana made 2 progress on Noble Relations",
	"Day 8: Imperial tribute of 30 Materials paid.",
	"Day 8: Asteroid mining yields extra minerals!",
	"Day 9: Courtier Illyana made 3 progress on Noble Relations",
	"Day 10: Courtier Illyana made 2 progress on Noble Relations",
	"Day 11: Courtier Illyana made 4 progress on Noble Relations",
]

const B_DRAWS := [
	[[3, 10, 10, 6], [2, 2, 7, 5], [1, 2, 1], [0.8311]],
	[[3, 10, 10, 6], [1, 9, 1, 6], [3, 1, 1], [0.1024]],
	[[3, 10, 10, 6], [1, 7, 1, 6], [2, 2, 1], [0.0112, 3]],
	[[3, 10, 10, 6], [1, 8, 10, 3], [1, 2, 1], [0.8684]],
	[[3, 10], [3, 1], [3, 2, 1], [0.7728]],
	[[3, 10], [3, 10], [1, 1, 2], [0.6153]],
	[[3, 10], [3, 1], [2, 1, 2], []],
]

const B_TASKS: Array[String] = ["tally", "sweep", "survey"]

## Day, the tasks above in order, Materials, Biologics, Minerals, days until due.
const B_STATES := [
	[2, 0, 4, 14, 15, 8, 1, 6],
	[3, 0, 14, 23, 18, 9, 2, 5],
	[4, 0, 22, 32, 20, 11, 3, 4],
	[5, 0, 31, 40, 21, 13, 4, 3],
	[6, 0, 35, 40, 24, 15, 5, 2],
	[7, 0, 48, 40, 25, 16, 7, 1],
	[8, 0, 52, 40, 27, 17, 9, 0],
]

const B_LOG := [
	"Day 2: Agent Two made 4 progress on Sweep",
	"Day 2: Agent One made 14 progress on Survey",
	"Day 3: Agent Two made 10 progress on Sweep",
	"Day 3: Agent One made 9 progress on Survey",
	"Day 4: Agent Two made 8 progress on Sweep",
	"Day 4: Agent One made 9 progress on Survey",
	"Day 4: Merchant convoy arrives with trade opportunities.",
	"Day 5: Agent Two made 9 progress on Sweep",
	"Day 5: Agent One made 15 progress on Survey",
	"Day 5: Task 'Survey' completed!",
	"Day 6: Agent Two made 4 progress on Sweep",
	"Day 7: Agent Two made 13 progress on Sweep",
	"Day 8: Agent Two made 4 progress on Sweep",
	"Day 8: WARNING: Failed to pay Imperial tribute! Consequences incoming...",
]

# Scenario C has the setup of scenario B, with 3 more Materials.

const C_DRAWS := [
	[[3, 10, 10, 6], [2, 2, 7, 5], [1, 2, 1], [0.8311]],
	[[3, 10, 10, 6], [1, 9, 1, 6], [3, 1, 1], [0.1024]],
	[[3, 10, 10, 6], [1, 7, 1, 6], [2, 2, 1], [0.0112, 3]],
	[[3, 10, 10, 6], [1, 8, 10, 3], [1, 2, 1], [0.8684]],
	[[3, 10], [3, 1], [3, 2, 1], [0.7728]],
	[[3, 10], [3, 10], [1, 1, 2], [0.6153]],
	[[3, 10], [3, 1], [2, 1, 2], [0.9519]],
	[[3, 10], [1, 6], [3, 2, 2], [0.3409]],
	[[3, 10], [2, 3], [2, 2, 0], [0.9315]],
	[[], [], [1, 2, 0], [0.9063]],
	[[], [], [2, 1, 1], [0.2444]],
	[[], [], [3, 2, 2], [0.7537]],
	[[], [], [3, 2, 2], [0.0892, 1, 6]],
	[[], [], [2, 1, 0], [0.0481, 2, 5]],
	[[], [], [1, 2, 0], [0.0320, 0, 8]],
]

## The same columns as B_STATES.
const C_STATES := [
	[2, 0, 4, 14, 18, 8, 1, 6],
	[3, 0, 14, 23, 21, 9, 2, 5],
	[4, 0, 22, 32, 23, 11, 3, 4],
	[5, 0, 31, 40, 24, 13, 4, 3],
	[6, 0, 35, 40, 27, 15, 5, 2],
	[7, 0, 48, 40, 28, 16, 7, 1],
	[8, 0, 52, 40, 0, 17, 9, 30],
	[9, 0, 59, 40, 3, 19, 11, 29],
	[10, 1, 60, 40, 5, 21, 11, 28],
	[11, 2, 60, 40, 6, 23, 11, 27],
	[12, 3, 60, 40, 8, 24, 12, 26],
	[13, 4, 60, 40, 11, 26, 14, 25],
	[14, 5, 60, 40, 14, 22, 16, 24],
	[15, 6, 60, 40, 11, 23, 16, 23],
	[16, 7, 60, 40, 12, 25, 24, 22],
]

const C_LOG := [
	"Day 2: Agent Two made 4 progress on Sweep",
	"Day 2: Agent One made 14 progress on Survey",
	"Day 3: Agent Two made 10 progress on Sweep",
	"Day 3: Agent One made 9 progress on Survey",
	"Day 4: Agent Two made 8 progress on Sweep",
	"Day 4: Agent One made 9 progress on Survey",
	"Day 4: Merchant convoy arrives with trade opportunities.",
	"Day 5: Agent Two made 9 progress on Sweep",
	"Day 5: Agent One made 15 progress on Survey",
	"Day 5: Task 'Survey' completed!",
	"Day 6: Agent Two made 4 progress on Sweep",
	"Day 7: Agent Two made 13 progress on Sweep",
	"Day 8: Agent Two made 4 progress on Sweep",
	"Day 8: Imperial tribute of 30 Materials paid.",
	"Day 9: Agent Two made 7 progress on Sweep",
	"Day 10: Agent One made 1 progress on Tally",
	"Day 10: Agent Two made 5 progress on Sweep",
	"Day 10: Task 'Sweep' completed!",
	"Day 11: Agent One made 1 progress on Tally",
	"Day 12: Agent One made 1 progress on Tally",
	"Day 13: Agent One made 1 progress on Tally",
	"Day 14: Agent One made 1 progress on Tally",
	"Day 14: Food riots in the lower sectors - biologics consumed.",
	"Day 15: Agent One made 1 progress on Tally",
	"Day 15: Equipment malfunction - materials needed for repairs.",
	"Day 16: Agent One made 1 progress on Tally",
	"Day 16: Asteroid mining yields extra minerals!",
]

const MISSED_DAY_2 := "Day 2: WARNING: Failed to pay Imperial tribute! Consequences incoming..."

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


func _count_lines(state: GameState, text: String) -> int:
	var count := 0
	for line in state.events_log:
		if line.contains(text):
			count += 1
	return count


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


func test_t1_new_game() -> String:
	var rng := _rng(8)
	var state := GameState.new(rng)
	var tasks := []
	for task in state.tasks:
		tasks.append([task.id, task.progress, task.assigned_subordinates.duplicate()])
	var current_tasks := []
	for subordinate in state.subordinates:
		current_tasks.append(subordinate.current_task)
	return _expect_all([
		["T1 rng is the one passed in", state.rng == rng, true],
		["T1 day", state.day, 1],
		["T1 resources", _amounts(state), [50, 30, 20]],
		["T1 subordinates", _subordinate_ids(state), ["vex", "korrath", "illyana"]],
		["T1 current tasks", current_tasks, ["", "", ""]],
		["T1 tasks", tasks, [["mining", 0, []], ["patrol", 0, []], ["nobles", 0, []], ["audit", 0, []]]],
		["T1 completed_tasks", state.completed_tasks.size(), 0],
		["T1 events_log", state.events_log.size(), 0],
		["T1 days until due", state.tribute.days_until_due, 7],
		["T1 tribute amount", state.tribute.amount, 30],
		["T1 tribute failed", state.tribute.failed, false],
		["T1 is_game_over", state.is_game_over(), false],
		["T1 next draw", rng.randi_range(1, 1000), 10],
	])


func test_t2_test_state_does_not_leak() -> String:
	var state := _state()
	var other := GameState.new(RandomNumberGenerator.new())
	return _expect_all([
		["T2 subordinates", _subordinate_ids(state), ["agent"]],
		["T2 tasks", _task_ids(state.tasks), []],
		["T2 other subordinates", _subordinate_ids(other), ["vex", "korrath", "illyana"]],
		["T2 other tasks", _task_ids(other.tasks), ["mining", "patrol", "nobles", "audit"]],
	])


func test_t3_step_order() -> String:
	var state := _state()
	state.resources.materials = 29
	state.tribute.days_until_due = 1
	state.add_task("push", "Last Push", LOGISTICS, 1)
	if not state.assign_subordinate_to_task("agent", "push"):
		return "T3: assigning agent to push was refused"
	state.rng.seed = 198
	state.advance_tick()
	return _expect_all([
		["T3 log", Array(state.events_log), [
			"Day 2: Test Administrator made 4 progress on Last Push",
			"Day 2: Task 'Last Push' completed!",
			"Day 2: Imperial tribute of 30 Materials paid.",
			"Day 2: Equipment malfunction - materials needed for repairs.",
		]],
		["T3 day", state.day, 2],
		["T3 tasks", _task_ids(state.tasks), []],
		["T3 current_task", state.subordinates[0].current_task, ""],
		["T3 days until due", state.tribute.days_until_due, 30],
		["T3 resources", _amounts(state), [2, 32, 21]],
		["T3 next draw", state.rng.randi_range(1, 1000), 836],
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
		["T5 tick 1 tribute lines", _count_lines(state, "tribute"), 0],
	])
	if error != "":
		return error
	state.advance_tick()
	return _expect_all([
		["T5 tick 2 days until due", state.tribute.days_until_due, 30],
		["T5 tick 2 tribute lines", _count_lines(state, "Imperial tribute"), 1],
	])


func test_t6_overdue_counter() -> String:
	var state := _state()
	state.tribute.days_until_due = 0
	state.rng.seed = 1
	state.advance_tick()
	var error := _expect_all([
		["T6 paid lines", _count_lines(state, "Imperial tribute of 30 Materials paid."), 1],
		["T6 days until due", state.tribute.days_until_due, 30],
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
		["T6 missed, is_game_over", state.is_game_over(), true],
	])


func test_t7_draw_table() -> String:
	for seed_value in range(1, 101):
		var state := _state()
		state.add_task("a", "A", LOGISTICS, 100)
		state.add_task("b", "B", LOGISTICS, 100)
		state.assign_subordinate_to_task("agent", "a")
		state.rng.seed = seed_value
		state.advance_tick()

		var by_hand := _rng(seed_value)
		var roll := by_hand.randi_range(1, 6)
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
			["T7 seed %d rng.state" % seed_value, state.rng.state, by_hand.state],
		])
		if error != "":
			return error
	return ""


## A new game with seed 8, played for 40 ticks. Returns [label, value] rows, or
## an empty list if an assignment was refused.
func _play_t8() -> Array:
	var state := GameState.new(_rng(8))
	var all_tasks := state.tasks.duplicate()
	for pair: Array in [["vex", "mining"], ["korrath", "patrol"], ["illyana", "nobles"]]:
		if not state.assign_subordinate_to_task(pair[0], pair[1]):
			return []
	var materials_after_tribute := []
	for tick in range(1, 41):
		state.advance_tick()
		if tick in [7, 37]:
			materials_after_tribute.append(state.resources.materials)
	var progress := []
	for task: SimTask in all_tasks:
		progress.append(task.progress)
	return [
		["day", state.day],
		["events_log", Array(state.events_log)],
		["resources", _amounts(state)],
		["days until due", state.tribute.days_until_due],
		["progress", progress],
		["completed_tasks", _task_ids(state.completed_tasks)],
		["rng.state", state.rng.state],
		["is_game_over", state.is_game_over()],
		["Materials after ticks 7 and 37", materials_after_tribute],
		["paid lines", _count_lines(state, "Imperial tribute of 30 Materials paid.")],
	]


func test_t8_same_seed_same_result() -> String:
	var first := _play_t8()
	var second := _play_t8()
	if first.is_empty() or second.is_empty():
		return "T8: a starting assignment was refused"
	var error := _expect_all([
		["T8 day", first[0][1], 41],
		["T8 is_game_over", first[7][1], false],
		["T8 Materials after ticks 7 and 37", first[8][1], [31, 47]],
		["T8 paid lines", first[9][1], 2],
	])
	if error != "":
		return error
	for i in first.size():
		error = _expect("T8 second run, %s" % first[i][0], second[i][1], first[i][1])
		if error != "":
			return error
	return ""


func test_t9_log_is_never_trimmed() -> String:
	var state := _state()
	state.add_task("watch", "Long Watch", LOGISTICS, 10, "", 1000)
	state.assign_subordinate_to_task("agent", "watch")
	state.rng.seed = 1
	for tick in range(1, 201):
		var before := state.events_log.duplicate()
		# So that no tribute is missed, whatever the seed.
		state.resources.materials = 1000
		state.advance_tick()
		if state.events_log.slice(0, before.size()) != before:
			return "T9 tick %d: earlier log lines changed" % tick
	if state.events_log.size() < 200:
		return "T9: expected at least 200 lines, got %d" % state.events_log.size()
	for line in state.events_log:
		if not line.begins_with("Day "):
			return "T9: line does not start with 'Day ': %s" % line
	return _expect_all([
		["T9 first line", state.events_log[0],
				"Day 2: Test Administrator made 1 progress on Long Watch"],
		["T9 day", state.day, 201],
		["T9 is_game_over", state.is_game_over(), false],
	])


func test_t10_no_scene() -> String:
	if (Engine.get_main_loop() as SceneTree).current_scene != null:
		return "T10: a scene is loaded, so this test shows nothing"
	var state := GameState.new(RandomNumberGenerator.new())
	state.advance_tick()
	return _expect("T10 day", state.day, 2)


# Parity with the prototype.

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
			+ "Record the parity tables again (hub/specs/daily-tick.md). Expected %s, got %s") % [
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
## `assignments` maps a tick to the [subordinate, task] pair assigned after it.
## The game must be over from tick `over_from` on, or never if that is 0.
func _check_ticks(label: String, state: GameState, task_ids: Array[String], states: Array, assignments: Dictionary, over_from: int = 0) -> String:
	# Completed tasks leave `tasks`, so keep hold of them from the start.
	var by_id := {}
	for task in state.tasks + state.completed_tasks:
		by_id[task.id] = task
	var columns: Array = ["day"] + Array(task_ids) + ["Materials", "Biologics", "Minerals", "days until due"]
	for tick in range(1, states.size() + 1):
		state.advance_tick()
		var actual := [state.day]
		for id in task_ids:
			actual.append(by_id[id].progress)
		actual.append_array(_amounts(state))
		actual.append(state.tribute.days_until_due)
		for i in columns.size():
			var error := _expect("%s tick %d, %s" % [label, tick, columns[i]], actual[i], states[tick - 1][i])
			if error != "":
				return error
		var over_error := _expect("%s tick %d, is_game_over" % [label, tick],
				state.is_game_over(), over_from > 0 and tick >= over_from)
		if over_error != "":
			return over_error
		if assignments.has(tick):
			var pair: Array = assignments[tick]
			if not state.assign_subordinate_to_task(pair[0], pair[1]):
				return "%s after tick %d: assigning %s to %s was refused" % [label, tick, pair[0], pair[1]]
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


func test_t11_parity_scenario_a() -> String:
	var by_hand := _rng(8)
	var error := _check_construction_draws("T11", by_hand, A_CONSTRUCTION_DRAWS)
	if error == "":
		error = _check_tick_draws("T11", by_hand, A_DRAWS)
	if error != "":
		return error

	var state := GameState.new(_rng(8))
	for pair: Array in [["vex", "mining"], ["korrath", "patrol"], ["illyana", "audit"]]:
		if not state.assign_subordinate_to_task(pair[0], pair[1]):
			return "T11 setup: assigning %s to %s was refused" % pair
	error = _check_ticks("T11", state, A_TASKS, A_STATES, {5: ["illyana", "nobles"]})
	if error != "":
		return error
	return _check_end("T11", state, A_LOG, ["mining", "audit", "patrol"], by_hand)


## The setup shared by scenarios B and C, or null if an assignment was refused.
func _scenario_b_state(materials: int) -> GameState:
	var state := GameState.new(RandomNumberGenerator.new())
	var one := Subordinate.new("one", "Agent One", _pool([10, 6]), _pool([6]), _pool([3]), "Rare spices")
	one.need_fulfilled = true
	var two := Subordinate.new("two", "Agent Two", _pool([3]), _pool([3, 10]), _pool([6]))
	state.subordinates = [one, two]
	state.tasks = []
	state.resources.materials = materials
	state.resources.biologics = 6
	state.resources.minerals = 0
	state.add_task("tally", "Tally", LOGISTICS, 10, "", 20)
	state.add_task("sweep", "Sweep", SECURITY, 60)
	state.add_task("survey", "Survey", LOGISTICS, 40)
	for pair: Array in [["two", "sweep"], ["one", "survey"]]:
		if not state.assign_subordinate_to_task(pair[0], pair[1]):
			return null
	state.rng.seed = 159
	return state


func test_t12_parity_scenario_b() -> String:
	var by_hand := _rng(159)
	var error := _check_tick_draws("T12", by_hand, B_DRAWS)
	if error != "":
		return error

	var state := _scenario_b_state(14)
	if state == null:
		return "T12 setup: an assignment was refused"
	error = _check_ticks("T12", state, B_TASKS, B_STATES, {}, 7)
	if error == "":
		error = _check_end("T12", state, B_LOG, ["survey"], by_hand)
	if error != "":
		return error

	# Ticks 8 to 17 change nothing, even with a new assignment after tick 8.
	var same_rows := []
	for i in 10:
		same_rows.append(B_STATES.back())
	error = _check_ticks("T12 after the failure,", state, B_TASKS, same_rows, {1: ["one", "tally"]}, 1)
	if error != "":
		return error
	return _check_end("T12 after ten more ticks,", state, B_LOG, ["survey"], by_hand)


func test_t13_parity_scenario_c() -> String:
	var by_hand := _rng(159)
	var error := _check_tick_draws("T13", by_hand, C_DRAWS)
	if error != "":
		return error

	var state := _scenario_b_state(17)
	if state == null:
		return "T13 setup: an assignment was refused"
	error = _check_ticks("T13", state, B_TASKS, C_STATES, {8: ["one", "tally"]})
	if error != "":
		return error
	return _check_end("T13", state, C_LOG, ["survey", "sweep"], by_hand)


# Game over.

## The setup of T3 with other Materials, after its one tick. Null if the
## assignment was refused.
func _push_state_after_tick(materials: int) -> GameState:
	var state := _state()
	state.resources.materials = materials
	state.tribute.days_until_due = 1
	state.add_task("push", "Last Push", LOGISTICS, 1)
	if not state.assign_subordinate_to_task("agent", "push"):
		return null
	state.rng.seed = 198
	state.advance_tick()
	return state


func test_t14_failing_tick() -> String:
	var work_lines := [
		"Day 2: Test Administrator made 4 progress on Last Push",
		"Day 2: Task 'Last Push' completed!",
	]
	# [materials, resources after, days until due, over, log, next draw]
	for case: Array in [
		[26, [29, 32, 21], 0, true, work_lines + [MISSED_DAY_2], 1],
		[27, [0, 32, 21], 30, false, work_lines + [
			"Day 2: Imperial tribute of 30 Materials paid.",
			"Day 2: Equipment malfunction - materials needed for repairs.",
		], 836],
	]:
		var label := "T14 Materials %d, " % case[0]
		var state := _push_state_after_tick(case[0])
		if state == null:
			return "T14: assigning agent to push was refused"
		# The draws of a failing tick. A paid one goes on to the event draws.
		var by_hand := _rng(198)
		by_hand.randi_range(1, 6)
		by_hand.randi_range(1, 3)
		by_hand.randi_range(1, 2)
		by_hand.randi_range(0, 2)
		if not case[3]:
			by_hand.randf()
			by_hand.randi_range(0, 4)
			by_hand.randi_range(3, 7)
		var error := _expect_all([
			[label + "day", state.day, 2],
			[label + "resources", _amounts(state), case[1]],
			[label + "days until due", state.tribute.days_until_due, case[2]],
			[label + "amount", state.tribute.amount, 30],
			[label + "failed", state.tribute.failed, case[3]],
			[label + "is_game_over", state.is_game_over(), case[3]],
			[label + "tasks", _task_ids(state.tasks), []],
			[label + "completed_tasks", _task_ids(state.completed_tasks), ["push"]],
			[label + "current_task", state.subordinates[0].current_task, ""],
			[label + "log", Array(state.events_log), case[4]],
			[label + "rng.state", state.rng.state, by_hand.state],
			[label + "next draw", state.rng.randi_range(1, 1000), case[5]],
		])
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
		["resources", _amounts(state)],
		["tasks", tasks],
		["completed_tasks", _task_ids(state.completed_tasks)],
		["subordinates", subordinates],
		["events_log", state.events_log.duplicate()],
		["rng.state", state.rng.state],
	]


func test_t15_nothing_changes_after_a_miss() -> String:
	var state := _push_state_after_tick(26)
	if state == null:
		return "T15: assigning agent to push was refused"
	state.add_task("later", "Later", LOGISTICS, 10)
	if not state.assign_subordinate_to_task("agent", "later"):
		return "T15: assigning agent to later was refused"
	var noted := _snapshot(state)
	for tick in range(1, 11):
		state.advance_tick()
		var now := _snapshot(state)
		for i in noted.size():
			var error := _expect("T15 extra tick %d, %s" % [tick, noted[i][0]], now[i][1], noted[i][1])
			if error != "":
				return error
	return _expect_all([
		["T15 day", state.day, 2],
		["T15 days until due", state.tribute.days_until_due, 0],
		["T15 resources", _amounts(state), [29, 32, 21]],
		["T15 progress of later", state.tasks[0].progress, 0],
		["T15 later is assigned to", state.tasks[0].assigned_subordinates, ["agent"]],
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
	var rng := _rng(8)
	var first := GameState.new(rng)
	first.resources.materials = 0
	first.tribute.days_until_due = 1
	first.advance_tick()
	var error := _expect("T17 first game is over", first.is_game_over(), true)
	if error != "":
		return error

	var second := GameState.new(rng)
	var tasks := []
	for task in second.tasks:
		tasks.append([task.id, task.progress, task.assigned_subordinates.duplicate()])
	error = _expect_all([
		["T17 day", second.day, 1],
		["T17 resources", _amounts(second), [50, 30, 20]],
		["T17 subordinates", _subordinate_ids(second), ["vex", "korrath", "illyana"]],
		["T17 tasks", tasks, [["mining", 0, []], ["patrol", 0, []], ["nobles", 0, []], ["audit", 0, []]]],
		["T17 completed_tasks", second.completed_tasks.size(), 0],
		["T17 events_log", second.events_log.size(), 0],
		["T17 days until due", second.tribute.days_until_due, 7],
		["T17 amount", second.tribute.amount, 30],
		["T17 is_game_over", second.is_game_over(), false],
	])
	if error != "":
		return error
	second.advance_tick()
	return _expect_all([
		["T17 second game's day after a tick", second.day, 2],
		["T17 second game's days until due after a tick", second.tribute.days_until_due, 6],
		["T17 first game's day", first.day, 2],
		["T17 first game is still over", first.is_game_over(), true],
	])
