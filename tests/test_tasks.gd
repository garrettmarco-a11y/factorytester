extends RefCounted
## The five prototype tests and T1 to T68 of hub/specs/tasks.md, apart from T22,
## which is checked by reading the code.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const LOGISTICS := Subordinate.GovernanceArea.LOGISTICS
const SECURITY := Subordinate.GovernanceArea.SECURITY
const INTELLIGENCE := Subordinate.GovernanceArea.INTELLIGENCE
const MATERIALS := ResourceStockpile.ResourceType.MATERIALS
const BIOLOGICS := ResourceStockpile.ResourceType.BIOLOGICS
const MINERALS := ResourceStockpile.ResourceType.MINERALS


func _pool(dice: Array[int]) -> DicePool:
	var pool := DicePool.new()
	pool.dice = dice
	return pool


## The spec's starting-list setup: places 0 quota, 1 harvest and 2 audit. The
## numbers are set here, so that tuning Balance breaks only T3. The generator is
## set to seed 1 afterwards.
func _starting_list_state() -> GameState:
	var state := GameState.new(RandomNumberGenerator.new())
	state.subordinates = [
		Subordinate.new("agent", "Test Administrator", _pool([6]), _pool([6]), _pool([6])),
	]
	for place in [0, 1]:
		state.tasks[place].required_progress = 15
		state.tasks[place].payout_amount = 12
	state.rng.seed = 1
	return state


## The spec's standard setup: the same with no tasks.
func _state() -> GameState:
	var state := _starting_list_state()
	state.tasks = []
	state.completed_tasks = []
	state.events_log = []
	return state


func _add_second(state: GameState) -> Subordinate:
	var second := Subordinate.new("second", "Second Administrator", _pool([10]), _pool([10]), _pool([10]))
	state.subordinates.append(second)
	return second


func _add_third(state: GameState) -> void:
	state.subordinates.append(
			Subordinate.new("third", "Third Administrator", _pool([3]), _pool([3]), _pool([3])))


## Assigns each subordinate in turn. Returns "" if all were accepted.
func _assign_all(state: GameState, subordinate_ids: Array, task_id: String) -> String:
	for id: String in subordinate_ids:
		if not state.assign_subordinate_to_task(id, task_id):
			return "assigning %s to %s was refused" % [id, task_id]
	return ""


## Checks that no subordinate has a task and that nobody is on this one.
func _expect_freed(label: String, state: GameState, task: SimTask) -> String:
	for subordinate in state.subordinates:
		var error := _expect("%s current_task of %s" % [label, subordinate.id], subordinate.current_task, "")
		if error != "":
			return error
	return _expect(label + " assigned_subordinates", task.assigned_subordinates, [])


func _ids(tasks: Array[SimTask]) -> Array:
	var ids := []
	for task in tasks:
		ids.append(task.id)
	return ids


func _task_lines(state: GameState) -> Array:
	var lines := []
	for line in state.events_log:
		if line.contains("progress on") or line.contains("completed!") or line.contains("paused because"):
			lines.append(line)
	return lines


func _amounts(state: GameState) -> Array:
	return [state.resources.materials, state.resources.biologics, state.resources.minerals]


## Everything an assignment could change.
func _snapshot(state: GameState) -> Array:
	var result := [state.day, state.rng.state, Array(state.events_log.duplicate()), _amounts(state)]
	for subordinate in state.subordinates:
		result.append([subordinate.id, subordinate.current_task, subordinate.injured_days])
	for list: Array[SimTask] in [state.tasks, state.completed_tasks]:
		result.append("list")
		for task in list:
			result.append([task.id, task.assigned_subordinates.duplicate(), task.progress])
	return result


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


# The five prototype tests.

func test_duration_task_completes_on_fifth_tick_and_releases_agent() -> String:
	var state := _state()
	var agent := state.subordinates[0]
	state.add_task("five", "Five Tick Test", INTELLIGENCE, 10, "", 5)
	# With seed 1 a threat would add a task to the list.
	state.rng.seed = 3
	var task := state.tasks[0]
	if not state.assign_subordinate_to_task("agent", "five"):
		return "assigning agent to five was refused"
	for tick in range(1, 5):
		state.advance_tick()
		var error := _expect("tick %d [completed, tasks, progress, current_task]" % tick,
				[_ids(state.completed_tasks), _ids(state.tasks), task.progress, agent.current_task],
				[[], ["five"], tick, "five"])
		if error != "":
			return error
	state.advance_tick()
	if state.completed_tasks.size() != 1:
		return "tick 5: expected one completed task, got %d" % state.completed_tasks.size()
	return _expect_all([
		["tick 5 completed name", state.completed_tasks[0].name, "Five Tick Test"],
		["tick 5 tasks", _ids(state.tasks), []],
		["tick 5 current_task", agent.current_task, ""],
		["tick 5 assigned_subordinates", state.completed_tasks[0].assigned_subordinates, []],
		["tick 5 has a completed line",
				state.events_log.any(func(line: String) -> bool: return line.contains("completed!")), true],
	])


func test_busy_agent_cannot_be_assigned_to_second_task() -> String:
	var state := _state()
	state.add_task("first", "First", LOGISTICS, 100)
	state.add_task("second_task", "Second", SECURITY, 100)
	return _expect_all([
		["first assignment", state.assign_subordinate_to_task("agent", "first"), true],
		["second assignment", state.assign_subordinate_to_task("agent", "second_task"), false],
		["current_task", state.subordinates[0].current_task, "first"],
	])


func test_task_cannot_be_assigned_to_two_agents() -> String:
	var state := _state()
	var second := _add_second(state)
	state.add_task("exclusive", "Exclusive Task", LOGISTICS, 100)
	return _expect_all([
		["agent", state.assign_subordinate_to_task("agent", "exclusive"), true],
		["second", state.assign_subordinate_to_task("second", "exclusive"), false],
		["second current_task", second.current_task, ""],
	])


func test_skill_task_uses_agent_domain_roll() -> String:
	var state := _state()
	state.subordinates[0].security = _pool([])
	state.subordinates[0].intelligence = _pool([])
	state.add_task("skill", "Skill Task", LOGISTICS, 100)
	state.rng.seed = 1
	if not state.assign_subordinate_to_task("agent", "skill"):
		return "assigning agent to skill was refused"
	state.advance_tick()
	return _expect("progress", state.tasks[0].progress, 4)


func test_missing_agent_pauses_task_without_crashing() -> String:
	var state := _state()
	state.add_task("orphan", "Orphaned Task", LOGISTICS, 100)
	state.tasks[0].assigned_subordinates = ["missing"]
	state.advance_tick()
	return _expect_all([
		["assigned_subordinates", state.tasks[0].assigned_subordinates, []],
		["has a paused line", state.events_log.any(func(line: String) -> bool:
			return line.contains("paused because its assigned subordinate is missing")), true],
	])


# The other tests in the spec.

func test_t1_defaults() -> String:
	var state := _state()
	state.add_task("t", "T", SECURITY)
	if state.tasks.size() != 1:
		return "T1: expected one task, got %d" % state.tasks.size()
	var task := state.tasks[0]
	state.add_task("r", "R", SECURITY, 12, "Text", -1, -1, 0, true)
	state.add_task("g", "G", INTELLIGENCE, 20, "Text", -1, -1, 0, false, SimTask.Grant.NOBLES_FAVOUR)
	return _expect_all([
		["T1 [id, name, area]", [task.id, task.name, task.area], ["t", "T", 1]],
		["T1 progress", task.progress, 0],
		["T1 required_progress", task.required_progress, 10],
		["T1 assigned_subordinates", task.assigned_subordinates, []],
		["T1 description", task.description, ""],
		["T1 duration_ticks", task.duration_ticks, -1],
		["T1 payout_type", task.payout_type, -1],
		["T1 payout_amount", task.payout_amount, 0],
		["T1 is_response", task.is_response, false],
		["T1 grant", task.grant, SimTask.Grant.NONE],
		["T1 is_response with nine arguments", state.tasks[1].is_response, true],
		["T1 grant with nine arguments", state.tasks[1].grant, SimTask.Grant.NONE],
		["T1 is_response with all ten arguments", state.tasks[2].is_response, false],
		["T1 grant with all ten arguments", state.tasks[2].grant, SimTask.Grant.NOBLES_FAVOUR],
		["T1 is_paying with all ten arguments", state.tasks[2].is_paying, false],
		["T1 events_log", state.events_log.size(), 0],
	])


func test_t2_duration_sets_the_requirement() -> String:
	var state := _state()
	state.add_task("d", "D", LOGISTICS, 99, "", 5)
	state.add_task("after", "After", LOGISTICS)
	state.add_task("paying", "Paying", LOGISTICS, 10, "", -1, BIOLOGICS, 7)
	return _expect_all([
		["T2 required_progress", state.tasks[0].required_progress, 5],
		["T2 duration_ticks", state.tasks[0].duration_ticks, 5],
		["T2 order", _ids(state.tasks), ["d", "after", "paying"]],
		["T2 payout_type", state.tasks[2].payout_type, BIOLOGICS],
		["T2 payout_amount", state.tasks[2].payout_amount, 7],
	])


func test_t3_starting_tasks() -> String:
	var state := GameState.new(RandomNumberGenerator.new())
	var actual := []
	for task in state.tasks:
		actual.append([task.id, task.name, task.area, task.required_progress, task.duration_ticks,
				task.payout_type, task.payout_amount, task.description, task.progress,
				task.assigned_subordinates.duplicate(), task.is_response, task.grant])
	return _expect_all([
		["T3 tasks", actual, [
			["quota", "Foundry Quota", 0, Balance.QUOTA_PROGRESS, -1, MATERIALS, Balance.QUOTA_PAYOUT,
					"Run the foundries to add Materials to the stockpile", 0, [], false, SimTask.Grant.NONE],
			["harvest", "Hydroponics Harvest", 0, Balance.HARVEST_PROGRESS, -1, BIOLOGICS, Balance.HARVEST_PAYOUT,
					"Bring in the hydroponics crop to add Biologics to the stockpile", 0, [], false, SimTask.Grant.NONE],
			["audit", "Test Action: Administrative Audit", 2, 5, 5, -1, 0,
					"Development test: completes after exactly five simulation ticks.", 0, [], false, SimTask.Grant.NONE],
		]],
		["T3 completed_tasks", state.completed_tasks.size(), 0],
		["T3 events_log", state.events_log.size(), 0],
	])


