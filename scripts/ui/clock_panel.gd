extends HBoxContainer
## Shows the clock and reports button presses. It never changes the clock.
## The button signals are connected in scenes/ui/clock_panel.tscn.
## Spec: hub/specs/main-screen.md, rule M4

signal play_pause_pressed
signal speed_pressed(speed: TickClock.Speed)
signal tick_pressed
signal new_game_pressed

## The button of each speed. The button's text is also the speed's name.
const SPEED_BUTTONS := {
	TickClock.Speed.SLOW: "%SlowButton",
	TickClock.Speed.NORMAL: "%NormalButton",
	TickClock.Speed.FAST: "%FastButton",
}


## Shows the state of this clock. The clock is only read, and not kept.
func refresh(clock: TickClock) -> void:
	var speed_name := "Paused"
	for speed in SPEED_BUTTONS:
		var button: Button = get_node(SPEED_BUTTONS[speed])
		var active: bool = clock.running and clock.speed == speed
		button.disabled = active
		if active:
			speed_name = button.text
	get_node("%PlayPauseButton").text = "Pause" if clock.running else "Play"
	get_node("%SpeedLabel").text = "Speed: " + speed_name


func _on_play_pause_button_pressed() -> void:
	play_pause_pressed.emit()


func _on_slow_button_pressed() -> void:
	speed_pressed.emit(TickClock.Speed.SLOW)


func _on_normal_button_pressed() -> void:
	speed_pressed.emit(TickClock.Speed.NORMAL)


func _on_fast_button_pressed() -> void:
	speed_pressed.emit(TickClock.Speed.FAST)


func _on_tick_button_pressed() -> void:
	tick_pressed.emit()


func _on_new_game_button_pressed() -> void:
	new_game_pressed.emit()
