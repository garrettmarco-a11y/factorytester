class_name GameState
extends RefCounted
## The whole simulation. One call to advance_tick moves it forward by one day.
## Between days the player can assign subordinates and call in favours.
## Specs: hub/specs/daily-tick.md (G1 to G8), hub/specs/tasks.md (K3 to K5 and
## K7 to K11), hub/specs/threats.md (H1 to H9) and hub/specs/favours.md (F1 to F9).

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
## Finished plain tasks, in order of completion. A paying or granting task stays
## in `tasks` and starts again, and a finished response task is in neither list.
var completed_tasks: Array[SimTask] = []
## The one threat, or null for none. Between ticks, `tasks` holds a response task
## exactly when this is set.
var threat: Threat = null
## Days of task work still to come on which paying tasks stand still.
var frozen_days: int = 0
## Days informants stay active, today included. They are active while it is above 0.
var informant_days: int = 0
## Favours banked with the soldiers of the garrison.
var soldiers_favours: int = 0
## Favours banked with the noble houses.
var nobles_favours: int = 0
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
## A response task must have no payout and no duration. A grant other than NONE
## makes it a granting task, which must have no payout and not be a response task.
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
	grant: SimTask.Grant = SimTask.Grant.NONE,
) -> void:
	tasks.append(SimTask.new(id, name, area, required_progress, description, duration_ticks,
			payout_type, payout_amount, is_response, grant))


## Whether a task with this id is in `tasks`. Does not look at `completed_tasks`.
func has_task(id: String) -> bool:
	for task in tasks:
		if task.id == id:
			return true
	return false


## Returns false and changes nothing if either is unknown, if the subordinate is
## injured, if the task is complete, if the subordinate has another task and this
## is not the response task, if the task wins favours and that faction's bank is
## full, or if the task is plain and someone else is on it.
## Paying tasks, granting tasks and the response task take any number of
## subordinates. A busy subordinate is moved to the response task; the task they
## leave keeps its progress and other workers.
## Repeating an existing assignment returns true and changes nothing, unless the
## bank is full.
func assign_subordinate_to_task(subordinate_id: String, task_id: String) -> bool:
	var subordinate := _find_subordinate(subordinate_id)
	if subordinate == null or subordinate.is_injured:
		return false
	var task := _find_open_task(task_id)
	if task == null:
		return false
	var is_busy_elsewhere := subordinate.current_task != "" and subordinate.current_task != task_id
	if is_busy_elsewhere and not task.is_response:
		return false
	if _is_bank_full(task.grant):
		return false
	var already_assigned := task.assigned_subordinates.has(subordinate_id)
	var is_shared := task.is_paying or task.is_response or task.grant != SimTask.Grant.NONE
	if not is_shared and not task.assigned_subordinates.is_empty() and not already_assigned:
		return false
	if is_busy_elsewhere:
		_take_off_task(subordinate)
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


## Whether call_in_garrison() would be accepted. A riot that has broken out counts
## as a threat.
func can_call_in_garrison() -> bool:
	return not is_game_over() and soldiers_favours > 0 and threat != null


## Uses a soldiers' favour to make progress on the response task. If that finishes
## it, the threat ends at once, not in the next tick. Returns false and changes
## nothing if it cannot be called in. Makes no draws.
func call_in_garrison() -> bool:
	if not can_call_in_garrison():
		return false
	soldiers_favours -= 1
	var task := _find_response_task()
	# The full amount, even if the cap cuts it short.
	events_log.append("Day %d: A soldiers' favour was called in. The garrison made %d progress on %s."
			% [day, Balance.GARRISON_RESPONSE, task.name])
	task.progress = mini(task.required_progress, task.progress + Balance.GARRISON_RESPONSE)
	if task.is_complete:
		_finish_task(task)
		_remove_response_task()
		_add_garrison_task()
	return true