func test_t4_complete_and_percentage() -> String:
	var state := _state()
	state.add_task("t", "T", LOGISTICS)
	var task := state.tasks[0]
	# Progress, required, is_complete, completion_percentage.
	for row: Array in [
		[0, 15, false, 0.0],
		[3, 12, false, 25.0],
		[1, 3, false, 33.333],
		[9, 10, false, 90.0],
		[10, 10, true, 100.0],
		[12, 10, true, 100.0],
	]:
		task.progress = row[0]
		task.required_progress = row[1]
		var label := "T4 %d/%d" % [row[0], row[1]]
		if task.is_complete != row[2]:
			return "%s: expected is_complete %s" % [label, row[2]]
		if absf(task.completion_percentage - row[3]) > 0.001:
			return "%s: expected %f percent, got %f" % [label, row[3], task.completion_percentage]
	return ""


func test_t5_refusals() -> String:
	var state := _state()
	_add_second(state)
	state.add_task("a", "A", LOGISTICS, 100)
	state.add_task("b", "B", LOGISTICS, 100)
	if not state.assign_subordinate_to_task("agent", "a"):
		return "T5: assigning agent to a was refused"
	state.add_task("z", "Z", LOGISTICS, 0)
	var done := SimTask.new("done", "Done", LOGISTICS)
	done.progress = 10
	state.completed_tasks.append(done)
	var before := _snapshot(state)
	for row: Array in [
		["nobody", "b"],
		["", "b"],
		["second", "nothing"],
		["second", "response"],
		["agent", "response"],
		["second", "done"],
		["second", "z"],
		["agent", "b"],
		["second", "a"],
	]:
		var error := _expect_all([
			["T5 %s to %s" % row, state.assign_subordinate_to_task(row[0], row[1]), false],
			["T5 state after %s to %s" % row, _snapshot(state), before],
		])
		if error != "":
			return error
	return ""


func test_t6_repeating_an_assignment() -> String:
	for payout: int in [0, 12]:
		var state := _state()
		state.add_task("a", "A", LOGISTICS, 100, "", -1, MATERIALS if payout > 0 else -1, payout)
		state.tasks[0].progress = 7
		var label := "T6 paying %d, " % payout
		var error := _expect_all([
			[label + "first", state.assign_subordinate_to_task("agent", "a"), true],
			[label + "second", state.assign_subordinate_to_task("agent", "a"), true],
			[label + "progress", state.tasks[0].progress, 7],
			[label + "current_task", state.subordinates[0].current_task, "a"],
			[label + "assigned_subordinates", state.tasks[0].assigned_subordinates, ["agent"]],
			[label + "events_log", state.events_log.size(), 0],
		])
		if error != "":
			return error
	return ""


func test_t7_ids_not_names() -> String:
	var state := _state()
	state.add_task("x1", "Same Name", LOGISTICS, 100)
	state.add_task("x2", "Same Name", LOGISTICS, 100)
	return _expect_all([
		["T7 agent to x2", state.assign_subordinate_to_task("agent", "x2"), true],
		["T7 x1 assigned", state.tasks[0].assigned_subordinates, []],
		["T7 x2 assigned", state.tasks[1].assigned_subordinates, ["agent"]],
		["T7 agent to Same Name", state.assign_subordinate_to_task("agent", "Same Name"), false],
	])


## Task `over` (required 10) from the given progress, with one tick that rolls 4.
func _tick_over(progress: int) -> GameState:
	var state := _state()
	state.add_task("over", "Over", LOGISTICS, 10)
	state.tasks[0].progress = progress
	state.rng.seed = 1
	state.assign_subordinate_to_task("agent", "over")
	state.advance_tick()
	return state


func _check_over_completed(label: String, state: GameState) -> String:
	var error := _expect_all([
		[label + " completed_tasks", _ids(state.completed_tasks), ["over"]],
		[label + " tasks", _ids(state.tasks), []],
	])
	if error != "":
		return error
	return _expect_all([
		[label + " progress", state.completed_tasks[0].progress, 10],
		[label + " assigned_subordinates", state.completed_tasks[0].assigned_subordinates, []],
		[label + " current_task", state.subordinates[0].current_task, ""],
		[label + " task lines", _task_lines(state), [
			"Day 2: Test Administrator made 4 progress on Over",
			"Day 2: Task 'Over' completed!",
		]],
	])


func test_t8_overshoot() -> String:
	return _check_over_completed("T8", _tick_over(8))


func test_t9_exact_hit() -> String:
	return _check_over_completed("T9", _tick_over(6))


func test_t10_one_short() -> String:
	var state := _tick_over(5)
	if state.tasks.size() != 1:
		return "T10: expected one active task, got %d" % state.tasks.size()
	return _expect_all([
		["T10 progress", state.tasks[0].progress, 9],
		["T10 assigned_subordinates", state.tasks[0].assigned_subordinates, ["agent"]],
		["T10 current_task", state.subordinates[0].current_task, "over"],
		["T10 completed_tasks", _ids(state.completed_tasks), []],
		["T10 task lines", _task_lines(state), ["Day 2: Test Administrator made 4 progress on Over"]],
	])


func test_t11_duration_task_ignores_dice_and_makes_no_draws() -> String:
	var state := _state()
	state.subordinates[0].need_fulfilled = true
	state.add_task("d", "D", LOGISTICS, 10, "", 5)
	state.assign_subordinate_to_task("agent", "d")
	var idle := _state()
	state.advance_tick()
	idle.advance_tick()
	return _expect_all([
		["T11 progress", state.tasks[0].progress, 1],
		["T11 task lines", _task_lines(state), ["Day 2: Test Administrator made 1 progress on D"]],
		["T11 rng.state", state.rng.state, idle.rng.state],
	])


func test_t12_list_order_and_removal_after_the_loop() -> String:
	var state := _state()
	var second := _add_second(state)
	state.add_task("alpha", "Alpha", LOGISTICS, 5)
	state.add_task("beta", "Beta", SECURITY, 100)
	state.add_task("gamma", "Gamma", LOGISTICS, 100)
	state.add_task("delta", "Delta", INTELLIGENCE, 10, "", 3)
	state.assign_subordinate_to_task("second", "alpha")
	state.assign_subordinate_to_task("agent", "gamma")
	state.tasks[3].assigned_subordinates = ["missing"]
	state.rng.seed = 1
	state.advance_tick()
	var active := []
	for task in state.tasks:
		active.append([task.id, task.progress, task.assigned_subordinates.duplicate()])
	var error := _expect_all([
		["T12 first four lines", Array(state.events_log.slice(0, 4)), [
			"Day 2: Second Administrator made 8 progress on Alpha",
			"Day 2: Task 'Alpha' completed!",
			"Day 2: Test Administrator made 1 progress on Gamma",
			"Day 2: Task 'Delta' paused because its assigned subordinate is missing.",
		]],
		["T12 tasks", active, [["beta", 0, []], ["gamma", 1, ["agent"]], ["delta", 0, []]]],
		["T12 completed_tasks", _ids(state.completed_tasks), ["alpha"]],
	])
	if error != "":
		return error
	return _expect_all([
		["T12 Alpha progress", state.completed_tasks[0].progress, 5],
		["T12 second current_task", second.current_task, ""],
		["T12 agent current_task", state.subordinates[0].current_task, "gamma"],
	])


func test_t13_unassigned_task() -> String:
	var state := _state()
	state.add_task("u", "U", LOGISTICS, 100)
	state.tasks[0].progress = 3
	state.advance_tick()
	return _expect_all([
		["T13 progress", state.tasks[0].progress, 3],
		["T13 task lines", _task_lines(state), []],
	])


func test_t14_paused_then_taken_over() -> String:
	var state := _state()
	state.add_task("p", "Paused", LOGISTICS, 100)
	state.tasks[0].progress = 7
	state.tasks[0].assigned_subordinates = ["missing"]
	var idle := _state()
	state.advance_tick()
	idle.advance_tick()
	var error := _expect("T14 rng.state after the first tick", state.rng.state, idle.rng.state)
	if error != "":
		return error
	state.advance_tick()
	return _expect_all([
		["T14 progress", state.tasks[0].progress, 7],
		["T14 task lines", _task_lines(state),
				["Day 2: Task 'Paused' paused because its assigned subordinate is missing."]],
		["T14 agent to p", state.assign_subordinate_to_task("agent", "p"), true],
	])


func test_t15_two_completions_then_a_new_assignment() -> String:
	var state := _state()
	_add_second(state)
	state.add_task("one", "One", LOGISTICS, 10, "", 1)
	state.add_task("two", "Two", LOGISTICS, 10, "", 1)
	state.assign_subordinate_to_task("second", "one")
	state.assign_subordinate_to_task("agent", "two")
	state.advance_tick()
	var error := _expect_all([
		["T15 tasks", _ids(state.tasks), []],
		["T15 completed_tasks", _ids(state.completed_tasks), ["one", "two"]],
	])
	if error != "":
		return error
	state.add_task("next", "Next", LOGISTICS, 100)
	return _expect_all([
		["T15 agent to next", state.assign_subordinate_to_task("agent", "next"), true],
		["T15 second to one", state.assign_subordinate_to_task("second", "one"), false],
	])


func test_t16_no_effect_on_resources() -> String:
	var state := _state()
	state.add_task("d", "D", LOGISTICS, 10, "", 1)
	state.assign_subordinate_to_task("agent", "d")
	var idle := _state()
	state.advance_tick()
	idle.advance_tick()
	return _expect_all([
		["T16 completed_tasks", _ids(state.completed_tasks), ["d"]],
		["T16 resources", _amounts(state), _amounts(idle)],
	])


func test_t17_zero_required() -> String:
	var state := _state()
	state.add_task("z", "Z", LOGISTICS, 0)
	state.add_task("zd", "ZD", LOGISTICS, 10, "", 0)
	var error := _expect_all([
		["T17 z is_complete", state.tasks[0].is_complete, true],
		["T17 zd is_complete", state.tasks[1].is_complete, true],
		["T17 agent to z", state.assign_subordinate_to_task("agent", "z"), false],
		["T17 agent to zd", state.assign_subordinate_to_task("agent", "zd"), false],
	])
	if error != "":
		return error
	state.advance_tick()
	return _expect_all([
		["T17 tasks", _ids(state.tasks), []],
		["T17 completed_tasks", _ids(state.completed_tasks), []],
		["T17 task lines", _task_lines(state), []],
	])


func test_t18_percentage_at_zero_required() -> String:
	var state := _state()
	state.add_task("z", "Z", LOGISTICS, 0)
	return _expect("T18 percentage", state.tasks[0].completion_percentage, 100.0)


