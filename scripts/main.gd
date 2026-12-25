extends Control
## The main screen. It turns the player's input and the passing of time into
## calls on the simulation, and shows the result. It holds no rules of the game.
## The signals of the panels and dialogs are connected in scenes/main.tscn.
## Spec: hub/specs/main-screen.md, rules M1, M3, M5, M9 (the messages), M11 and
## M13 to M17

## What the game-over message says, for each way to lose.
const GAME_OVER_TEXTS := {
	GameState.GameOverCause.TRIBUTE:
		"The Imperial tribute was not paid. The game is over. Press New Game to play again.",
	GameState.GameOverCause.FAMINE:
		"The city starved. The game is over. Press New Game to play again.",
}

var game: GameState
var clock: TickClock

## Every game uses this one. It is never reseeded.
var _rng: RandomNumberGenerator
## The messages not shown yet, oldest first, each as [title, text].
var _waiting_messages: Array[Array] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	start(rng)


func _process(delta: float) -> void:
	if clock.advance(delta):
		_tick()


## Makes a new game with this generator and a new clock, and shows them.
## Messages still waiting are about the old game, so they are thrown away.
func start(rng: RandomNumberGenerator) -> void:
	_rng = rng
	game = GameState.new(_rng)
	clock = TickClock.new()
	_waiting_messages.clear()
	_refresh()


## Shows the oldest waiting message, unless a window is open. Also called, one
## step later, whenever a dialog opens or closes: see scenes/main.tscn.
func show_waiting_message() -> void:
	var dialog: AcceptDialog = get_node("%MessageDialog")
	if _waiting_messages.is_empty() or dialog.visible or get_node("%NewGameDialog").visible:
		return
	var message: Array = _waiting_messages.pop_front()
	dialog.title = message[0]
	dialog.dialog_text = message[1]
	_open(dialog)


## The only place that asks for the alert. It comes when the countdown reaches 3
## days, so it comes a second time for a tribute that was delayed. The alert can be
## due on the day the city starves. It is left out then, as no tribute will be
## collected any more.
func _tick() -> void:
	game.advance_tick()
	var game_over := game.is_game_over()
	var low_materials := game.tribute.is_low_materials_alert(game.resources)
	if game_over or low_materials:
		clock.stop()
	_refresh()
	if game_over:
		_add_message("Game Over", GAME_OVER_TEXTS[game.game_over_cause()])
	elif low_materials:
		_add_message("Low Materials",
			"The Imperial tribute is due in %d days. It needs %d Materials, and you have %d." % [
				game.tribute.days_until_due, game.tribute.amount, game.resources.materials])


## Shows everything, including the tabs that are not open.
func _refresh() -> void:
	for path in ["%StatusPanel", "%ResourcesTab", "%SubordinatesTab", "%TasksTab", "%EventsTab"]:
		get_node(path).refresh(game)
	_refresh_clock_panel()


func _refresh_clock_panel() -> void:
	get_node("%ClockPanel").refresh(clock, game.is_game_over())


## Every message goes through here, so that none replaces another.
func _add_message(title: String, text: String) -> void:
	_waiting_messages.append([title, text])
	show_waiting_message()


## A window cannot be opened outside the tree, which is where the tests run.
func _open(dialog: Window) -> void:
	if is_inside_tree():
		dialog.popup_centered()


## The choices are subordinates or tasks: anything with an id and a name.
func _display_name(id: String, choices: Array) -> String:
	for choice in choices:
		if choice.id == id:
			return choice.name
	return id


## Why the simulation refused this assignment. Only call it after a refusal: the
## injury and the full bank choose the words, and never whether an assignment is
## allowed. The injury comes first.
func _refusal_text(subordinate_id: String, task_id: String) -> String:
	for subordinate in game.subordinates:
		if subordinate.id == subordinate_id and subordinate.injured_days > 0:
			var unit := "day" if subordinate.injured_days == 1 else "days"
			return "%s is injured and cannot be assigned for %d %s" % [
				subordinate.name, subordinate.injured_days, unit]
	for task in game.tasks:
		if task.id == task_id:
			var faction := _full_bank_faction(task.grant)
			if faction != "":
				return "%s cannot be assigned while the bank of %s favours is full" % [task.name, faction]
	return "Could not assign subordinate to task"


## The faction whose favour this grant is, if its bank is full. Otherwise "".
func _full_bank_faction(grant: SimTask.Grant) -> String:
	match grant:
		SimTask.Grant.SOLDIERS_FAVOUR:
			return "soldiers'" if game.soldiers_favours >= Balance.FAVOUR_LIMIT else ""
		SimTask.Grant.NOBLES_FAVOUR:
			return "nobles'" if game.nobles_favours >= Balance.FAVOUR_LIMIT else ""
	return ""


# After game over the presses below are ignored, except New Game.

func _on_clock_panel_play_pause_pressed() -> void:
	if game.is_game_over():
		return
	clock.toggle()
	_refresh_clock_panel()


func _on_clock_panel_speed_pressed(speed: TickClock.Speed) -> void:
	if game.is_game_over():
		return
	clock.set_speed(speed)
	_refresh_clock_panel()


## Leaves the clock alone, so the current wait goes on unchanged.
func _on_clock_panel_tick_pressed() -> void:
	if game.is_game_over():
		return
	_tick()


func _on_clock_panel_new_game_pressed() -> void:
	_open(get_node("%NewGameDialog"))


## Only Yes is connected: No, or closing the question, changes nothing.
func _on_new_game_dialog_confirmed() -> void:
	start(_rng)


# Calling a favour in needs no message: the panel and the log show the result.
# The clock is left alone. A refused call changes nothing, so nothing is refreshed.

func _on_status_panel_garrison_pressed() -> void:
	if game.is_game_over():
		return
	if game.call_in_garrison():
		_refresh()


func _on_status_panel_delay_pressed() -> void:
	if game.is_game_over():
		return
	if game.call_in_tribute_delay():
		_refresh()


func _on_status_panel_hold_pressed() -> void:
	if game.is_game_over():
		return
	if game.call_in_tribute_hold():
		_refresh()


func _on_tasks_tab_assign_requested(subordinate_id: String, task_id: String) -> void:
	if game.is_game_over():
		return
	if subordinate_id == "" or task_id == "":
		_add_message("Assignment", "Please select both a subordinate and a task")
	elif game.assign_subordinate_to_task(subordinate_id, task_id):
		_refresh()
		_add_message("Assignment", "%s assigned to %s" % [
			_display_name(subordinate_id, game.subordinates), _display_name(task_id, game.tasks)])
	else:
		_add_message("Assignment Failed", _refusal_text(subordinate_id, task_id))
