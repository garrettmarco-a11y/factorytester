class_name GameState
extends RefCounted
## The whole simulation. One call to advance_tick moves it forward by one day.
## Specs: hub/specs/daily-tick.md (G1 to G8) and hub/specs/tasks.md (K3 to K5
## and K7 to K11).

## What ended the game. Only one cause can ever be set.
enum GameOverCause { NONE, TRIBUTE, FAMINE }

## The only source of randomness.
var rng: RandomNumberGenerator
var day: int = 1
var resources := ResourceStockpile.new()
var population := Population.new()
var subordinates: Array[Subordinate] = []
## Active tasks, in the order they are worked.
var tasks: Array[SimTask] = []
## Finished plain tasks, in order of completion. A paying task stays in `tasks`
## and starts again, and a finished response task is in neither list.
var completed_tasks: Array[SimTask] = []
## Days of task work still to come on which paying tasks stand still.
var frozen_days: int = 0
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
## duration-based and replaces required_progress. A payout_amount above 0 makes
## it a paying task, which needs a ResourceStockpile.ResourceType as payout_type.
## A response task must have no payout and no duration.
func add_task(
	id: String,
	name: String,
	area: int,
	required_progress: int = 10,
	description: String = "",
	duration_ticks: int = -1,
	payout_type: int = -1,
	payout_amount: int = 0,
	is_response: bool = false,
) -> void:
	tasks.append(SimTask.new(id, name, area, required_progress, description, duration_ticks,
			payout_type, payout_amount, is_response))


## Returns false and changes nothing if either is unknown, if the task is
## complete, if the subordinate has another task and this is not the response
## task, or if the task is plain and someone else is on it. Paying tasks and the
## response task take any number of subordinates. A busy subordinate is moved to
## the response task; the task they leave keeps its progress and other workers.
## Repeating an existing assignment returns true and changes nothing.
func assign_subordinate_to_task(subordinate_id: String, task_id: String) -> bool:
	var subordinate := _find_subordinate(subordinate_id)
	if subordinate == null:
		return false
	var task := _find_open_task(task_id)
	if task == null:
		return false
	var is_busy_elsewhere := subordinate.current_task != "" and subordinate.current_task != task_id
	if is_busy_elsewhere and not task.is_response:
		return false
	var already_assigned := task.assigned_subordinates.has(subordinate_id)
	var is_shared := task.is_paying or task.is_response
	if not is_shared and not task.assigned_subordinates.is_empty() and not already_assigned:
		return false
	if is_busy_elsewhere:
		for other in tasks:
			if other.id == subordinate.current_task:
				other.assigned_subordinates.erase(subordinate_id)
	subordinate.current_task = task_id
	if not already_assigned:
		task.assigned_subordinates.append(subordinate_id)
	return true


## Worked out from the population and the tribute each time, never stored.
func game_over_cause() -> GameOverCause:
	if population.starved:
		return GameOverCause.FAMINE
	if tribute.failed:
		return GameOverCause.TRIBUTE
	return GameOverCause.NONE


## A famine or a failed tribute ends the game.
func is_game_over() -> bool:
	return game_over_cause() != GameOverCause.NONE


## One day. The order of the steps is fixed by rule G4: it decides the order of
## the draws and of the log lines. A famine or a failed tribute ends the day at
## once. Does nothing once the game is over.
func advance_tick() -> void:
	if is_game_over():
		return
	day += 1
	tribute.count_down()
	for task in tasks:
		_work_task(task)
	_remove_complete_tasks()
	# After all the work, so that the whole day was frozen.
	if frozen_days > 0:
		frozen_days -= 1
	resources.generate_daily(rng)
	events_log.append_array(population.eat(resources, day))
	if is_game_over():
		return
	if tribute.is_due():
		events_log.append(tribute.handle(resources, day))
		if is_game_over():
			return
	# Writes its own log line.
	_random_events.check(rng, day, resources, events_log)


func _add_starting_tasks() -> void:
	add_task("quota", "Foundry Quota", Subordinate.GovernanceArea.LOGISTICS, Balance.QUOTA_PROGRESS,
			"Run the foundries to add Materials to the stockpile", -1,
			ResourceStockpile.ResourceType.MATERIALS, Balance.QUOTA_PAYOUT)
	add_task("harvest", "Hydroponics Harvest", Subordinate.GovernanceArea.LOGISTICS, Balance.HARVEST_PROGRESS,
			"Bring in the hydroponics crop to add Biologics to the stockpile", -1,
			ResourceStockpile.ResourceType.BIOLOGICS, Balance.HARVEST_PAYOUT)
	add_task("audit", "Test Action: Administrative Audit", Subordinate.GovernanceArea.INTELLIGENCE, 5,
			"Development test: completes after exactly five simulation ticks.", 5)


## One day of work on this task. Its workers take turns in the order they were
## assigned, until it is complete. Paying tasks are skipped while work is frozen.
## Never changes `tasks`, so that the caller can loop over them.
func _work_task(task: SimTask) -> void:
	if task.assigned_subordinates.is_empty() or task.is_complete:
		return
	# Before looking for missing workers, who stay on a frozen task.
	if task.is_paying and frozen_days > 0:
		return
	var workers := _drop_missing_workers(task)
	if workers.is_empty():
		events_log.append("Day %d: Task '%s' paused because its assigned subordinate is missing." % [day, task.name])
		return

	for worker in workers:
		var amount := 1 if task.duration_ticks >= 0 else worker.roll_for_area(task.area, rng)
		task.progress = mini(task.required_progress, task.progress + amount)
		# The full amount, even if the cap cut it short.
		events_log.append("Day %d: %s made %d progress on %s" % [day, worker.name, amount, task.name])
		if task.is_complete:
			_finish_task(task, workers)
			# The workers still to come make no draws today.
			return


## Takes the ids nobody has off the task, and returns the workers who are left.
func _drop_missing_workers(task: SimTask) -> Array[Subordinate]:
	var workers: Array[Subordinate] = []
	var ids: Array[String] = []
	for id in task.assigned_subordinates:
		var worker := _find_subordinate(id)
		if worker != null:
			workers.append(worker)
			ids.append(id)
	task.assigned_subordinates = ids
	return workers


## Frees every worker. A paying task pays and goes back to 0. The others stay
## complete, and only a plain one is listed as completed.
func _finish_task(task: SimTask, workers: Array[Subordinate]) -> void:
	for worker in workers:
		worker.current_task = ""
	task.assigned_subordinates.clear()
	var line := "Day %d: Task '%s' completed!" % [day, task.name]
	if task.is_paying:
		resources.add(task.payout_type, task.payout_amount)
		task.progress = 0
		line += " +%d %s." % [task.payout_amount, ResourceStockpile.type_name(task.payout_type)]
	elif not task.is_response:
		completed_tasks.append(task)
	events_log.append(line)


## A paying task that was just finished is back at 0, so it stays. A finished
## response task and tasks that required 0 progress are dropped here without ever
## being listed as completed.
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