func test_t19_roll_of_zero() -> String:
	var state := _state()
	state.subordinates[0].logistics = _pool([])
	state.add_task("e", "Empty", LOGISTICS, 100)
	state.assign_subordinate_to_task("agent", "e")
	state.advance_tick()
	return _expect_all([
		["T19 progress", state.tasks[0].progress, 0],
		["T19 assigned_subordinates", state.tasks[0].assigned_subordinates, ["agent"]],
		["T19 current_task", state.subordinates[0].current_task, "e"],
		["T19 task lines", _task_lines(state), ["Day 2: Test Administrator made 0 progress on Empty"]],
	])


func test_t20_subordinate_who_comes_back() -> String:
	var state := _state()
	var agent := state.subordinates[0]
	state.add_task("a", "A", LOGISTICS, 100)
	state.add_task("b", "B", LOGISTICS, 100)
	state.assign_subordinate_to_task("agent", "a")
	state.subordinates.clear()
	state.advance_tick()
	state.subordinates.append(agent)
	return _expect_all([
		["T20 current_task", agent.current_task, "a"],
		["T20 assigned_subordinates", state.tasks[0].assigned_subordinates.duplicate(), []],
		["T20 agent to b", state.assign_subordinate_to_task("agent", "b"), false],
		["T20 agent to a", state.assign_subordinate_to_task("agent", "a"), true],
	])


func test_t21_out_of_step_fields() -> String:
	var state := _state()
	state.add_task("a", "A", LOGISTICS, 10, "", 5)
	state.tasks[0].assigned_subordinates = ["agent"]
	state.advance_tick()
	return _expect("T21 progress", state.tasks[0].progress, 1)


# Paying tasks and several workers.

const QUOTA_PAID_LINES := [
	"Day 2: Test Administrator made 4 progress on Foundry Quota",
	"Day 2: Task 'Foundry Quota' completed! +12 Materials.",
]


## The starting list after one tick with agent on quota, from this progress.
func _tick_quota(progress: int) -> GameState:
	var state := _starting_list_state()
	state.tasks[0].progress = progress
	state.assign_subordinate_to_task("agent", "quota")
	state.advance_tick()
	return state


func _check_quota_paid(label: String, state: GameState) -> String:
	var error := _expect_all([
		[label + " task lines", _task_lines(state), QUOTA_PAID_LINES],
		[label + " Materials", state.resources.materials, 63],
		[label + " tasks", _ids(state.tasks), ["quota", "harvest", "audit"]],
		[label + " progress", state.tasks[0].progress, 0],
		[label + " completed_tasks", _ids(state.completed_tasks), []],
	])
	if error != "":
		return error
	return _expect_freed(label, state, state.tasks[0])


func test_t23_foundry_quota_pays() -> String:
	return _check_quota_paid("T23", _tick_quota(11))


func test_t24_hydroponics_harvest_pays() -> String:
	var state := _starting_list_state()
	var unpaid := _starting_list_state()
	unpaid.tasks[1].payout_amount = 0
	for each: GameState in [state, unpaid]:
		each.tasks[1].progress = 11
		var refused := _assign_all(each, ["agent"], "harvest")
		if refused != "":
			return "T24: " + refused
		each.advance_tick()
	var error := _expect_all([
		["T24 task lines", _task_lines(state), [
			"Day 2: Test Administrator made 4 progress on Hydroponics Harvest",
			"Day 2: Task 'Hydroponics Harvest' completed! +12 Biologics.",
		]],
		["T24 Biologics", state.resources.biologics, unpaid.resources.biologics + 12],
		["T24 Materials", [state.resources.materials, unpaid.resources.materials], [51, 51]],
		["T24 Minerals", [state.resources.minerals, unpaid.resources.minerals], [21, 21]],
		["T24 rng.state", state.rng.state, unpaid.rng.state],
		["T24 tasks", _ids(state.tasks), ["quota", "harvest", "audit"]],
		["T24 progress", state.tasks[1].progress, 0],
		["T24 completed_tasks", _ids(state.completed_tasks), []],
	])
	if error != "":
		return error
	return _expect_freed("T24", state, state.tasks[1])


func test_t25_one_short_of_a_payout() -> String:
	var state := _tick_quota(10)
	return _expect_all([
		["T25 progress", state.tasks[0].progress, 14],
		["T25 assigned_subordinates", state.tasks[0].assigned_subordinates, ["agent"]],
		["T25 current_task", state.subordinates[0].current_task, "quota"],
		["T25 Materials", state.resources.materials, 51],
		["T25 task lines", _task_lines(state), QUOTA_PAID_LINES.slice(0, 1)],
	])


func test_t26_progress_above_the_requirement() -> String:
	return _check_quota_paid("T26", _tick_quota(14))


func test_t27_the_same_task_again() -> String:
	var state := _tick_quota(11)
	var error := _check_quota_paid("T27", state)
	if error == "":
		error = _assign_all(state, ["agent"], "quota")
	if error != "":
		return error
	state.rng.seed = 4
	var lines := QUOTA_PAID_LINES.duplicate()
	# Day, roll, progress, Materials.
	for row: Array in [[3, 4, 4, 64], [4, 6, 10, 65], [5, 3, 13, 68], [6, 5, 0, 81]]:
		state.advance_tick()
		lines.append("Day %d: Test Administrator made %d progress on Foundry Quota" % [row[0], row[1]])
		if row[0] == 6:
			lines.append("Day 6: Task 'Foundry Quota' completed! +12 Materials.")
		error = _expect_all([
			["T27 day", state.day, row[0]],
			["T27 day %d task lines" % row[0], _task_lines(state), lines],
			["T27 day %d progress" % row[0], state.tasks[0].progress, row[2]],
			["T27 day %d Materials" % row[0], state.resources.materials, row[3]],
		])
		if error != "":
			return error
	error = _expect_freed("T27", state, state.tasks[0])
	if error != "":
		return error
	state.advance_tick()
	return _expect_all([
		["T27 completed_tasks", _ids(state.completed_tasks), []],
		["T27 progress with nobody assigned", state.tasks[0].progress, 0],
		["T27 task lines with nobody assigned", _task_lines(state), lines],
		["T27 Next", _next(state), 126],
	])


func test_t28_two_workers_in_the_order_assigned() -> String:
	# Order assigned, task lines, progress.
	for row: Array in [
		[["agent", "second"], [
			"Day 2: Test Administrator made 4 progress on Foundry Quota",
			"Day 2: Second Administrator made 9 progress on Foundry Quota",
		], 13],
		[["second", "agent"], [
			"Day 2: Second Administrator made 8 progress on Foundry Quota",
			"Day 2: Test Administrator made 1 progress on Foundry Quota",
		], 9],
	]:
		var state := _starting_list_state()
		var second := _add_second(state)
		var label := "T28 %s" % [row[0]]
		var error := _assign_all(state, row[0], "quota")
		if error == "":
			error = _expect(label + " assigned", state.tasks[0].assigned_subordinates, row[0])
		if error != "":
			return error
		state.advance_tick()
		error = _expect_all([
			[label + " assigned after the tick", state.tasks[0].assigned_subordinates, row[0]],
			[label + " task lines", _task_lines(state), row[1]],
			[label + " progress", state.tasks[0].progress, row[2]],
			[label + " current tasks", [state.subordinates[0].current_task, second.current_task],
					["quota", "quota"]],
		])
		if error != "":
			return error
	return ""


func test_t29_three_workers_over_two_days() -> String:
	var state := _starting_list_state()
	_add_second(state)
	_add_third(state)
	var workers := ["third", "agent", "second"]
	var harvest := state.tasks[1]
	var error := _assign_all(state, workers, "harvest")
	if error != "":
		return "T29: " + error
	state.advance_tick()
	error = _expect_all([
		["T29 progress after one tick", harvest.progress, 12],
		["T29 assigned after one tick", harvest.assigned_subordinates, workers],
	])
	if error != "":
		return error
	state.advance_tick()
	error = _expect_all([
		["T29 task lines", _task_lines(state), [
			"Day 2: Third Administrator made 1 progress on Hydroponics Harvest",
			"Day 2: Test Administrator made 1 progress on Hydroponics Harvest",
			"Day 2: Second Administrator made 10 progress on Hydroponics Harvest",
			"Day 3: Third Administrator made 2 progress on Hydroponics Harvest",
			"Day 3: Test Administrator made 5 progress on Hydroponics Harvest",
			"Day 3: Task 'Hydroponics Harvest' completed! +12 Biologics.",
		]],
		["T29 progress", harvest.progress, 0],
	])
	if error != "":
		return error
	error = _expect_freed("T29", state, harvest)
	if error != "":
		return error
	return _expect("T29 Next", _next(state), 54)


func test_t30_no_draw_for_a_worker_still_to_come() -> String:
	var rng_states := []
	for workers: Array in [["agent", "second"], ["agent"]]:
		var state := _starting_list_state()
		_add_second(state)
		state.tasks[0].progress = 11
		var error := _assign_all(state, workers, "quota")
		if error == "":
			state.advance_tick()
			error = _check_quota_paid("T30 %s" % [workers], state)
		if error != "":
			return error
		rng_states.append(state.rng.state)
	return _expect("T30 rng.state", rng_states[0], rng_states[1])


func test_t31_the_middle_worker_finishes() -> String:
	var state := _starting_list_state()
	_add_second(state)
	_add_third(state)
	state.tasks[0].progress = 5
	var error := _assign_all(state, ["agent", "second", "third"], "quota")
	if error != "":
		return "T31: " + error
	state.advance_tick()
	error = _expect_all([
		["T31 task lines", _task_lines(state), [
			"Day 2: Test Administrator made 4 progress on Foundry Quota",
			"Day 2: Second Administrator made 9 progress on Foundry Quota",
			"Day 2: Task 'Foundry Quota' completed! +12 Materials.",
		]],
		["T31 Materials", state.resources.materials, 64],
		["T31 progress", state.tasks[0].progress, 0],
	])
	if error != "":
		return error
	return _expect_freed("T31", state, state.tasks[0])


func test_t32_audit_takes_one_and_busy_is_refused() -> String:
	var state := _starting_list_state()
	_add_second(state)
	for row: Array in [
		["agent", "audit", true],
		["second", "audit", false],
		["agent", "quota", false],
		["second", "quota", true],
		["second", "harvest", false],
	]:
		var before := _snapshot(state)
		var label := "T32 %s to %s" % [row[0], row[1]]
		var error := _expect(label, state.assign_subordinate_to_task(row[0], row[1]), row[2])
		if error == "" and not row[2]:
			error = _expect(label + ", state", _snapshot(state), before)
		if error != "":
			return error
	return _expect_all([
		["T32 quota", state.tasks[0].assigned_subordinates, ["second"]],
		["T32 harvest", state.tasks[1].assigned_subordinates, []],
		["T32 audit", state.tasks[2].assigned_subordinates, ["agent"]],
	])


