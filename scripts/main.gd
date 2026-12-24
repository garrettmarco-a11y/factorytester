extends Control
## The main screen. It turns the player's input and the passing of time into
## calls on the simulation, and shows the result. It holds no rules of the game.
## The signals of the panels and dialogs are connected in scenes/main.tscn.
## Spec: hub/specs/main-screen.md, rules M1, M3, M5, M9 (the messages) and M11

var game: GameState
var clock: TickClock

## Every game uses this one. It is never reseeded.
var _rng: RandomNumberGenerator


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	start(rng)


func _process(delta: float) -> void:
	if clock.advance(delta):
		_tick()


## Makes a new game with this generator and a new clock, and shows them.
func start(rng: RandomNumberGenerator) -> void:
	_rng = rng
	game = GameState.new(_rng)
	clock = TickClock.new()
	_refresh()


func _tick() -> void:
	game.advance_tick()
	_refresh()


## Shows everything, including the tabs that are not open.
func _refresh() -> void:
	for path in ["%StatusPanel", "%ResourcesTab", "%SubordinatesTab", "%TasksTab", "%EventsTab"]:
		get_node(path).refresh(game)
	_refresh_clock_panel()


func _refresh_clock_panel() -> void:
	get_node("%ClockPanel").refresh(clock)


func _show_message(title: String, text: String) -> void:
	var dialog: AcceptDialog = get_node("%MessageDialog")
	dialog.title = title
	dialog.dialog_text = text
	_open(dialog)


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


func _on_clock_panel_play_pause_pressed() -> void:
	clock.toggle()
	_refresh_clock_panel()


func _on_clock_panel_speed_pressed(speed: TickClock.Speed) -> void:
	clock.set_speed(speed)
	_refresh_clock_panel()


## Leaves the clock alone, so the current wait goes on unchanged.
func _on_clock_panel_tick_pressed() -> void:
	_tick()


func _on_clock_panel_new_game_pressed() -> void:
	_open(get_node("%NewGameDialog"))


## Only Yes is connected: No, or closing the question, changes nothing.
func _on_new_game_dialog_confirmed() -> void:
	start(_rng)


func _on_tasks_tab_assign_requested(subordinate_id: String, task_id: String) -> void:
	if subordinate_id == "" or task_id == "":
		_show_message("Assignment", "Please select both a subordinate and a task")
	elif game.assign_subordinate_to_task(subordinate_id, task_id):
		_refresh()
		_show_message("Assignment", "%s assigned to %s" % [
			_display_name(subordinate_id, game.subordinates), _display_name(task_id, game.tasks)])
	else:
		_show_message("Assignment Failed", "Could not assign subordinate to task")
