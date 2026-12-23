extends RefCounted
## Tests T1 to T10 from hub/specs/main-screen.md, under "Clock" (rule M3).
## Each method starting with "test_" returns "" to pass, or a message to fail.

const NONE := TickClock.Speed.NONE
const SLOW := TickClock.Speed.SLOW
const NORMAL := TickClock.Speed.NORMAL
const FAST := TickClock.Speed.FAST


func _running_clock(speed: TickClock.Speed) -> TickClock:
	var clock := TickClock.new()
	clock.set_speed(speed)
	clock.toggle()
	return clock


## Returns "" if the clock has this state, or a message.
func _check_state(label: String, clock: TickClock, speed: TickClock.Speed, running: bool) -> String:
	if clock.speed != speed or clock.running != running:
		return "%s: expected speed %d, running %s; got speed %d, running %s" % [
			label, speed, running, clock.speed, clock.running]
	return ""


## Calls advance once per entry of `steps`, and compares the results in order.
func _check_advance(label: String, clock: TickClock, steps: Array[float], expected: Array[bool]) -> String:
	var got: Array[bool] = []
	for seconds in steps:
		got.append(clock.advance(seconds))
	if got != expected:
		return "%s: advance %s expected %s, got %s" % [label, steps, expected, got]
	return ""


## Returns the first message that is not empty, or "".
func _first_error(errors: Array[String]) -> String:
	for error in errors:
		if error != "":
			return error
	return ""


func test_t1_new_clock_is_paused_with_no_speed() -> String:
	return _check_state("T1", TickClock.new(), NONE, false)


func test_t2_toggle_without_speed_does_nothing() -> String:
	var clock := TickClock.new()
	clock.toggle()
	return _first_error([
		_check_state("T2 after toggle", clock, NONE, false),
		_check_advance("T2", clock, [10.0], [false]),
		_check_state("T2 after advance", clock, NONE, false),
	])


func test_t3_choosing_a_speed_does_not_start_the_clock() -> String:
	var clock := TickClock.new()
	clock.set_speed(SLOW)
	return _first_error([
		_check_state("T3", clock, SLOW, false),
		_check_advance("T3", clock, [10.0], [false]),
	])


func test_t4_slow_ticks_every_two_seconds() -> String:
	return _check_advance("T4", _running_clock(SLOW),
		[1.5, 0.5, 1.5, 0.5], [false, true, false, true])


func test_t5_normal_ticks_after_one_second() -> String:
	return _check_advance("T5", _running_clock(NORMAL), [0.5, 0.5], [false, true])


func test_t6_fast_ticks_after_half_a_second() -> String:
	return _check_advance("T6", _running_clock(FAST), [0.25, 0.25], [false, true])


func test_t7_pause_drops_the_wait() -> String:
	var clock := _running_clock(SLOW)
	var errors: Array[String] = [_check_advance("T7 before pause", clock, [1.5], [false])]
	clock.toggle()
	errors.append(_check_state("T7 paused", clock, SLOW, false))
	errors.append(_check_advance("T7 paused", clock, [5.0], [false]))
	clock.toggle()
	errors.append(_check_state("T7 resumed", clock, SLOW, true))
	errors.append(_check_advance("T7 resumed", clock, [1.5, 0.5], [false, true]))
	return _first_error(errors)


func test_t8_new_speed_restarts_the_wait() -> String:
	var clock := _running_clock(SLOW)
	var errors: Array[String] = [_check_advance("T8 at Slow", clock, [1.5], [false])]
	clock.set_speed(NORMAL)
	errors.append(_check_state("T8 after set_speed", clock, NORMAL, true))
	errors.append(_check_advance("T8 at Normal", clock, [0.5, 0.5], [false, true]))
	return _first_error(errors)


func test_t9_missed_ticks_are_not_made_up() -> String:
	return _check_advance("T9", _running_clock(FAST),
		[10.0, 0.25, 0.25], [true, false, true])


func test_t10_stop_keeps_the_speed() -> String:
	var clock := _running_clock(FAST)
	var errors: Array[String] = [_check_advance("T10 before stop", clock, [0.25], [false])]
	clock.stop()
	errors.append(_check_state("T10 after stop", clock, FAST, false))
	clock.toggle()
	errors.append(_check_state("T10 after toggle", clock, FAST, true))
	errors.append(_check_advance("T10 after toggle", clock, [0.25, 0.25], [false, true]))
	return _first_error(errors)


## Not in the spec: no control can do this. Order 19 sets the default.
func test_choosing_none_while_running_pauses() -> String:
	var clock := _running_clock(FAST)
	clock.set_speed(NONE)
	return _first_error([
		_check_state("NONE while running", clock, NONE, false),
		_check_advance("NONE while running", clock, [10.0], [false]),
	])