func test_t33_one_of_several_is_missing() -> String:
	var rng_states := []
	for workers: Array in [["agent", "missing", "second"], ["missing", "agent", "second"], ["agent", "second"]]:
		var state := _starting_list_state()
		_add_second(state)
		for subordinate in state.subordinates:
			subordinate.current_task = "quota"
		state.tasks[0].assigned_subordinates.assign(workers)
		state.advance_tick()
		var label := "T33 %s" % [workers]
		var error := _expect_all([
			[label + " assigned", state.tasks[0].assigned_subordinates, ["agent", "second"]],
			[label + " progress", state.tasks[0].progress, 13],
			[label + " task lines", _task_lines(state), [
				"Day 2: Test Administrator made 4 progress on Foundry Quota",
				"Day 2: Second Administrator made 9 progress on Foundry Quota",
			]],
		])
		if error != "":
			return error
		rng_states.append(state.rng.state)
	return _expect("T33 rng.state", rng_states.slice(0, 2), [rng_states[2], rng_states[2]])


func test_t34_all_of_several_are_missing() -> String:
	var state := _starting_list_state()
	state.tasks[0].progress = 7
	state.tasks[0].assigned_subordinates = ["missing", "gone"]
	state.advance_tick()
	var error := _expect("T34 Materials", state.resources.materials, 51)
	if error != "":
		return error
	state.advance_tick()
	return _expect_all([
		["T34 progress", state.tasks[0].progress, 7],
		["T34 assigned_subordinates", state.tasks[0].assigned_subordinates, []],
		["T34 task lines", _task_lines(state),
				["Day 2: Task 'Foundry Quota' paused because its assigned subordinate is missing."]],
	])


func test_t35_the_audit_finishes_as_before() -> String:
	var state := _starting_list_state()
	var idle := _starting_list_state()
	# With seed 1 a threat would add a task to the list.
	for each: GameState in [state, idle]:
		each.rng.seed = 3
	var error := _assign_all(state, ["agent"], "audit")
	if error != "":
		return "T35: " + error
	var lines := []
	for tick in 5:
		state.advance_tick()
		idle.advance_tick()
		lines.append("Day %d: Test Administrator made 1 progress on Test Action: Administrative Audit" % (tick + 2))
	lines.append("Day 6: Task 'Test Action: Administrative Audit' completed!")
	error = _expect_all([
		["T35 task lines", _task_lines(state), lines],
		["T35 tasks", _ids(state.tasks), ["quota", "harvest"]],
		["T35 completed_tasks", _ids(state.completed_tasks), ["audit"]],
		["T35 resources", _amounts(state), _amounts(idle)],
		["T35 rng.state", state.rng.state, idle.rng.state],
	])
	if error != "":
		return error
	error = _expect_freed("T35", state, state.completed_tasks[0])
	if error != "":
		return error
	return _expect_all([
		["T35 progress", state.completed_tasks[0].progress, 5],
		["T35 agent to audit again", state.assign_subordinate_to_task("agent", "audit"), false],
	])


func test_t36_two_payouts_in_one_day() -> String:
	var state := _starting_list_state()
	_add_second(state)
	state.tasks[0].progress = 11
	state.tasks[1].progress = 14
	var error := _assign_all(state, ["second"], "harvest")
	if error == "":
		error = _assign_all(state, ["agent"], "quota")
	if error != "":
		return "T36: " + error
	state.advance_tick()
	error = _expect_all([
		["T36 task lines", _task_lines(state), QUOTA_PAID_LINES + [
			"Day 2: Second Administrator made 9 progress on Hydroponics Harvest",
			"Day 2: Task 'Hydroponics Harvest' completed! +12 Biologics.",
		]],
		["T36 Materials", state.resources.materials, 64],
		["T36 tasks", _ids(state.tasks), ["quota", "harvest", "audit"]],
		["T36 progress", [state.tasks[0].progress, state.tasks[1].progress], [0, 0]],
		["T36 harvest workers", state.tasks[1].assigned_subordinates, []],
	])
	if error != "":
		return error
	return _expect_freed("T36", state, state.tasks[0])


func test_t37_a_paying_duration_task() -> String:
	var state := _state()
	var idle := _state()
	_add_second(state)
	state.add_task("d", "D", LOGISTICS, 10, "", 3, MINERALS, 7)
	var error := _assign_all(state, ["agent", "second"], "d")
	if error != "":
		return "T37: " + error
	state.advance_tick()
	idle.advance_tick()
	error = _expect("T37 progress after one tick", state.tasks[0].progress, 2)
	if error != "":
		return error
	state.advance_tick()
	idle.advance_tick()
	error = _expect_all([
		["T37 task lines", _task_lines(state), [
			"Day 2: Test Administrator made 1 progress on D",
			"Day 2: Second Administrator made 1 progress on D",
			"Day 3: Test Administrator made 1 progress on D",
			"Day 3: Task 'D' completed! +7 Minerals.",
		]],
		["T37 progress", state.tasks[0].progress, 0],
		["T37 Minerals", state.resources.minerals, idle.resources.minerals + 7],
		["T37 rng.state", state.rng.state, idle.rng.state],
	])
	if error != "":
		return error
	return _expect_freed("T37", state, state.tasks[0])


func test_t38_a_paying_task_with_zero_required() -> String:
	var state := _state()
	state.add_task("zp", "ZP", LOGISTICS, 0, "", -1, MATERIALS, 12)
	var error := _expect("T38 agent to zp", state.assign_subordinate_to_task("agent", "zp"), false)
	if error != "":
		return error
	state.advance_tick()
	return _expect_all([
		["T38 tasks", _ids(state.tasks), []],
		["T38 completed_tasks", _ids(state.completed_tasks), []],
		["T38 task lines", _task_lines(state), []],
		["T38 Materials", state.resources.materials, 51],
	])


# The response task, moving and the freeze.

## The first two steps of the spec's "Response setup": the starting list, the
## second and third subordinates, and the threat that forms with this seed. Its
## task is in place 3. It is day 2, so the next tick is day 3.
func _formed_state(threat_seed: int) -> GameState:
	var state := _starting_list_state()
	_add_second(state)
	_add_third(state)
	state.rng.seed = threat_seed
	state.advance_tick()
	return state


## The whole "Response setup", by default with a small gang raid.
func _response_state(threat_seed: int = 63) -> GameState:
	var state := _formed_state(threat_seed)
	state.resources.materials = 100
	state.resources.biologics = 100
	state.resources.minerals = 20
	state.tribute.days_until_due = 100
	state.events_log.clear()
	state.rng.seed = 1
	return state


## The spec's "Next". It moves the generator, so take it last.
func _next(state: GameState) -> int:
	return state.rng.randi_range(1, 1000)


## The progress and the workers of each task, by place.
func _work(state: GameState) -> Array:
	var work := []
	for task in state.tasks:
		work.append([task.progress, Array(task.assigned_subordinates.duplicate())])
	return work


func _current_tasks(state: GameState) -> Array:
	return state.subordinates.map(func(each: Subordinate) -> String: return each.current_task)


func test_t39_the_response_task() -> String:
	var gang := ["Stop the Gang Raid",
			"Hunt down the underhive gang before it raids the Biologics stores"]
	var bandits := ["Stop the Bandit Raid",
			"Drive off the outland bandits before they raid the Materials stores"]
	var riot := ["Put Down the Riot", "Restore order in the streets"]
	# Seed, kind, whether it is large, name and description.
	for row: Array in [
		[63, Threat.Kind.GANG_RAID, false, gang],
		[24, Threat.Kind.GANG_RAID, true, gang],
		[85, Threat.Kind.BANDIT_RAID, false, bandits],
		[2, Threat.Kind.BANDIT_RAID, true, bandits],
		[18, Threat.Kind.RIOT, false, riot],
		[480, Threat.Kind.RIOT, true, riot],
	]:
		var label := "T39 seed %d" % row[0]
		var state := _formed_state(row[0])
		if state.threat == null:
			return label + ": no threat formed"
		var error := _expect_all([
			[label + " [kind, is_large]", [state.threat.kind, state.threat.is_large], [row[1], row[2]]],
			[label + " tasks", _ids(state.tasks), ["quota", "harvest", "audit", "response", "informants"]],
			[label + " is_response", state.tasks.map(func(each: SimTask) -> bool: return each.is_response),
					[false, false, false, true, false]],
			[label + " completed_tasks", _ids(state.completed_tasks), []],
		])
		if error != "":
			return error
		var task := state.tasks[3]
		error = _expect_all([
			[label + " name", task.name, row[3][0]],
			[label + " description", task.description, row[3][1]],
			[label + " area", task.area, SECURITY],
			[label + " required_progress", task.required_progress,
					Balance.RESPONSE_PROGRESS_LARGE if row[2] else Balance.RESPONSE_PROGRESS_SMALL],
			[label + " progress", task.progress, 0],
			[label + " assigned_subordinates", task.assigned_subordinates, []],
			[label + " duration_ticks", task.duration_ticks, -1],
			[label + " payout_type", task.payout_type, -1],
			[label + " payout_amount", task.payout_amount, 0],
		])
		if error != "":
			return error
	return ""


func test_t40_one_two_and_three_workers() -> String:
	# The seed of a small or a large gang raid, what it requires, workers, whole
	# log, progress, Next, whether the agent has only Security dice.
	for row: Array in [
		[63, 12, ["agent"], ["Day 3: Test Administrator made 4 progress on Stop the Gang Raid"], 4, 926, false],
		[63, 12, ["agent"], ["Day 3: Test Administrator made 4 progress on Stop the Gang Raid"], 4, 926, true],
		[63, 12, ["second", "agent"], [
			"Day 3: Second Administrator made 8 progress on Stop the Gang Raid",
			"Day 3: Test Administrator made 1 progress on Stop the Gang Raid",
		], 9, 130, false],
		[24, 24, ["third", "agent", "second"], [
			"Day 3: Third Administrator made 1 progress on Stop the Gang Raid",
			"Day 3: Test Administrator made 1 progress on Stop the Gang Raid",
			"Day 3: Second Administrator made 10 progress on Stop the Gang Raid",
		], 12, 52, false],
	]:
		var state := _response_state(row[0])
		if row[6]:
			state.subordinates[0].logistics = _pool([])
			state.subordinates[0].intelligence = _pool([])
		var label := "T40 %s of %d, only Security %s" % [row[2], row[1], row[6]]
		var error := _assign_all(state, row[2], "response")
		if error != "":
			return "%s: %s" % [label, error]
		state.advance_tick()
		error = _expect_all([
			[label + " required", state.tasks[3].required_progress, row[1]],
			[label + " log", Array(state.events_log), row[3]],
			[label + " tasks", _ids(state.tasks), ["quota", "harvest", "audit", "response", "informants"]],
			[label + " work", _work(state), [[0, []], [0, []], [0, []], [row[4], row[2]], [0, []]]],
			[label + " Next", _next(state), row[5]],
		])
		if error != "":
			return error
		for subordinate in state.subordinates:
			error = _expect("%s current_task of %s" % [label, subordinate.id], subordinate.current_task,
					"response" if subordinate.id in row[2] else "")
			if error != "":
				return error
	return ""


