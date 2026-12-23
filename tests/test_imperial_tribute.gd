extends RefCounted
## Tests T1 to T6 and T8 to T11 of hub/specs/imperial-tribute.md.
## T7 is checked by reading the code.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const PAID_DAY_8 := "Day 8: Imperial tribute of 30 Materials paid."
const MISSED_DAY_8 := "Day 8: WARNING: Failed to pay Imperial tribute! Consequences incoming..."

## For the whole-tick tests, T8 to T11.
const PAID := "Day %d: Imperial tribute of 30 Materials paid."
const MISSED := "Day %d: WARNING: Failed to pay Imperial tribute! Consequences incoming..."
## The results hold for any seed. With seed 26 the first day has an equipment
## malfunction, which takes Materials.
const SEEDS := [1, 2, 3, 26]


func _stockpile(materials: int) -> ResourceStockpile:
	var s := ResourceStockpile.new()
	s.materials = materials
	return s


func _amounts(s: ResourceStockpile) -> Array:
	return [s.materials, s.biologics, s.minerals]


func _fields(t: ImperialTribute) -> Array:
	return [t.days_until_due, t.amount]


## Returns "" if equal, or a message starting with the label.
func _expect(label: String, actual: Variant, expected: Variant) -> String:
	if actual == expected:
		return ""
	return "%s: expected %s, got %s" % [label, str(expected), str(actual)]


func test_t1_starting_values() -> String:
	var first := ImperialTribute.new()
	var error := _expect("T1 start", _fields(first), [7, 30])
	if error != "":
		return error
	first.days_until_due = 3
	first.amount = 99
	return _expect("T1 second object", _fields(ImperialTribute.new()), [7, 30])


func test_t2_countdown() -> String:
	var t := ImperialTribute.new()
	var seen := []
	for i in 7:
		t.count_down()
		seen.append([t.days_until_due, t.is_due()])
	return _expect("T2", seen, [[6, false], [5, false], [4, false], [3, false],
			[2, false], [1, false], [0, true]])


func test_t3_paid_and_missed() -> String:
	# [materials, materials after, days_until_due after, returned line]
	for case in [
		[100, 70, 30, PAID_DAY_8],
		[31, 1, 30, PAID_DAY_8],
		[30, 0, 30, PAID_DAY_8],
		[29, 29, 7, MISSED_DAY_8],
		[0, 0, 7, MISSED_DAY_8],
		[-10, -10, 7, MISSED_DAY_8],
	]:
		var t := ImperialTribute.new()
		t.days_until_due = 0
		var s := _stockpile(case[0])
		var line := t.handle(s, 8)
		var error := _expect("T3 Materials %d" % case[0],
				[line, _amounts(s), _fields(t)],
				[case[3], [case[1], 30, 20], [case[2], 30]])
		if error != "":
			return error
	return ""


func test_t4_counter_below_zero() -> String:
	var t := ImperialTribute.new()
	# [materials, days_until_due after]
	for case in [[30, 30], [29, 7]]:
		t.days_until_due = -3
		var due := t.is_due()
		t.handle(_stockpile(case[0]), 8)
		var error := _expect("T4 Materials %d" % case[0], [due, t.days_until_due], [true, case[1]])
		if error != "":
			return error
	return ""


func test_t5_no_debt() -> String:
	var t := ImperialTribute.new()
	var s := _stockpile(29)
	for day in [8, 15, 22]:
		var missed := t.handle(s, day)
		var error := _expect("T5 day %d" % day, [missed, _amounts(s), _fields(t)],
				["Day %d: WARNING: Failed to pay Imperial tribute! Consequences incoming..." % day,
				[29, 30, 20], [7, 30]])
		if error != "":
			return error
	s.materials = 100
	var paid := t.handle(s, 29)
	return _expect("T5 day 29", [paid, _amounts(s), _fields(t)],
			["Day 29: Imperial tribute of 30 Materials paid.", [70, 30, 20], [30, 30]])


func test_t6_amount_in_text() -> String:
	var t := ImperialTribute.new()
	t.amount = 45
	var s := _stockpile(50)
	var line := t.handle(s, 12)
	return _expect("T6", [line, s.materials],
			["Day 12: Imperial tribute of 45 Materials paid.", 5])


func _new_game(seed_value: int) -> GameState:
	var rng := RandomNumberGenerator.new()
	var state := GameState.new(rng)
	# After construction, which makes draws.
	rng.seed = seed_value
	return state


## Sets Materials before every tick. Returns days_until_due after each tick.
func _run(state: GameState, materials: int, ticks: int) -> Array:
	var counters := []
	for i in ticks:
		state.resources.materials = materials
		state.advance_tick()
		counters.append(state.tribute.days_until_due)
	return counters


func _tribute_lines(state: GameState) -> Array:
	return Array(state.events_log).filter(
			func(line: String) -> bool: return line.contains("tribute"))


func test_t8_always_paid() -> String:
	for seed_value in SEEDS:
		var label := "T8 seed %d " % seed_value
		var state := _new_game(seed_value)
		var counters := _run(state, 1000, 6)
		var error := _expect(label + "lines after 6 ticks", _tribute_lines(state), [])
		if error != "":
			return error
		counters += _run(state, 1000, 64)
		error = _expect(label + "[day, first nine counters, lowest is at least 1, lines]",
				[state.day, counters.slice(0, 9), counters.min() >= 1, _tribute_lines(state)],
				[71, [6, 5, 4, 3, 2, 1, 30, 29, 28], true, [PAID % 8, PAID % 38, PAID % 68]])
		if error != "":
			return error
	return ""


func test_t9_always_missed() -> String:
	for seed_value in SEEDS:
		var state := _new_game(seed_value)
		var counters := _run(state, 0, 21)
		var error := _expect(
				"T9 seed %d [day, first nine counters, lowest is at least 1, lines, amount]" % seed_value,
				[state.day, counters.slice(0, 9), counters.min() >= 1, _tribute_lines(state),
				state.tribute.amount],
				[22, [6, 5, 4, 3, 2, 1, 7, 6, 5], true, [MISSED % 8, MISSED % 15, MISSED % 22], 30])
		if error != "":
			return error
	return ""


func test_t10_paid_after_a_miss() -> String:
	for seed_value in SEEDS:
		var state := _new_game(seed_value)
		_run(state, 0, 13)
		# The tick that starts on day 14 and ends on day 15.
		_run(state, 1000, 1)
		_run(state, 0, 37)
		var error := _expect("T10 seed %d [day, lines, days_until_due]" % seed_value,
				[state.day, _tribute_lines(state), state.tribute.days_until_due],
				[52, [MISSED % 8, PAID % 15, MISSED % 45, MISSED % 52], 7])
		if error != "":
			return error
	return ""


func test_t11_enough_the_day_after() -> String:
	for seed_value in SEEDS:
		var state := _new_game(seed_value)
		_run(state, 0, 7)
		_run(state, 1000, 6)
		var error := _expect("T11 seed %d after 13 ticks [day, lines, days_until_due]" % seed_value,
				[state.day, _tribute_lines(state), state.tribute.days_until_due],
				[14, [MISSED % 8], 1])
		if error != "":
			return error
		_run(state, 1000, 1)
		error = _expect("T11 seed %d lines after 14 ticks" % seed_value,
				_tribute_lines(state), [MISSED % 8, PAID % 15])
		if error != "":
			return error
	return ""
