extends RefCounted
## Tests T1, T2, T4, T17 and T18 from hub/specs/tasks.md, as far as they concern
## the task record alone. The rest need GameState and are in test_tasks.gd.
## Each method starting with "test_" returns "" to pass, or a message to fail.

# Plain numbers for the governance areas, as SimTask stores them.
const LOGISTICS := 0
const SECURITY := 1
const INTELLIGENCE := 2


## Returns "" if type and value are equal, or a message starting with the label.
func _expect(label: String, actual: Variant, expected: Variant) -> String:
	if typeof(actual) == typeof(expected) and actual == expected:
		return ""
	return "%s: expected %s, got %s" % [label, var_to_str(expected), var_to_str(actual)]


## Checks each named property of the task against the expected value.
func _check_fields(label: String, task: SimTask, expected: Dictionary) -> String:
	for field: String in expected:
		var error := _expect("%s %s" % [label, field], task.get(field), expected[field])
		if error != "":
			return error
	return ""


func _check_completion(label: String, task: SimTask, complete: bool, percentage: float) -> String:
	if task.is_complete != complete:
		return "%s: expected is_complete %s, got %s" % [label, complete, task.is_complete]
	if absf(task.completion_percentage - percentage) > 0.001:
		return "%s: expected %f percent, got %f" % [label, percentage, task.completion_percentage]
	return ""


func test_t1_defaults() -> String:
	return _check_fields("T1", SimTask.new("t", "T", SECURITY), {
		"id": "t",
		"name": "T",
		"area": 1,
		"progress": 0,
		"required_progress": 10,
		"assigned_subordinates": [],
		"description": "",
		"duration_ticks": -1,
		"payout_type": -1,
		"payout_amount": 0,
		"is_paying": false,
		"is_response": false,
		"grant": SimTask.Grant.NONE,
	})


## The order is fixed by K1.
func test_k1_grants() -> String:
	return _expect("K1 Grant", SimTask.Grant,
			{"NONE": 0, "INFORMANTS": 1, "SOLDIERS_FAVOUR": 2, "NOBLES_FAVOUR": 3})


func test_k3_all_arguments_of_a_skill_task() -> String:
	var task := SimTask.new("houses", "Noble Relations", INTELLIGENCE, 20, "Gather intelligence")
	return _check_fields("K3", task, {
		"id": "houses",
		"name": "Noble Relations",
		"area": 2,
		"progress": 0,
		"required_progress": 20,
		"assigned_subordinates": [],
		"description": "Gather intelligence",
		"duration_ticks": -1,
		"payout_type": -1,
		"payout_amount": 0,
		"is_paying": false,
	})


func test_k3_all_arguments_of_a_paying_task() -> String:
	var task := SimTask.new("d", "D", SECURITY, 99, "Text", 3, ResourceStockpile.ResourceType.MINERALS, 7)
	return _check_fields("K3 paying", task, {
		"id": "d",
		"name": "D",
		"area": 1,
		"progress": 0,
		"required_progress": 3,
		"assigned_subordinates": [],
		"description": "Text",
		"duration_ticks": 3,
		"payout_type": 2,
		"payout_amount": 7,
		"is_paying": true,
		"is_response": false,
	})


func test_k3_all_arguments_of_a_response_task() -> String:
	var task := SimTask.new("r", "R", SECURITY, 12, "Text", -1, -1, 0, true)
	return _check_fields("K3 response", task, {
		"id": "r",
		"name": "R",
		"area": 1,
		"progress": 0,
		"required_progress": 12,
		"assigned_subordinates": [],
		"description": "Text",
		"duration_ticks": -1,
		"payout_type": -1,
		"payout_amount": 0,
		"is_paying": false,
		"is_response": true,
		"grant": SimTask.Grant.NONE,
	})


func test_k3_all_arguments_of_a_granting_task() -> String:
	for grant: SimTask.Grant in [SimTask.Grant.INFORMANTS, SimTask.Grant.SOLDIERS_FAVOUR,
			SimTask.Grant.NOBLES_FAVOUR]:
		var task := SimTask.new("g", "G", INTELLIGENCE, 20, "Text", -1, -1, 0, false, grant)
		var error := _check_fields("K3 grant %d" % grant, task, {
			"id": "g",
			"name": "G",
			"area": 2,
			"progress": 0,
			"required_progress": 20,
			"assigned_subordinates": [],
			"description": "Text",
			"duration_ticks": -1,
			"payout_type": -1,
			"payout_amount": 0,
			"is_paying": false,
			"is_response": false,
			"grant": grant,
		})
		if error != "":
			return error
	return ""


## Only the amount decides it.
func test_k1_payout_amount_makes_a_paying_task() -> String:
	var error := _expect("K1 type without amount",
			SimTask.new("t", "T", LOGISTICS, 10, "", -1, 0, 0).is_paying, false)
	if error != "":
		return error
	return _expect("K1 amount of 1", SimTask.new("t", "T", LOGISTICS, 10, "", -1, 0, 1).is_paying, true)


func test_k1_each_task_has_its_own_workers() -> String:
	var first := SimTask.new("a", "A", LOGISTICS)
	var second := SimTask.new("b", "B", LOGISTICS)
	first.assigned_subordinates.append("agent")
	return _expect("K1 workers of the other task", second.assigned_subordinates, [])


func test_t2_duration_sets_the_requirement() -> String:
	var task := SimTask.new("d", "D", LOGISTICS, 99, "", 5)
	return _check_fields("T2", task, {"required_progress": 5, "duration_ticks": 5, "progress": 0})


func test_t4_complete_and_percentage() -> String:
	# Progress, required, is_complete, completion_percentage.
	var rows := [
		[0, 15, false, 0.0],
		[3, 12, false, 25.0],
		[1, 3, false, 33.333],
		[9, 10, false, 90.0],
		[10, 10, true, 100.0],
		[12, 10, true, 100.0],
	]
	for row: Array in rows:
		var task := SimTask.new("t", "T", LOGISTICS)
		task.progress = row[0]
		task.required_progress = row[1]
		var error := _check_completion("T4 %d/%d" % [row[0], row[1]], task, row[2], row[3])
		if error != "":
			return error
	return ""


func test_k6_completion_follows_progress() -> String:
	var task := SimTask.new("t", "T", LOGISTICS, 4)
	# Up to complete and back down: a stored value would go stale.
	for step: Array in [[0, false, 0.0], [1, false, 25.0], [4, true, 100.0], [2, false, 50.0]]:
		task.progress = step[0]
		var error := _check_completion("K6 progress %d" % step[0], task, step[1], step[2])
		if error != "":
			return error
	return ""


func test_t17_zero_requirement_is_complete() -> String:
	if not SimTask.new("z", "Z", LOGISTICS, 0).is_complete:
		return "T17: required 0 should be complete"
	var by_duration := SimTask.new("zd", "ZD", LOGISTICS, 10, "", 0)
	if not by_duration.is_complete:
		return "T17: duration 0 should be complete"
	return _check_fields("T17", by_duration, {"required_progress": 0, "duration_ticks": 0})


func test_t18_percentage_at_zero_requirement() -> String:
	var task := SimTask.new("z", "Z", LOGISTICS, 0)
	return _expect("T18 percentage", task.completion_percentage, 100.0)