## Whether call_in_tribute_delay() would be accepted. Each tribute can be delayed
## only once.
func can_call_in_tribute_delay() -> bool:
	return not is_game_over() and nobles_favours > 0 and not tribute.is_delayed


## Uses a nobles' favour to put the tribute off. Returns false and changes nothing
## if it cannot be called in. Makes no draws.
func call_in_tribute_delay() -> bool:
	if not can_call_in_tribute_delay():
		return false
	nobles_favours -= 1
	tribute.delay()
	events_log.append("Day %d: A nobles' favour was called in. The tribute is due %s later."
			% [day, _days_text(Balance.TRIBUTE_DELAY_DAYS)])
	return true


## Whether call_in_tribute_hold() would be accepted. Only one hold can wait at a
## time.
func can_call_in_tribute_hold() -> bool:
	return not is_game_over() and nobles_favours > 0 and not tribute.is_held


## Uses a nobles' favour to keep the next payment from raising the amount. Returns
## false and changes nothing if it cannot be called in. Makes no draws.
func call_in_tribute_hold() -> bool:
	if not can_call_in_tribute_hold():
		return false
	nobles_favours -= 1
	tribute.hold()
	events_log.append("Day %d: A nobles' favour was called in. The next tribute paid will not make the amount grow."
			% day)
	return true


## One day. The order of the steps is fixed by rule G4: it decides the order of
## the draws, of the log lines and of the tasks that arrive. A famine or a failed
## tribute ends the day at once. Does nothing once the game is over.
func advance_tick() -> void:
	if is_game_over():
		return
	day += 1
	tribute.count_down()
	# Before task work, which can set the full count again.
	if informant_days > 0:
		informant_days -= 1
	for subordinate in subordinates:
		subordinate.recover_one_day()
	var had_threat := threat != null
	for task in tasks:
		_work_task(task)
	_remove_complete_tasks()
	if had_threat and threat == null:
		_add_garrison_task()
	# After all the work, so that the whole day was frozen.
	if frozen_days > 0:
		frozen_days -= 1
	resources.generate_daily(rng)
	events_log.append_array(population.eat(resources, day))
	if is_game_over():
		return
	_advance_threat()
	if tribute.is_due():
		events_log.append(tribute.handle(resources, day))
		if is_game_over():
			return
		_add_nobles_task()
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


## Arrives when a threat forms.
func _add_informants_task() -> void:
	_add_granting_task("informants", "Informant Network", Balance.INFORMANT_PROGRESS,
			"Build a web of informants who warn of threats sooner", SimTask.Grant.INFORMANTS)


## Arrives when a threat is over, however it ended.
func _add_garrison_task() -> void:
	_add_granting_task("garrison", "Court the Garrison", Balance.GARRISON_PROGRESS,
			"Win a favour from the soldiers of the garrison", SimTask.Grant.SOLDIERS_FAVOUR)


## Arrives when a tribute is paid.
func _add_nobles_task() -> void:
	_add_granting_task("nobles", "Court the Noble Houses", Balance.NOBLES_PROGRESS,
			"Win a favour from the noble houses", SimTask.Grant.NOBLES_FAVOUR)


## Adds the task and logs its arrival (rule F2). Does nothing if it is already
## there, so each one arrives only once. Never call it while looping over `tasks`.
func _add_granting_task(
	id: String,
	name: String,
	required_progress: int,
	description: String,
	grant: SimTask.Grant,
) -> void:
	if has_task(id):
		return
	add_task(id, name, Subordinate.GovernanceArea.INTELLIGENCE, required_progress, description,
			-1, -1, 0, false, grant)
	events_log.append("Day %d: NEW TASK: %s is now available." % [day, name])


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
			_finish_task(task)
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


