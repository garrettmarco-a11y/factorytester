extends VBoxContainer
## Shows the active tasks, and reports which assignment the player asks for. It
## never changes the game and never judges whether an assignment is allowed.
## The signals of the boxes and the button are connected in
## scenes/ui/tasks_tab.tscn.
## Spec: hub/specs/main-screen.md, rules M8, M9 (except the messages) and M13
## (the Assign button)

## An id is "" if nothing is chosen in its box.
signal assign_requested(subordinate_id: String, task_id: String)

## What the player chose. Kept here because a box forgets its choice when it is
## refilled, and because a chosen task can leave the choices and come back. The
## task name is the last one shown: a later response task has the same id as the
## one before it, but can have another name.
var _subordinate_id: String = ""
var _subordinate_name: String = ""
var _task_id: String = ""
var _task_name: String = ""


## Shows the state of this game. The game is only read, and not kept.
## After game over Assign is disabled, but the boxes can still be used.
func refresh(game: GameState) -> void:
	_refill_box(get_node("%SubordinateBox"), game.subordinates, _subordinate_id, _subordinate_name)
	for task in game.tasks:
		if task.id == _task_id:
			_task_name = task.name
	_refill_box(get_node("%TaskBox"), game.tasks, _task_id, _task_name)
	get_node("%AssignButton").disabled = game.is_game_over()

	var list: Node = get_node("%List")
	for entry in list.get_children():
		list.remove_child(entry)
		entry.free()
	for task in game.tasks:
		list.add_child(_make_entry(task, game.subordinates))


## The choices are subordinates or tasks: anything with an id and a name.
func _refill_box(box: OptionButton, choices: Array, chosen_id: String, chosen_name: String) -> void:
	box.clear()
	var chosen_index := -1
	for choice in choices:
		var index := box.item_count
		box.add_item(choice.name)
		box.set_item_metadata(index, choice.id)
		if choice.id == chosen_id:
			chosen_index = index
	# Also needed for -1: a box chooses its first item by itself.
	box.select(chosen_index)
	if chosen_index == -1:
		box.text = chosen_name


func _make_entry(task: SimTask, subordinates: Array[Subordinate]) -> Control:
	var entry := VBoxContainer.new()
	var name_label := _add_label(entry, "%s (%s)" % [task.name, Subordinate.area_name(task.area)])
	name_label.theme_type_variation = &"NameLabel"

	var progress_row := HBoxContainer.new()
	progress_row.add_theme_constant_override("separation", 10)
	entry.add_child(progress_row)
	var bar := ProgressBar.new()
	# Without its own number a bar has almost no height.
	bar.custom_minimum_size = Vector2(300, 16)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.min_value = 0.0
	bar.max_value = 100.0
	# Before the value, which is rounded to it.
	bar.step = 0.01
	bar.value = task.completion_percentage
	progress_row.add_child(bar)
	_add_label(progress_row, "%d/%d (%.1f%%)" % [
		task.progress, task.required_progress, task.completion_percentage])

	if task.is_paying:
		_add_label(entry, "Pays: %d %s" % [
			task.payout_amount, ResourceStockpile.type_name(task.payout_type)])
	if not task.assigned_subordinates.is_empty():
		var names: Array[String] = []
		for id in task.assigned_subordinates:
			names.append(_subordinate_display_name(id, subordinates))
		_add_label(entry, "Assigned to: " + ", ".join(names))
	if task.description != "":
		_add_label(entry, "Description: " + task.description)
	return entry


func _add_label(parent: Node, text: String) -> Label:
	var label := Label.new()
	label.text = text
	parent.add_child(label)
	return label


## The id itself if nobody has it.
func _subordinate_display_name(id: String, subordinates: Array[Subordinate]) -> String:
	for subordinate in subordinates:
		if subordinate.id == id:
			return subordinate.name
	return id


func _on_subordinate_box_item_selected(index: int) -> void:
	var box: OptionButton = get_node("%SubordinateBox")
	_subordinate_id = box.get_item_metadata(index)
	_subordinate_name = box.get_item_text(index)


func _on_task_box_item_selected(index: int) -> void:
	var box: OptionButton = get_node("%TaskBox")
	_task_id = box.get_item_metadata(index)
	_task_name = box.get_item_text(index)


func _on_assign_button_pressed() -> void:
	assign_requested.emit(_subordinate_id, _task_id)
