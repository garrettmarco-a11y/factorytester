class_name TickClock
extends RefCounted
## Decides when the next automatic tick is due. It knows nothing about the game.
## Time comes only from advance().
## Spec: hub/specs/main-screen.md, rule M3

enum Speed { NONE, SLOW, NORMAL, FAST }

## Seconds to wait before each tick. NONE has no entry: it never ticks.
const INTERVALS := {
	Speed.SLOW: 2.0,
	Speed.NORMAL: 1.0,
	Speed.FAST: 0.5,
}

## The chosen speed. Change it with set_speed().
var speed: Speed = Speed.NONE
## Whether the clock is running. Change it with toggle() or stop().
var running: bool = false

## Seconds waited so far towards the next tick.
var _waited := 0.0


## Chooses a speed. A running clock keeps running and starts a new full wait,
## except that choosing NONE pauses it.
func set_speed(new_speed: Speed) -> void:
	speed = new_speed
	_waited = 0.0
	if speed == Speed.NONE:
		running = false


## Plays or pauses. Does nothing while no speed is chosen.
func toggle() -> void:
	if running:
		stop()
	elif speed != Speed.NONE:
		running = true


## Pauses and throws away the current wait. The speed is kept.
func stop() -> void:
	running = false
	_waited = 0.0


## Adds time to the wait. Returns true when a tick is due, and then starts a new
## wait from zero, so a late call gives one tick and missed ticks are not made up.
func advance(seconds: float) -> bool:
	if not running:
		return false
	_waited += seconds
	if _waited < INTERVALS[speed]:
		return false
	_waited = 0.0
	return true