## Frees every worker. A paying task pays and goes back to 0, and a granting task
## gives what it grants and goes back to 0. The others stay complete: a plain one
## is listed as completed, and the response task ends the threat.
func _finish_task(task: SimTask) -> void:
	_free_workers(task)
	var line := "Day %d: Task '%s' completed!" % [day, task.name]
	if task.is_paying:
		resources.add(task.payout_type, task.payout_amount)
		task.progress = 0
		line += " +%d %s." % [task.payout_amount, ResourceStockpile.type_name(task.payout_type)]
	elif task.grant != SimTask.Grant.NONE:
		task.progress = 0
		line += " " + _give_grant(task)
	elif not task.is_response:
		completed_tasks.append(task)
	events_log.append(line)
	if task.is_response:
		_end_threat()


## Gives what a finished granting task grants. Returns the end of its log line.
func _give_grant(task: SimTask) -> String:
	match task.grant:
		SimTask.Grant.INFORMANTS:
			# Set, not added to.
			informant_days = Balance.INFORMANT_DAYS
			return "Informants are active for %s." % _days_text(informant_days)
		SimTask.Grant.SOLDIERS_FAVOUR:
			soldiers_favours += 1
			return "+1 soldiers' favour."
		SimTask.Grant.NOBLES_FAVOUR:
			nobles_favours += 1
			task.required_progress += Balance.NOBLES_PROGRESS_GROWTH
			return "+1 nobles' favour."
	return ""


## Always false for a grant that is not a favour.
func _is_bank_full(grant: SimTask.Grant) -> bool:
	match grant:
		SimTask.Grant.SOLDIERS_FAVOUR:
			return soldiers_favours >= Balance.FAVOUR_LIMIT
		SimTask.Grant.NOBLES_FAVOUR:
			return nobles_favours >= Balance.FAVOUR_LIMIT
	return false


func _free_workers(task: SimTask) -> void:
	for id in task.assigned_subordinates:
		var worker := _find_subordinate(id)
		if worker != null:
			worker.current_task = ""
	task.assigned_subordinates.clear()


## The task keeps its progress and its other workers. Does nothing for someone
## who has no task.
func _take_off_task(subordinate: Subordinate) -> void:
	for task in tasks:
		if task.id == subordinate.current_task:
			task.assigned_subordinates.erase(subordinate.id)
	subordinate.current_task = ""


## The response task was finished: the threat is averted, or the riot put down.
func _end_threat() -> void:
	if threat.riot_days > 0:
		_log_threat("was put down after %s." % _days_text(threat.riot_days))
	else:
		_log_threat("was averted.")
	threat = null


## A paying or granting task that was just finished is back at 0, so it stays. A
## finished response task and tasks that required 0 progress are dropped here
## without ever being listed as completed.
func _remove_complete_tasks() -> void:
	var remaining: Array[SimTask] = []
	for task in tasks:
		if not task.is_complete:
			remaining.append(task)
	tasks = remaining


## The day's threat step (rule H1). It does exactly one thing: check for a new
## threat, count down to the strike, or let a riot go on.
func _advance_threat() -> void:
	if threat == null:
		_check_for_threat()
		return
	if threat.riot_days == 0:
		threat.days_left -= 1
		if threat.days_left > 0:
			return
		if threat.kind != Threat.Kind.RIOT:
			_strike_with_raid()
			return
		_log_threat("has broken out.")
	threat.riot_days += 1
	_apply_riot_effect()


func _check_for_threat() -> void:
	# Today's meal has already set hungry_days, so "hungry" means today.
	threat = Threat.form(rng, population.hungry_days > 0, informant_days > 0)
	if threat == null:
		return
	events_log.append("Day %d: THREAT: A %s is forming. It strikes in %s."
			% [day, threat.full_name(), _days_text(threat.days_left)])
	_add_response_task()
	_add_informants_task()