func test_t41_finished_with_nobody_or_somebody_still_to_come() -> String:
	var end := [
		"Day 3: Task 'Stop the Gang Raid' completed!",
		"Day 3: The small underhive gang raid was averted.",
		"Day 3: NEW TASK: Court the Garrison is now available.",
	]
	var one_roll := ["Day 3: Test Administrator made 4 progress on Stop the Gang Raid"] + end
	# Progress at the start, workers, whole log, resources, Next.
	for row: Array in [
		[8, ["agent"], one_roll, [101, 98, 21], 52],
		[8, ["agent", "second"], one_roll, [101, 98, 21], 52],
		[10, ["agent", "second"], one_roll, [101, 98, 21], 52],
		[0, ["third", "agent", "second"], [
			"Day 3: Third Administrator made 1 progress on Stop the Gang Raid",
			"Day 3: Test Administrator made 1 progress on Stop the Gang Raid",
			"Day 3: Second Administrator made 10 progress on Stop the Gang Raid",
		] + end, [102, 98, 22], 586],
	]:
		var state := _response_state()
		var response := state.tasks[3]
		response.progress = row[0]
		var label := "T41 from %d with %s" % [row[0], row[1]]
		var error := _assign_all(state, row[1], "response")
		if error != "":
			return "%s: %s" % [label, error]
		state.advance_tick()
		error = _expect_all([
			[label + " log", Array(state.events_log), row[2]],
			[label + " tasks", _ids(state.tasks), ["quota", "harvest", "audit", "informants", "garrison"]],
			[label + " completed_tasks", _ids(state.completed_tasks), []],
			[label + " threat is null", state.threat == null, true],
			[label + " resources", _amounts(state), row[3]],
		])
		if error == "":
			error = _expect_freed(label, state, response)
		if error == "":
			error = _expect_all([
				[label + " agent to response", state.assign_subordinate_to_task("agent", "response"), false],
				[label + " agent to quota", state.assign_subordinate_to_task("agent", "quota"), true],
				[label + " Next", _next(state), row[4]],
			])
		if error != "":
			return error
	return ""


func test_t42_a_riot_is_put_down() -> String:
	var state := _response_state(18)
	state.threat.days_left = 0
	state.threat.riot_days = 2
	var response := state.tasks[3]
	response.progress = 8
	var error := _assign_all(state, ["agent", "second"], "response")
	if error != "":
		return "T42: " + error
	state.advance_tick()
	error = _expect_all([
		["T42 log", Array(state.events_log), [
			"Day 3: Test Administrator made 4 progress on Put Down the Riot",
			"Day 3: Task 'Put Down the Riot' completed!",
			"Day 3: The small riot was put down after 2 days.",
			"Day 3: NEW TASK: Court the Garrison is now available.",
		]],
		["T42 tasks", _ids(state.tasks), ["quota", "harvest", "audit", "informants", "garrison"]],
		["T42 completed_tasks", _ids(state.completed_tasks), []],
		["T42 threat is null", state.threat == null, true],
	])
	if error == "":
		error = _expect_freed("T42", state, response)
	if error != "":
		return error
	return _expect_all([
		["T42 agent to response", state.assign_subordinate_to_task("agent", "response"), false],
		["T42 agent to quota", state.assign_subordinate_to_task("agent", "quota"), true],
		["T42 Next", _next(state), 52],
	])


func test_t43_moved_from_a_shared_paying_task() -> String:
	var state := _response_state()
	state.tasks[0].progress = 7
	var error := _assign_all(state, ["agent", "second"], "quota")
	if error != "":
		return "T43: " + error
	var rng_state := state.rng.state
	error = _expect_all([
		["T43 agent to response", state.assign_subordinate_to_task("agent", "response"), true],
		["T43 work", _work(state), [[7, ["second"]], [0, []], [0, []], [0, ["agent"]], [0, []]]],
		["T43 current tasks", _current_tasks(state), ["response", "quota", ""]],
		["T43 log", Array(state.events_log), []],
		["T43 rng.state", state.rng.state, rng_state],
	])
	if error != "":
		return error
	state.advance_tick()
	return _expect_all([
		["T43 log after the tick", Array(state.events_log), [
			"Day 3: Second Administrator made 8 progress on Foundry Quota",
			"Day 3: Task 'Foundry Quota' completed! +12 Materials.",
			"Day 3: Test Administrator made 1 progress on Stop the Gang Raid",
		]],
		["T43 Materials", state.resources.materials, 114],
		["T43 work after the tick", _work(state), [[0, []], [0, []], [0, []], [1, ["agent"]], [0, []]]],
		["T43 current tasks after the tick", _current_tasks(state), ["response", "", ""]],
		["T43 Next", _next(state), 130],
	])


func test_t44_moved_from_a_paying_task_held_alone() -> String:
	var state := _response_state()
	state.tasks[0].progress = 7
	var error := _expect_all([
		["T44 agent to quota", state.assign_subordinate_to_task("agent", "quota"), true],
		["T44 agent to response", state.assign_subordinate_to_task("agent", "response"), true],
		["T44 work", _work(state), [[7, []], [0, []], [0, []], [0, ["agent"]], [0, []]]],
	])
	if error != "":
		return error
	state.advance_tick()
	return _expect_all([
		["T44 log", Array(state.events_log), ["Day 3: Test Administrator made 4 progress on Stop the Gang Raid"]],
		["T44 work after the tick", _work(state), [[7, []], [0, []], [0, []], [4, ["agent"]], [0, []]]],
		["T44 Next", _next(state), 926],
	])


func test_t45_moved_from_the_audit() -> String:
	var state := _response_state()
	state.tasks[2].progress = 3
	var error := _expect_all([
		["T45 agent to audit", state.assign_subordinate_to_task("agent", "audit"), true],
		["T45 agent to response", state.assign_subordinate_to_task("agent", "response"), true],
		["T45 work", _work(state), [[0, []], [0, []], [3, []], [0, ["agent"]], [0, []]]],
		["T45 second to audit", state.assign_subordinate_to_task("second", "audit"), true],
	])
	if error != "":
		return error
	state.advance_tick()
	return _expect_all([
		["T45 log", Array(state.events_log), [
			"Day 3: Second Administrator made 1 progress on Test Action: Administrative Audit",
			"Day 3: Test Administrator made 4 progress on Stop the Gang Raid",
		]],
		["T45 work after the tick", _work(state), [[0, []], [0, []], [4, ["second"]], [4, ["agent"]], [0, []]]],
		["T45 Next", _next(state), 926],
	])


func test_t46_no_way_back() -> String:
	var state := _response_state()
	var error := _assign_all(state, ["agent"], "response")
	if error != "":
		return "T46: " + error
	var before := _snapshot(state)
	for task_id: String in ["quota", "harvest", "audit"]:
		error = _expect_all([
			["T46 agent to " + task_id, state.assign_subordinate_to_task("agent", task_id), false],
			["T46 state after " + task_id, _snapshot(state), before],
		])
		if error != "":
			return error
	return _expect("T46 response", state.tasks[3].assigned_subordinates, ["agent"])


func test_t47_repeating_an_assignment_to_the_response_task() -> String:
	var state := _response_state()
	var error := _assign_all(state, ["second"], "quota")
	if error == "":
		error = _assign_all(state, ["agent", "second", "agent"], "response")
	if error != "":
		return "T47: " + error
	var before := _snapshot(state)
	return _expect_all([
		["T47 work", _work(state), [[0, []], [0, []], [0, []], [0, ["agent", "second"]], [0, []]]],
		["T47 current tasks", _current_tasks(state), ["response", "response", ""]],
		["T47 agent once more", state.assign_subordinate_to_task("agent", "response"), true],
		["T47 state after agent once more", _snapshot(state), before],
		["T47 second once more", state.assign_subordinate_to_task("second", "response"), true],
		["T47 state after second once more", _snapshot(state), before],
	])


func test_t48_an_injured_subordinate() -> String:
	var state := _response_state()
	var agent := state.subordinates[0]
	for days: int in [1, 3]:
		agent.injured_days = days
		var before := _snapshot(state)
		for task_id: String in ["quota", "audit", "response"]:
			var label := "T48 injured_days %d, agent to %s" % [days, task_id]
			var error := _expect_all([
				[label, state.assign_subordinate_to_task("agent", task_id), false],
				[label + ", state after", _snapshot(state), before],
			])
			if error != "":
				return error
	agent.injured_days = 1
	state.advance_tick()
	return _expect_all([
		["T48 injured_days after the tick", agent.injured_days, 0],
		["T48 agent to response after the tick", state.assign_subordinate_to_task("agent", "response"), true],
		["T48 response", state.tasks[3].assigned_subordinates, ["agent"]],
	])


func test_t49_a_frozen_day_and_the_day_after() -> String:
	var states: Array[GameState] = [_response_state(), _response_state()]
	var error := _assign_all(states[0], ["agent"], "quota")
	for i in 2:
		var state := states[i]
		state.frozen_days = 1
		state.tasks[0].progress = 7
		state.tasks[1].progress = 3
		if error == "":
			error = _assign_all(state, ["second"], "audit")
		if error == "":
			error = _assign_all(state, ["third"], "response")
		if error != "":
			return "T49: " + error
		state.advance_tick()
		var label := "T49 state %d" % i
		error = _expect_all([
			[label + " log", Array(state.events_log), [
				"Day 3: Second Administrator made 1 progress on Test Action: Administrative Audit",
				"Day 3: Third Administrator made 1 progress on Stop the Gang Raid",
			]],
			[label + " work", _work(state),
					[[7, ["agent"] if i == 0 else []], [3, []], [1, ["second"]], [1, ["third"]], [0, []]]],
			[label + " frozen_days", state.frozen_days, 0],
			[label + " resources", _amounts(state), [101, 98, 21]],
		])
		if error != "":
			return error
	error = _expect_all([
		["T49 current_task of agent", states[0].subordinates[0].current_task, "quota"],
		["T49 rng.state", states[0].rng.state, states[1].rng.state],
	])
	if error != "":
		return error
	states[0].advance_tick()
	return _expect_all([
		["T49 log of the day after", Array(states[0].events_log.slice(2)), [
			"Day 4: Test Administrator made 2 progress on Foundry Quota",
			"Day 4: Second Administrator made 1 progress on Test Action: Administrative Audit",
			"Day 4: Third Administrator made 3 progress on Stop the Gang Raid",
		]],
		["T49 work of the day after", _work(states[0]),
				[[9, ["agent"]], [3, []], [2, ["second"]], [4, ["third"]], [0, []]]],
		["T49 Next", _next(states[0]), 912],
	])


