class_name GameState
extends RefCounted
## The whole simulation. One call to advance_tick moves it forward by one day.
## Specs: hub/specs/daily-tick.md (G1 to G8) and hub/specs/tasks.md (K3 to K5
## and K7 to K10).

## The only source of randomness.
var rng: RandomNumberGenerator
var day: int = 1
var resources := ResourceStockpile.new()
var subordinates: Array[Subordinate] = []
## Active tasks, in the order they are worked.
var tasks: Array[SimTask] = []
## Finished tasks, in order of completion.
var completed_tasks: Array[SimTask] = []
## Oldest line first. Lines are only ever added.
var events_log: Array[String] = []
var tribute := ImperialTribute.new()

var _random_events := RandomEvents.new()


## A full new game. The only draws are those of the starting subordinates.
func _init(p_rng: RandomNumberGenerator) -> void:
	rng = p_rng
	subordinates = Subordinate.generate_starting(rng)
	_add_starting_tasks()


## Each task needs a different id. A duration of 0 or more makes the task
## duration-based and replaces required_progress.
func add_task(
	id: String,
	name: String,
	area: int,
	required_progress: int = 10,
	description: String = "",
	duration_ticks: int = -1,
) -> void:
	tasks.append(SimTask.new(id, name, area, required_progress, description, duration_ticks))


## Returns false and changes nothing if either is unknown or already taken, or
## if the task is complete. Repeating an existing assignment returns true.
func assign_subordinate_to_task(subordinate_id: String, task_id: String) -> bool:
	var subordinate := _find_subordinate(subordinate_id)
	if subordinate == null:
		return false
	var task := _find_open_task(task_id)
	if task == null:
		return false
	if subordinate.current_task != "" and subordinate.current_task != task_id:
		return false
	if task.assigned_subordinate != "" and task.assigned_subordinate != subordinate_id:
		return false
	subordinate.current_task = task_id
	task.assigned_subordinate = subordinate_id
	return true


## Only a failed tribute ends the game.
func is_game_over() -> bool:
	return tribute.failed


## One day. The order of the steps is fixed by rule G4: it decides the order of
## the draws and of the log lines. Does nothing once the game is over.
func advance_tick() -> void:
	if is_game_over():
		return
	day += 1
	tribute.count_down()
	for task in tasks:
		_work_task(task)
	_remove_complete_tasks()
	resources.generate_daily(rng)
	if tribute.is_due():
		events_log.append(tribute.handle(resources, day))
		if is_game_over():
			return
	# Writes its own log line.
	_random_events.check(rng, day, resources, events_log)


func _add_starting_tasks() -> void:
	add_task("mining", "Improve Mining Operations", Subordinate.GovernanceArea.LOGISTICS, 15,
			"Increase mineral extraction efficiency")
	add_task("patrol", "Security Patrol Schedule", Subordinate.GovernanceArea.SECURITY, 12,
			"Organize patrols to maintain order")
	add_task("nobles", "Noble Relations", Subordinate.GovernanceArea.INTELLIGENCE, 20,
			"Gather intelligence on local noble houses")
	add_task("audit", "Test Action: Administrative Audit", Subordinate.GovernanceArea.INTELLIGENCE, 5,
			"Development test: completes after exactly five simulation ticks.", 5)


## Leaves a completed task in `tasks`, so that the caller can loop over them.
func _work_task(task: SimTask) -> void:
	if task.assigned_subordinate == "" or task.is_complete:
		return
	var subordinate := _find_subordinate(task.assigned_subordinate)
	if subordinate == null:
		task.assigned_subordinate = ""
		events_log.append("Day %d: Task '%s' paused because its assigned subordinate is missing." % [day, task.name])
		return

	var amount := 1 if task.duration_ticks >= 0 else subordinate.roll_for_area(task.area, rng)
	task.progress = mini(task.required_progress, task.progress + amount)
	# The full amount, even if the cap cut it short.
	events_log.append("Day %d: %s made %d progress on %s" % [day, subordinate.name, amount, task.name])

	if task.is_complete:
		completed_tasks.append(task)
		subordinate.current_task = ""
		task.assigned_subordinate = ""
		events_log.append("Day %d: Task '%s' completed!" % [day, task.name])


## Also drops tasks that required 0 progress, which are never listed as completed.
func _remove_complete_tasks() -> void:
	var remaining: Array[SimTask] = []
	for task in tasks:
		if not task.is_complete:
			remaining.append(task)
	tasks = remaining


func _find_subordinate(id: String) -> Subordinate:
	for subordinate in subordinates:
		if subordinate.id == id:
			return subordinate
	return null


func _find_open_task(id: String) -> SimTask:
	for task in tasks:
		if task.id == id and not task.is_complete:
			return task
	return null
