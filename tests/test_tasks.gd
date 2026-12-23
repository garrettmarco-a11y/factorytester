extends RefCounted
## The five prototype tests and T1 to T3, T5 to T17 and T19 to T21 of
## hub/specs/tasks.md. T4 and T18 are in test_sim_task.gd.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const LOGISTICS := Subordinate.GovernanceArea.LOGISTICS
const SECURITY := Subordinate.GovernanceArea.SECURITY
const INTELLIGENCE := Subordinate.GovernanceArea.INTELLIGENCE


func _pool(dice: Array[int]) -> DicePool:
	var pool := DicePool.new()
	pool.dice = dice
	return pool


## The spec's standard setup. The generator is set to seed 1 afterwards.
func _state() -> GameState:
	var state := GameState.new(RandomNumberGenerator.new())
	state.subordinates = [
		Subordinate.new("agent", "Test Administrator", _pool([6]), _pool([6]), _pool([6])),
	]
	state.tasks = []
	state.completed_tasks = []
	state.events_log = []
	state.rng.seed = 1
	return state


func _add_second(state: GameState) -> Subordinate:
	var second := Subordinate.new("second", "Second Administrator", _pool([10]), _pool([10]), _pool([10]))
	state.subordinates.append(second)
	return second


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
		result.append([subordinate.id, subordinate.current_task])
	for list: Array[SimTask] in [state.tasks, state.completed_tasks]:
		result.append("list")
		for task in list:
			result.append([task.id, task.assigned_subordinate, task.progress])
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
		["tick 5 assigned_subordinate", state.completed_tasks[0].assigned_subordinate, ""],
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
	state.tasks[0].assigned_subordinate = "missing"
	state.advance_tick()
	return _expect_all([
		["assigned_subordinate", state.tasks[0].assigned_subordinate, ""],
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
	return _expect_all([
		["T1 [id, name, area]", [task.id, task.name, task.area], ["t", "T", 1]],
		["T1 progress", task.progress, 0],
		["T1 required_progress", task.required_progress, 10],
		["T1 assigned_subordinate", task.assigned_subordinate, ""],
		["T1 description", task.description, ""],
		["T1 duration_ticks", task.duration_ticks, -1],
		["T1 events_log", state.events_log.size(), 0],
	])


func test_t2_duration_sets_the_requirement() -> String:
	var state := _state()
	state.add_task("d", "D", LOGISTICS, 99, "", 5)
	state.add_task("after", "After", LOGISTICS)
	return _expect_all([
		["T2 required_progress", state.tasks[0].required_progress, 5],
		["T2 duration_ticks", state.tasks[0].duration_ticks, 5],
		["T2 order", _ids(state.tasks), ["d", "after"]],
	])


func test_t3_starting_tasks() -> String:
	var state := GameState.new(RandomNumberGenerator.new())
	var actual := []
	for task in state.tasks:
		actual.append([task.id, task.name, task.area, task.required_progress, task.duration_ticks,
				task.description, task.progress, task.assigned_subordinate])
	return _expect_all([
		["T3 tasks", actual, [
			["mining", "Improve Mining Operations", 0, 15, -1,
					"Increase mineral extraction efficiency", 0, ""],
			["patrol", "Security Patrol Schedule", 1, 12, -1,
					"Organize patrols to maintain order", 0, ""],
			["nobles", "Noble Relations", 2, 20, -1,
					"Gather intelligence on local noble houses", 0, ""],
			["audit", "Test Action: Administrative Audit", 2, 5, 5,
					"Development test: completes after exactly five simulation ticks.", 0, ""],
		]],
		["T3 completed_tasks", state.completed_tasks.size(), 0],
		["T3 events_log", state.events_log.size(), 0],
	])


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
	var state := _state()
	state.add_task("a", "A", LOGISTICS, 100)
	state.tasks[0].progress = 7
	return _expect_all([
		["T6 first", state.assign_subordinate_to_task("agent", "a"), true],
		["T6 second", state.assign_subordinate_to_task("agent", "a"), true],
		["T6 progress", state.tasks[0].progress, 7],
		["T6 current_task", state.subordinates[0].current_task, "a"],
		["T6 assigned_subordinate", state.tasks[0].assigned_subordinate, "agent"],
		["T6 events_log", state.events_log.size(), 0],
	])


func test_t7_ids_not_names() -> String:
	var state := _state()
	state.add_task("x1", "Same Name", LOGISTICS, 100)
	state.add_task("x2", "Same Name", LOGISTICS, 100)
	return _expect_all([
		["T7 agent to x2", state.assign_subordinate_to_task("agent", "x2"), true],
		["T7 x1 assigned", state.tasks[0].assigned_subordinate, ""],
		["T7 x2 assigned", state.tasks[1].assigned_subordinate, "agent"],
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
		[label + " assigned_subordinate", state.completed_tasks[0].assigned_subordinate, ""],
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
		["T10 assigned_subordinate", state.tasks[0].assigned_subordinate, "agent"],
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
	state.tasks[3].assigned_subordinate = "missing"
	state.rng.seed = 1
	state.advance_tick()
	var active := []
	for task in state.tasks:
		active.append([task.id, task.progress, task.assigned_subordinate])
	var error := _expect_all([
		["T12 first four lines", Array(state.events_log.slice(0, 4)), [
			"Day 2: Second Administrator made 8 progress on Alpha",
			"Day 2: Task 'Alpha' completed!",
			"Day 2: Test Administrator made 1 progress on Gamma",
			"Day 2: Task 'Delta' paused because its assigned subordinate is missing.",
		]],
		["T12 tasks", active, [["beta", 0, ""], ["gamma", 1, "agent"], ["delta", 0, ""]]],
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
	state.tasks[0].assigned_subordinate = "missing"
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


func test_t19_roll_of_zero() -> String:
	var state := _state()
	state.subordinates[0].logistics = _pool([])
	state.add_task("e", "Empty", LOGISTICS, 100)
	state.assign_subordinate_to_task("agent", "e")
	state.advance_tick()
	return _expect_all([
		["T19 progress", state.tasks[0].progress, 0],
		["T19 assigned_subordinate", state.tasks[0].assigned_subordinate, "agent"],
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
		["T20 assigned_subordinate", state.tasks[0].assigned_subordinate, ""],
		["T20 agent to b", state.assign_subordinate_to_task("agent", "b"), false],
		["T20 agent to a", state.assign_subordinate_to_task("agent", "a"), true],
	])


func test_t21_out_of_step_fields() -> String:
	var state := _state()
	state.add_task("a", "A", LOGISTICS, 10, "", 5)
	state.tasks[0].assigned_subordinate = "agent"
	state.advance_tick()
	return _expect("T21 progress", state.tasks[0].progress, 1)