func test_t50_two_frozen_days() -> String:
	var state := _response_state()
	state.frozen_days = 2
	state.tasks[0].progress = 7
	var error := _assign_all(state, ["agent"], "quota")
	if error != "":
		return "T50: " + error
	# Day, frozen_days, progress.
	for row: Array in [[3, 1, 7], [4, 0, 7], [5, 0, 9]]:
		state.advance_tick()
		error = _expect("T50 [day, frozen_days, progress]",
				[state.day, state.frozen_days, state.tasks[0].progress], row)
		if error != "":
			return error
	return _expect("T50 task lines", _task_lines(state),
			["Day 5: Test Administrator made 2 progress on Foundry Quota"])


func test_t51_a_missing_worker_on_a_frozen_task() -> String:
	var state := _response_state()
	state.frozen_days = 1
	state.tasks[0].progress = 7
	state.tasks[0].assigned_subordinates = ["missing"]
	state.advance_tick()
	var error := _expect_all([
		["T51 log of the frozen day", Array(state.events_log), []],
		["T51 workers after the frozen day", state.tasks[0].assigned_subordinates, ["missing"]],
	])
	if error != "":
		return error
	state.advance_tick()
	return _expect_all([
		["T51 workers", state.tasks[0].assigned_subordinates, []],
		["T51 progress", state.tasks[0].progress, 7],
		["T51 task lines", _task_lines(state),
				["Day 4: Task 'Foundry Quota' paused because its assigned subordinate is missing."]],
	])


func test_t52_finished_on_a_frozen_day() -> String:
	var state := _response_state()
	state.frozen_days = 1
	state.tasks[3].progress = 8
	var error := _assign_all(state, ["second"], "quota")
	if error == "":
		error = _assign_all(state, ["agent"], "response")
	if error != "":
		return "T52: " + error
	state.advance_tick()
	return _expect_all([
		["T52 log", Array(state.events_log), [
			"Day 3: Test Administrator made 4 progress on Stop the Gang Raid",
			"Day 3: Task 'Stop the Gang Raid' completed!",
			"Day 3: The small underhive gang raid was averted.",
			"Day 3: NEW TASK: Court the Garrison is now available.",
		]],
		["T52 threat is null", state.threat == null, true],
		["T52 frozen_days", state.frozen_days, 0],
		["T52 tasks", _ids(state.tasks), ["quota", "harvest", "audit", "informants", "garrison"]],
		["T52 work", _work(state), [[0, ["second"]], [0, []], [0, []], [0, []], [0, []]]],
		["T52 current tasks", _current_tasks(state), ["", "quota", ""]],
		["T52 Next", _next(state), 52],
	])


func test_t53_a_task_loses_a_worker_to_injury() -> String:
	# Seed, workers, task lines of day 3, quota after day 3, task lines of day 4,
	# quota after day 4, current tasks after both days, Next.
	for row: Array in [
		[24, ["agent", "second"], [
			"Day 3: Test Administrator made 1 progress on Foundry Quota",
			"Day 3: Second Administrator made 4 progress on Foundry Quota",
		], [7, ["second"]], ["Day 4: Second Administrator made 4 progress on Foundry Quota"],
				[11, ["second"]], ["", "quota", ""], 401],
		[7, ["agent"], ["Day 3: Test Administrator made 6 progress on Foundry Quota"],
				[8, []], [], [8, []], ["", "", ""], 261],
	]:
		var label := "T53 seed %d " % row[0]
		var state := _response_state(18)
		state.threat.days_left = 1
		state.tasks[0].progress = 2
		var error := _assign_all(state, row[1], "quota")
		if error != "":
			return label + error
		state.rng.seed = row[0]
		state.advance_tick()
		error = _expect_all([
			[label + "log of day 3", Array(state.events_log), row[2] + [
				"Day 3: The small riot has broken out.",
				"Day 3: The riot injured Test Administrator, who cannot be assigned for 3 days.",
			]],
			[label + "quota after day 3", _work(state)[0], row[3]],
			[label + "current tasks after day 3", _current_tasks(state), row[6]],
			[label + "injured_days after day 3", state.subordinates[0].injured_days, 3],
		])
		if error != "":
			return error
		state.advance_tick()
		# A paused line would be among the task lines.
		error = _expect_all([
			[label + "task lines of both days", _task_lines(state), row[2] + row[4]],
			[label + "quota after day 4", _work(state)[0], row[5]],
			[label + "current tasks after day 4", _current_tasks(state), row[6]],
			[label + "Next", _next(state), row[7]],
		])
		if error != "":
			return error
	return ""


func test_t54_a_raid_strikes() -> String:
	var state := _response_state()
	state.threat.days_left = 1
	var response := state.tasks[3]
	response.progress = 3
	var error := _assign_all(state, ["agent", "third"], "response")
	if error != "":
		return "T54: " + error
	state.advance_tick()
	error = _expect_all([
		["T54 log", Array(state.events_log), [
			"Day 3: Test Administrator made 4 progress on Stop the Gang Raid",
			"Day 3: Third Administrator made 1 progress on Stop the Gang Raid",
			"Day 3: The small underhive gang raid struck and took 15 Biologics.",
			"Day 3: NEW TASK: Court the Garrison is now available.",
		]],
		["T54 tasks", _ids(state.tasks), ["quota", "harvest", "audit", "informants", "garrison"]],
		["T54 completed_tasks", _ids(state.completed_tasks), []],
		["T54 threat is null", state.threat == null, true],
	])
	if error == "":
		error = _expect_freed("T54", state, response)
	if error != "":
		return error
	return _expect("T54 Next", _next(state), 130)


## The edge case "Out-of-step fields": there is nothing to take off.
func test_a_move_from_a_task_that_is_gone() -> String:
	var state := _response_state()
	state.subordinates[0].current_task = "gone"
	return _expect_all([
		["Move from a gone task", state.assign_subordinate_to_task("agent", "response"), true],
		["Move from a gone task, current_task", state.subordinates[0].current_task, "response"],
		["Move from a gone task, work", _work(state), [[0, []], [0, []], [0, []], [0, ["agent"]], [0, []]]],
	])


## `is_response` decides it, not the id.
func test_k1_the_response_task_is_not_known_by_its_id() -> String:
	var state := _state()
	_add_second(state)
	state.add_task("a", "A", LOGISTICS, 100)
	state.add_task("response", "Plain", SECURITY, 100)
	state.add_task("other", "Other", SECURITY, 100, "", -1, -1, 0, true)
	return _expect_all([
		["K1 agent to a", state.assign_subordinate_to_task("agent", "a"), true],
		["K1 busy agent to a plain task called response",
				state.assign_subordinate_to_task("agent", "response"), false],
		["K1 busy agent to the response task", state.assign_subordinate_to_task("agent", "other"), true],
		["K1 second to the response task", state.assign_subordinate_to_task("second", "other"), true],
		["K1 work", _work(state), [[0, []], [0, []], [0, ["agent", "second"]]]],
	])


# The granting tasks.

const INFORMANTS_DONE := "Day %d: Task 'Informant Network' completed! Informants are active for 15 days."
const GARRISON_DONE := "Day %d: Task 'Court the Garrison' completed! +1 soldiers' favour."
const NOBLES_DONE := "Day %d: Task 'Court the Noble Houses' completed! +1 nobles' favour."
const SIX_TASKS := ["quota", "harvest", "audit", "informants", "garrison", "nobles"]


func _add_garrison(state: GameState) -> void:
	state.add_task("garrison", "Court the Garrison", INTELLIGENCE, 15,
			"Win a favour from the soldiers of the garrison",
			-1, -1, 0, false, SimTask.Grant.SOLDIERS_FAVOUR)


## The spec's "Granting setup": places 3 informants, 4 garrison and 5 nobles.
func _granting_state() -> GameState:
	var state := _starting_list_state()
	_add_second(state)
	_add_third(state)
	state.add_task("informants", "Informant Network", INTELLIGENCE, 10,
			"Build a web of informants who warn of threats sooner",
			-1, -1, 0, false, SimTask.Grant.INFORMANTS)
	_add_garrison(state)
	state.add_task("nobles", "Court the Noble Houses", INTELLIGENCE, 20,
			"Win a favour from the noble houses",
			-1, -1, 0, false, SimTask.Grant.NOBLES_FAVOUR)
	state.rng.seed = 1
	return state


## The spec's "Banks": informant_days, soldiers_favours and nobles_favours.
func _banks(state: GameState) -> Array:
	return [state.informant_days, state.soldiers_favours, state.nobles_favours]


func test_t55_each_task_arrives() -> String:
	# The informants arrive on the tick that is step 2 of the response setup.
	var forming := _starting_list_state()
	_add_second(forming)
	_add_third(forming)
	forming.rng.seed = 63
	var striking := _response_state()
	striking.threat.days_left = 1
	var paying := _starting_list_state()
	paying.tribute.days_until_due = 1
	# State, tasks after its tick, whole log, resources, Next, then the new task's
	# name, required_progress, grant and description.
	for row: Array in [
		[forming, ["quota", "harvest", "audit", "response", "informants"], [
			"Day 2: THREAT: A small underhive gang raid is forming. It strikes in 3 days.",
			"Day 2: NEW TASK: Informant Network is now available.",
		], [52, 27, 20], 588, ["Informant Network", Balance.INFORMANT_PROGRESS, SimTask.Grant.INFORMANTS,
				"Build a web of informants who warn of threats sooner"]],
		[striking, ["quota", "harvest", "audit", "informants", "garrison"], [
			"Day 3: The small underhive gang raid struck and took 15 Biologics.",
			"Day 3: NEW TASK: Court the Garrison is now available.",
		], [101, 82, 21], 730, ["Court the Garrison", Balance.GARRISON_PROGRESS, SimTask.Grant.SOLDIERS_FAVOUR,
				"Win a favour from the soldiers of the garrison"]],
		[paying, ["quota", "harvest", "audit", "nobles"], [
			"Day 2: Imperial tribute of 30 Materials paid.",
			"Day 2: NEW TASK: Court the Noble Houses is now available.",
		], [21, 27, 21], 130, ["Court the Noble Houses", Balance.NOBLES_PROGRESS, SimTask.Grant.NOBLES_FAVOUR,
				"Win a favour from the noble houses"]],
	]:
		var state: GameState = row[0]
		var id: String = row[1].back()
		var label := "T55 %s " % id
		var error := _expect(label + "has_task before", state.has_task(id), false)
		if error != "":
			return error
		state.advance_tick()
		error = _expect_all([
			[label + "tasks", _ids(state.tasks), row[1]],
			[label + "has_task after", state.has_task(id), true],
			[label + "log", Array(state.events_log), row[2]],
			[label + "resources", _amounts(state), row[3]],
			[label + "Next", _next(state), row[4]],
		])
		if error != "":
			return error
		var task: SimTask = state.tasks.back()
		error = _expect_all([
			[label + "[name, required_progress, grant, description]",
					[task.name, task.required_progress, task.grant, task.description], row[5]],
			[label + "area", task.area, INTELLIGENCE],
			[label + "progress", task.progress, 0],
			[label + "assigned_subordinates", task.assigned_subordinates, []],
			[label + "duration_ticks", task.duration_ticks, -1],
			[label + "payout_type", task.payout_type, -1],
			[label + "payout_amount", task.payout_amount, 0],
			[label + "is_response", task.is_response, false],
			[label + "is_paying", task.is_paying, false],
		])
		if error != "":
			return error
	return ""