func _add_response_task() -> void:
	var task_name := ""
	var description := ""
	match threat.kind:
		Threat.Kind.GANG_RAID:
			task_name = "Stop the Gang Raid"
			description = "Hunt down the underhive gang before it raids the Biologics stores"
		Threat.Kind.BANDIT_RAID:
			task_name = "Stop the Bandit Raid"
			description = "Drive off the outland bandits before they raid the Materials stores"
		Threat.Kind.RIOT:
			task_name = "Put Down the Riot"
			description = "Restore order in the streets"
	var required := Balance.RESPONSE_PROGRESS_LARGE if threat.is_large else Balance.RESPONSE_PROGRESS_SMALL
	add_task("response", task_name, Subordinate.GovernanceArea.SECURITY, required, description,
			-1, -1, 0, true)


## The raid takes what it can and is gone, along with its task.
func _strike_with_raid() -> void:
	var type := ResourceStockpile.ResourceType.MATERIALS
	if threat.kind == Threat.Kind.GANG_RAID:
		type = ResourceStockpile.ResourceType.BIOLOGICS
	var most := Balance.RAID_LOSS_LARGE if threat.is_large else Balance.RAID_LOSS_SMALL
	var taken := resources.take_up_to(type, most)
	_log_threat("struck and took %d %s." % [taken, ResourceStockpile.type_name(type)])
	threat = null
	_remove_response_task()
	_add_garrison_task()


## Frees everyone still on it. It is not listed as completed.
func _remove_response_task() -> void:
	var remaining: Array[SimTask] = []
	for task in tasks:
		if task.is_response:
			_free_workers(task)
		else:
			remaining.append(task)
	tasks = remaining


## One day of riot (rule H7): a single draw chooses exactly one effect.
func _apply_riot_effect() -> void:
	var roll := rng.randf()
	if roll < Balance.RIOT_FOOD_SHARE:
		_destroy_food()
	elif roll < Balance.RIOT_FOOD_SHARE + Balance.RIOT_FREEZE_SHARE:
		# Set, not added to. It covers the next day's work.
		frozen_days = Balance.FREEZE_DAYS
		events_log.append("Day %d: The riot froze work. Paying tasks will not advance tomorrow." % day)
	else:
		_injure_someone()


func _destroy_food() -> void:
	var first_day := Balance.RIOT_FOOD_LARGE if threat.is_large else Balance.RIOT_FOOD_SMALL
	var most := first_day + Balance.RIOT_FOOD_GROWTH * (threat.riot_days - 1)
	var taken := resources.take_up_to(ResourceStockpile.ResourceType.BIOLOGICS, most)
	events_log.append("Day %d: The riot destroyed %d %s."
			% [day, taken, ResourceStockpile.type_name(ResourceStockpile.ResourceType.BIOLOGICS)])


## Destroys food instead, without another draw, if everyone is already injured.
func _injure_someone() -> void:
	var uninjured: Array[Subordinate] = []
	for subordinate in subordinates:
		if not subordinate.is_injured:
			uninjured.append(subordinate)
	if uninjured.is_empty():
		_destroy_food()
		return
	var victim := uninjured[rng.randi_range(0, uninjured.size() - 1)]
	_take_off_task(victim)
	victim.injure()
	events_log.append("Day %d: The riot injured %s, who cannot be assigned for %s."
			% [day, victim.name, _days_text(victim.injured_days)])


## Logs "The <size> <threat> " and then this.
func _log_threat(what_happened: String) -> void:
	events_log.append("Day %d: The %s %s" % [day, threat.full_name(), what_happened])


func _days_text(days: int) -> String:
	return "1 day" if days == 1 else "%d days" % days


func _find_subordinate(id: String) -> Subordinate:
	for subordinate in subordinates:
		if subordinate.id == id:
			return subordinate
	return null


## The one response task, or null if there is no threat.
func _find_response_task() -> SimTask:
	for task in tasks:
		if task.is_response:
			return task
	return null


func _find_open_task(id: String) -> SimTask:
	for task in tasks:
		if task.id == id and not task.is_complete:
			return task
	return null
