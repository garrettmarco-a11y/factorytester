extends VBoxContainer
## Lists the subordinates: name and injury or current task, dice pools, and need.
## It never changes the game.
## Spec: hub/specs/main-screen.md, rule M7


## Rebuilds the list from this game. The game is only read, and not kept.
func refresh(game: GameState) -> void:
	var list: Node = get_node("%List")
	# queue_free alone would leave the old entries in the list until the frame ends.
	for entry in list.get_children():
		list.remove_child(entry)
		entry.free()
	for subordinate in game.subordinates:
		list.add_child(_make_entry(subordinate, game.tasks))


func _make_entry(subordinate: Subordinate, tasks: Array[SimTask]) -> VBoxContainer:
	var entry := VBoxContainer.new()

	var name_text := subordinate.name
	if subordinate.injured_days > 0:
		var unit := "day" if subordinate.injured_days == 1 else "days"
		name_text += " (Injured: %d %s)" % [subordinate.injured_days, unit]
	elif subordinate.current_task != "":
		name_text += " (Working on: %s)" % _task_name(subordinate.current_task, tasks)
	_add_line(entry, name_text).theme_type_variation = &"NameLabel"

	var pools: Array[String] = []
	for area in Subordinate.GovernanceArea.values():
		pools.append("%s: %s" % [Subordinate.area_name(area), str(subordinate.get_stat(area))])
	_add_line(entry, " | ".join(pools))

	if subordinate.need != "":
		var state := "fulfilled" if subordinate.need_fulfilled else "not fulfilled"
		_add_line(entry, "Need: %s (%s)" % [subordinate.need, state])
	return entry


func _add_line(entry: VBoxContainer, text: String) -> Label:
	var label := Label.new()
	label.text = text
	entry.add_child(label)
	return label


## The display name of the task, or the id itself if no task has it.
func _task_name(id: String, tasks: Array[SimTask]) -> String:
	for task in tasks:
		if task.id == id:
			return task.name
	return id