func test_t56_one_two_and_three_workers() -> String:
	var names := {"agent": "Test Administrator", "second": "Second Administrator",
			"third": "Third Administrator"}
	for place in [3, 4, 5]:
		# Workers, rolls, progress, resources, Next.
		for row: Array in [
			[["agent"], [4], 4, [51, 28, 21], 52],
			[["second", "agent"], [8, 1], 9, [52, 27, 20], 588],
			[["third", "agent", "second"], [1, 1, 10], 12, [52, 28, 22], 586],
		]:
			var state := _granting_state()
			state.subordinates[0].logistics = _pool([])
			state.subordinates[0].security = _pool([])
			var task := state.tasks[place]
			var label := "T56 %s, %s " % [task.id, row[0]]
			var error := _assign_all(state, row[0], task.id)
			if error != "":
				return label + error
			state.advance_tick()
			var finished: bool = task.id == "informants" and row[2] == 12
			var lines := []
			for i in row[0].size():
				lines.append("Day 2: %s made %d progress on %s" % [names[row[0][i]], row[1][i], task.name])
			if finished:
				lines.append(INFORMANTS_DONE % 2)
				error = _expect_freed(label, state, task)
				if error != "":
					return error
			error = _expect_all([
				[label + "log", Array(state.events_log), lines],
				[label + "work", _work(state)[place], [0, []] if finished else [row[2], row[0]]],
				[label + "banks", _banks(state), [15, 0, 0] if finished else [0, 0, 0]],
				[label + "resources", _amounts(state), row[3]],
				[label + "Next", _next(state), row[4]],
			])
			if error != "":
				return error
	return ""


func test_t57_finished_with_a_worker_still_to_come() -> String:
	# Place, completed line, banks, required_progress after.
	for row: Array in [
		[3, INFORMANTS_DONE, [15, 0, 0], 10],
		[4, GARRISON_DONE, [0, 1, 0], 15],
		[5, NOBLES_DONE, [0, 0, 1], 30],
	]:
		for below: int in [4, 2]:
			for workers: Array in [["agent"], ["agent", "second"]]:
				var state := _granting_state()
				var task := state.tasks[row[0]]
				task.progress = task.required_progress - below
				var label := "T57 %s, %d below, %s " % [task.id, below, workers]
				var error := _assign_all(state, workers, task.id)
				if error != "":
					return label + error
				state.advance_tick()
				error = _expect_freed(label, state, task)
				if error != "":
					return error
				error = _expect_all([
					[label + "log", Array(state.events_log), [
						"Day 2: Test Administrator made 4 progress on %s" % task.name, row[1] % 2]],
					[label + "banks", _banks(state), row[2]],
					[label + "required_progress", task.required_progress, row[3]],
					[label + "progress", task.progress, 0],
					[label + "resources", _amounts(state), [51, 28, 21]],
					[label + "tasks", _ids(state.tasks), SIX_TASKS],
					[label + "completed_tasks", _ids(state.completed_tasks), []],
					[label + "Next", _next(state), 52],
					[label + "agent again", state.assign_subordinate_to_task("agent", task.id), true],
				])
				if error != "":
					return error
	return ""


func test_t58_the_nobles_rising_price() -> String:
	var state := _granting_state()
	var nobles := state.tasks[5]
	var lines := []
	# Day, start, needs before, needs after.
	for row: Array in [[2, 16, 20, 30], [3, 26, 30, 40], [4, 36, 40, 50]]:
		var label := "T58 day %d " % row[0]
		var error := _expect(label + "needs before", nobles.required_progress, row[2])
		if error != "":
			return error
		nobles.progress = row[1]
		error = _assign_all(state, ["agent"], "nobles")
		if error != "":
			return label + error
		state.rng.seed = 1
		state.advance_tick()
		lines.append("Day %d: Test Administrator made 4 progress on Court the Noble Houses" % row[0])
		lines.append(NOBLES_DONE % row[0])
		error = _expect_all([
			[label + "log", Array(state.events_log), lines],
			[label + "progress", nobles.progress, 0],
			[label + "needs after", nobles.required_progress, row[3]],
			[label + "nobles_favours", state.nobles_favours, 1],
		])
		if error != "":
			return error
		state.nobles_favours = 0
	nobles.progress = 15
	return _expect("T58 percentage", nobles.completion_percentage, 30.0)


func test_t59_a_full_bank() -> String:
	# Task, its place, its bank, the other task.
	for row: Array in [
		["garrison", 4, "soldiers_favours", "nobles"],
		["nobles", 5, "nobles_favours", "garrison"],
	]:
		var id: String = row[0]
		var label := "T59 %s " % id
		var state := _granting_state()
		state.set(row[2], 2)
		var before := _snapshot(state)
		for who: String in ["agent", "second", "third"]:
			var refused := _expect_all([
				[label + "full, " + who, state.assign_subordinate_to_task(who, id), false],
				[label + "state after " + who, _snapshot(state), before],
			])
			if refused != "":
				return refused
		var error := _assign_all(state, ["agent", "second"], row[3])
		if error != "":
			return label + error
		state.set(row[2], 1)
		error = _expect_all([
			[label + "bank at 1, third", state.assign_subordinate_to_task("third", id), true],
			[label + "bank at 1, busy agent", state.assign_subordinate_to_task("agent", id), false],
		])
		if error != "":
			return error

		state = _granting_state()
		state.set(row[2], 1)
		state.subordinates[0].injured_days = 1
		error = _expect_all([
			[label + "injured agent", state.assign_subordinate_to_task("agent", id), false],
			[label + "second", state.assign_subordinate_to_task("second", id), true],
		])
		if error != "":
			return error

		state = _granting_state()
		state.set(row[2], 1)
		var task := state.tasks[row[1]]
		task.progress = task.required_progress - 4
		error = _assign_all(state, ["agent"], id)
		if error != "":
			return label + error
		state.advance_tick()
		error = _expect_all([
			[label + "bank after the tick", state.get(row[2]), 2],
			[label + "workers after the tick", task.assigned_subordinates, []],
			[label + "agent after the tick", state.assign_subordinate_to_task("agent", id), false],
			[label + "second after the tick", state.assign_subordinate_to_task("second", id), false],
			[label + "agent to informants", state.assign_subordinate_to_task("agent", "informants"), true],
		])
		if error != "":
			return error
	return ""


## K7: check 5 refuses everyone, and the tick does not look at the bank. Only a
## test can fill the bank with somebody on the task.
func test_a_full_bank_with_somebody_on_the_task() -> String:
	var state := _granting_state()
	var error := _assign_all(state, ["agent"], "garrison")
	if error != "":
		return "Full bank: " + error
	state.soldiers_favours = 2
	var before := _snapshot(state)
	error = _expect_all([
		["Full bank, repeated", state.assign_subordinate_to_task("agent", "garrison"), false],
		["Full bank, state after", _snapshot(state), before],
	])
	if error != "":
		return error
	state.advance_tick()
	return _expect("Full bank, work", _work(state)[4], [4, ["agent"]])


func test_t60_informant_network_while_informants_are_active() -> String:
	var state := _granting_state()
	state.informant_days = 5
	state.tasks[3].progress = 6
	var error := _assign_all(state, ["agent"], "informants")
	if error != "":
		return "T60: " + error
	var seen := []
	for i in 2:
		state.advance_tick()
		seen.append(state.informant_days)
	return _expect_all([
		["T60 informant_days", seen, [15, 14]],
		["T60 roll", state.events_log[0], "Day 2: Test Administrator made 4 progress on Informant Network"],
	])


func test_t61_a_frozen_day() -> String:
	for on_quota: Array in [["agent"], []]:
		var state := _granting_state()
		var label := "T61 quota %s " % [on_quota]
		state.frozen_days = 1
		state.tasks[0].progress = 7
		for pair: Array in [[["second"], "garrison"], [["third"], "informants"], [on_quota, "quota"]]:
			var refused := _assign_all(state, pair[0], pair[1])
			if refused != "":
				return label + refused
		state.advance_tick()
		var error := _expect_all([
			[label + "log", Array(state.events_log), [
				"Day 2: Third Administrator made 1 progress on Informant Network",
				"Day 2: Second Administrator made 9 progress on Court the Garrison",
			]],
			[label + "work", _work(state),
					[[7, on_quota], [0, []], [0, []], [1, ["third"]], [9, ["second"]], [0, []]]],
			[label + "frozen_days", state.frozen_days, 0],
			[label + "resources", _amounts(state), [52, 27, 20]],
			[label + "Next", _next(state), 588],
		])
		if error != "":
			return error

	var state := _granting_state()
	state.frozen_days = 1
	state.tasks[5].progress = 16
	var error := _assign_all(state, ["agent"], "nobles")
	if error != "":
		return "T61 nobles: " + error
	state.advance_tick()
	return _expect_all([
		["T61 nobles log", Array(state.events_log), [
			"Day 2: Test Administrator made 4 progress on Court the Noble Houses", NOBLES_DONE % 2]],
		["T61 nobles banks", _banks(state), [0, 0, 1]],
		["T61 nobles Next", _next(state), 52],
	])


func test_t62_a_worker_on_a_granting_task_is_injured() -> String:
	# Seed, workers, informants after day 3 and after day 4, current tasks after
	# day 3, task lines of both days, Next.
	for row: Array in [
		[24, ["agent", "second"], [7, ["second"]], [0, []], ["", "informants", ""], [
			"Day 3: Test Administrator made 1 progress on Informant Network",
			"Day 3: Second Administrator made 4 progress on Informant Network",
			"Day 4: Second Administrator made 4 progress on Informant Network",
			INFORMANTS_DONE % 4,
		], 401],
		[7, ["agent"], [8, []], [8, []], ["", "", ""],
				["Day 3: Test Administrator made 6 progress on Informant Network"], 261],
	]:
		var label := "T62 seed %d " % row[0]
		var state := _response_state(18)
		state.threat.days_left = 1
		state.tasks[4].progress = 2
		var error := _assign_all(state, row[1], "informants")
		if error != "":
			return label + error
		state.rng.seed = row[0]
		state.advance_tick()
		error = _expect_all([
			[label + "informants after day 3", _work(state)[4], row[2]],
			[label + "current tasks after day 3", _current_tasks(state), row[4]],
			[label + "injured_days after day 3", state.subordinates[0].injured_days, 3],
		])
		if error != "":
			return error
		state.advance_tick()
		error = _expect_all([
			[label + "informants after day 4", _work(state)[4], row[3]],
			[label + "current tasks after day 4", _current_tasks(state), ["", "", ""]],
			[label + "task lines", _task_lines(state), row[5]],
		])
		if error == "" and row[0] == 24:
			error = _expect(label + "log", Array(state.events_log), [
				"Day 3: Test Administrator made 1 progress on Informant Network",
				"Day 3: Second Administrator made 4 progress on Informant Network",
				"Day 3: The small riot has broken out.",
				"Day 3: The riot injured Test Administrator, who cannot be assigned for 3 days.",
				"Day 4: Second Administrator made 4 progress on Informant Network",
				INFORMANTS_DONE % 4,
				"Day 4: The riot froze work. Paying tasks will not advance tomorrow.",
			])
		if error == "":
			error = _expect(label + "Next", _next(state), row[6])
		if error != "":
			return error
	return ""


func test_t63_moved_from_a_granting_task_to_the_response_task() -> String:
	var response_line := "Day 3: Test Administrator made 4 progress on Stop the Gang Raid"
	# Workers, those left after the move, informants after the tick, whole log, Next.
	for row: Array in [
		[["agent", "second"], ["second"], [0, []], [
			response_line,
			"Day 3: Second Administrator made 9 progress on Informant Network",
			INFORMANTS_DONE % 3,
		], 130],
		[["agent"], [], [5, []], [response_line], 926],
	]:
		var label := "T63 %s " % [row[0]]
		var state := _response_state()
		state.tasks[4].progress = 5
		var rng_state := state.rng.state
		var error := _assign_all(state, row[0], "informants")
		if error == "":
			error = _assign_all(state, ["agent"], "response")
		if error != "":
			return label + error
		error = _expect_all([
			[label + "work", _work(state), [[0, []], [0, []], [0, []], [0, ["agent"]], [5, row[1]]]],
			[label + "log", Array(state.events_log), []],
			[label + "rng.state", state.rng.state, rng_state],
		])
		if error != "":
			return error
		state.advance_tick()
		error = _expect_all([
			[label + "log after the tick", Array(state.events_log), row[3]],
			[label + "work after the tick", _work(state),
					[[0, []], [0, []], [0, []], [4, ["agent"]], row[2]]],
			[label + "current tasks after the tick", _current_tasks(state), ["response", "", ""]],
			[label + "agent to informants", state.assign_subordinate_to_task("agent", "informants"), false],
			[label + "Next", _next(state), row[4]],
		])
		if error != "":
			return error
	return ""


func test_t64_two_granting_tasks_on_the_same_day() -> String:
	var state := _granting_state()
	state.tasks[3].progress = 6
	state.tasks[4].progress = 6
	var error := _assign_all(state, ["second"], "garrison")
	if error == "":
		error = _assign_all(state, ["agent"], "informants")
	if error != "":
		return "T64: " + error
	state.advance_tick()
	return _expect_all([
		["T64 log", Array(state.events_log), [
			"Day 2: Test Administrator made 4 progress on Informant Network",
			INFORMANTS_DONE % 2,
			"Day 2: Second Administrator made 9 progress on Court the Garrison",
			GARRISON_DONE % 2,
		]],
		["T64 banks", _banks(state), [15, 1, 0]],
		["T64 tasks", _ids(state.tasks), SIX_TASKS],
		["T64 work", _work(state), [[0, []], [0, []], [0, []], [0, []], [0, []], [0, []]]],
		["T64 current tasks", _current_tasks(state), ["", "", ""]],
		["T64 resources", _amounts(state), [52, 27, 20]],
		["T64 Next", _next(state), 588],
	])


func test_t65_worked_from_the_next_tick() -> String:
	var state := _response_state()
	var error := _expect("T65 agent to garrison before it arrives",
			state.assign_subordinate_to_task("agent", "garrison"), false)
	if error != "":
		return error
	state.tasks[3].progress = 8
	error = _assign_all(state, ["agent"], "response")
	if error != "":
		return "T65: " + error
	state.advance_tick()
	error = _expect_all([
		["T65 log of day 3", Array(state.events_log), [
			"Day 3: Test Administrator made 4 progress on Stop the Gang Raid",
			"Day 3: Task 'Stop the Gang Raid' completed!",
			"Day 3: The small underhive gang raid was averted.",
			"Day 3: NEW TASK: Court the Garrison is now available.",
		]],
		["T65 tasks", _ids(state.tasks), ["quota", "harvest", "audit", "informants", "garrison"]],
		["T65 agent to garrison", state.assign_subordinate_to_task("agent", "garrison"), true],
		["T65 second to informants", state.assign_subordinate_to_task("second", "informants"), true],
	])
	if error != "":
		return error
	state.advance_tick()
	return _expect_all([
		["T65 log of day 4", Array(state.events_log.slice(4)), [
			"Day 4: Second Administrator made 2 progress on Informant Network",
			"Day 4: Test Administrator made 6 progress on Court the Garrison",
		]],
		["T65 work", _work(state), [[0, []], [0, []], [0, []], [2, ["second"]], [6, ["agent"]]]],
		["T65 Next", _next(state), 411],
	])


const FAVOUR_LINE := "Day 2: A soldiers' favour was called in. The garrison made 12 progress on Stop the Gang Raid."


## The setup of T66 and T67: garrison in place 5, and one soldiers' favour.
func _favour_state(threat_seed: int) -> GameState:
	var state := _response_state(threat_seed)
	_add_garrison(state)
	state.soldiers_favours = 1
	return state


func test_t66_a_favour_finishes_the_response_task() -> String:
	var state := _favour_state(63)
	var response := state.tasks[3]
	var error := _assign_all(state, ["agent", "second"], "response")
	if error != "":
		return "T66: " + error
	var rng_state := state.rng.state
	var lines := [
		FAVOUR_LINE,
		"Day 2: Task 'Stop the Gang Raid' completed!",
		"Day 2: The small underhive gang raid was averted.",
	]
	error = _expect_all([
		["T66 call_in_garrison", state.call_in_garrison(), true],
		["T66 threat is null", state.threat == null, true],
		["T66 tasks", _ids(state.tasks), ["quota", "harvest", "audit", "informants", "garrison"]],
		["T66 completed_tasks", _ids(state.completed_tasks), []],
		["T66 rng.state", state.rng.state, rng_state],
		["T66 log", Array(state.events_log), lines],
	])
	if error == "":
		error = _expect_freed("T66", state, response)
	if error == "":
		error = _expect("T66 agent to quota", state.assign_subordinate_to_task("agent", "quota"), true)
	if error != "":
		return error
	state.advance_tick()
	return _expect_all([
		["T66 log after the tick", Array(state.events_log),
				lines + ["Day 3: Test Administrator made 4 progress on Foundry Quota"]],
		["T66 Next", _next(state), 52],
	])


func test_t67_a_favour_does_not_finish_it() -> String:
	var state := _favour_state(24)
	var response := state.tasks[3]
	response.progress = 3
	var error := _assign_all(state, ["agent", "second"], "response")
	if error != "":
		return "T67: " + error
	var rng_state := state.rng.state
	error = _expect_all([
		["T67 call_in_garrison", state.call_in_garrison(), true],
		["T67 response", _work(state)[3], [15, ["agent", "second"]]],
		["T67 required_progress", response.required_progress, 24],
		["T67 threat is null", state.threat == null, false],
		["T67 rng.state", state.rng.state, rng_state],
		["T67 log", Array(state.events_log), [FAVOUR_LINE]],
		["T67 agent to quota", state.assign_subordinate_to_task("agent", "quota"), false],
	])
	if error != "":
		return error
	state.advance_tick()
	error = _expect_all([
		["T67 log after the tick", Array(state.events_log), [
			FAVOUR_LINE,
			"Day 3: Test Administrator made 4 progress on Stop the Gang Raid",
			"Day 3: Second Administrator made 9 progress on Stop the Gang Raid",
			"Day 3: Task 'Stop the Gang Raid' completed!",
			"Day 3: The large underhive gang raid was averted.",
		]],
		["T67 Next", _next(state), 588],
	])
	if error != "":
		return error
	return _expect_freed("T67", state, response)


func test_t68_no_second_arrival() -> String:
	var averting := _response_state()
	_add_garrison(averting)
	averting.tasks[5].progress = 5
	averting.tasks[3].progress = 8
	var error := _assign_all(averting, ["agent"], "response")
	if error != "":
		return "T68: " + error
	var forming := _granting_state()
	forming.rng.seed = 63
	forming.tasks[3].progress = 5
	var paying := _granting_state()
	paying.tribute.days_until_due = 1
	# State, the task that does not arrive again, tasks, its progress, whole log, Next.
	for row: Array in [
		[averting, "garrison", ["quota", "harvest", "audit", "informants", "garrison"], 5, [
			"Day 3: Test Administrator made 4 progress on Stop the Gang Raid",
			"Day 3: Task 'Stop the Gang Raid' completed!",
			"Day 3: The small underhive gang raid was averted.",
		], 52],
		[forming, "informants", SIX_TASKS + ["response"], 5,
				["Day 2: THREAT: A small underhive gang raid is forming. It strikes in 3 days."], 588],
		[paying, "nobles", SIX_TASKS, 0, ["Day 2: Imperial tribute of 30 Materials paid."], 130],
	]:
		var state: GameState = row[0]
		var label := "T68 %s " % row[1]
		state.advance_tick()
		error = _expect_all([
			[label + "tasks", _ids(state.tasks), row[2]],
			[label + "log", Array(state.events_log), row[4]],
		])
		if error != "":
			return error
		error = _expect_all([
			[label + "progress", state.tasks[row[2].find(row[1])].progress, row[3]],
			[label + "Next", _next(state), row[5]],
		])
		if error != "":
			return error
	return ""
