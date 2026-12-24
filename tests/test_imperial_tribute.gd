extends RefCounted
## Tests T1 to T6 and T8 to T14 of hub/specs/imperial-tribute.md.
## T7 is checked by reading the code.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const PAID_DAY_8 := "Day 8: Imperial tribute of 30 Materials paid."
const MISSED_DAY_8 := "Day 8: WARNING: Failed to pay Imperial tribute! Consequences incoming..."

## For the whole-tick tests, T8 to T11 and T13.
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
	return [t.days_until_due, t.amount, t.failed]


## Returns "" if equal, or a message starting with the label.
func _expect(label: String, actual: Variant, expected: Variant) -> String:
	if actual == expected:
		return ""
	return "%s: expected %s, got %s" % [label, str(expected), str(actual)]


func test_t1_starting_values() -> String:
	var first := ImperialTribute.new()
	var error := _expect("T1 start", _fields(first), [7, 30, false])
	if error != "":
		return error
	first.days_until_due = 3
	first.amount = 99
	first.failed = true
	return _expect("T1 second object", _fields(ImperialTribute.new()), [7, 30, false])


func test_t2_countdown() -> String:
	var t := ImperialTribute.new()
	var seen := []
	for i in 7:
		t.count_down()
		seen.append([t.days_until_due, t.is_due()])
	return _expect("T2", seen, [[6, false], [5, false], [4, false], [3, false],
			[2, false], [1, false], [0, true]])


func test_t3_paid_and_missed() -> String:
	# [materials, materials after, days_until_due after, failed after, returned line]
	for case in [
		[100, 70, 30, false, PAID_DAY_8],
		[31, 1, 30, false, PAID_DAY_8],
		[30, 0, 30, false, PAID_DAY_8],
		[29, 29, 0, true, MISSED_DAY_8],
		[0, 0, 0, true, MISSED_DAY_8],
		[-10, -10, 0, true, MISSED_DAY_8],
	]:
		var t := ImperialTribute.new()
		t.days_until_due = 0
		var s := _stockpile(case[0])
		var line := t.handle(s, 8)
		var error := _expect("T3 Materials %d" % case[0],
				[line, _amounts(s), _fields(t)],
				[case[4], [case[1], 30, 20], [case[2], 30, case[3]]])
		if error != "":
			return error
	return ""


func test_t4_counter_below_zero() -> String:
	# [materials, days_until_due after, failed after]
	for case in [[30, 30, false], [29, -3, true]]:
		var t := ImperialTribute.new()
		t.days_until_due = -3
		var due := t.is_due()
		t.handle(_stockpile(case[0]), 8)
		var error := _expect("T4 Materials %d" % case[0], [due, t.days_until_due, t.failed],
				[true, case[1], case[2]])
		if error != "":
			return error
	return ""


func test_t5_called_again_after_a_miss() -> String:
	var t := ImperialTribute.new()
	t.days_until_due = 0
	var s := _stockpile(29)
	for day in [8, 9]:
		var missed := t.handle(s, day)
		var error := _expect("T5 day %d" % day, [missed, _amounts(s), _fields(t)],
				[MISSED % day, [29, 30, 20], [0, 30, true]])
		if error != "":
			return error
	s.materials = 100
	var paid := t.handle(s, 10)
	return _expect("T5 day 10", [paid, _amounts(s), _fields(t)],
			[PAID % 10, [70, 30, 20], [30, 30, true]])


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


## Sets Materials before every tick. Returns [days_until_due, is_game_over()]
## after each tick.
func _run(state: GameState, materials: int, ticks: int) -> Array:
	var rows := []
	for i in ticks:
		state.resources.materials = materials
		state.advance_tick()
		rows.append([state.tribute.days_until_due, state.is_game_over()])
	return rows


func _tribute_lines(state: GameState) -> Array:
	return Array(state.events_log).filter(
			func(line: String) -> bool: return line.contains("tribute"))


func test_t8_always_paid() -> String:
	for seed_value in SEEDS:
		var label := "T8 seed %d " % seed_value
		var state := _new_game(seed_value)
		var rows := _run(state, 1000, 6)
		var error := _expect(label + "lines after 6 ticks", _tribute_lines(state), [])
		if error != "":
			return error
		rows += _run(state, 1000, 64)
		var always_going := rows.all(func(row: Array) -> bool: return row[0] >= 1 and not row[1])
		error = _expect(label + "[day, first nine rows, counter at least 1 and not over, lines]",
				[state.day, rows.slice(0, 9), always_going, _tribute_lines(state)],
				[71, [[6, false], [5, false], [4, false], [3, false], [2, false], [1, false],
				[30, false], [29, false], [28, false]], true, [PAID % 8, PAID % 38, PAID % 68]])
		if error != "":
			return error
	return ""


func test_t9_always_missed() -> String:
	var expected_rows := [[6, false], [5, false], [4, false], [3, false], [2, false], [1, false]]
	for i in 15:
		expected_rows.append([0, true])
	for seed_value in SEEDS:
		var state := _new_game(seed_value)
		var rows := _run(state, 0, 21)
		var error := _expect("T9 seed %d [day, rows, lines, last line, amount]" % seed_value,
				[state.day, rows, _tribute_lines(state), state.events_log.back(), state.tribute.amount],
				[8, expected_rows, [MISSED % 8], MISSED % 8, 30])
		if error != "":
			return error
	return ""


func test_t10_missing_a_later_tribute() -> String:
	for seed_value in SEEDS:
		var state := _new_game(seed_value)
		var overs := (_run(state, 1000, 36) + _run(state, 0, 11)).map(
				func(row: Array) -> bool: return row[1])
		var error := _expect(
				"T10 seed %d [ticks, first tick over, ticks over, day, days_until_due, lines, last line]" % seed_value,
				[overs.size(), overs.find(true) + 1, overs.count(true), state.day,
				state.tribute.days_until_due, _tribute_lines(state), state.events_log.back()],
				[47, 37, 11, 38, 0, [PAID % 8, MISSED % 38], MISSED % 38])
		if error != "":
			return error
	return ""


func test_t11_enough_after_a_miss() -> String:
	for seed_value in SEEDS:
		var state := _new_game(seed_value)
		_run(state, 0, 7)
		_run(state, 1000, 10)
		var error := _expect(
				"T11 seed %d [day, Materials, days_until_due, over, lines, last line]" % seed_value,
				[state.day, state.resources.materials, state.tribute.days_until_due,
				state.is_game_over(), _tribute_lines(state), state.events_log.back()],
				[8, 1000, 0, true, [MISSED % 8], MISSED % 8])
		if error != "":
			return error
	return ""


func test_t12_when_the_alert_is_on() -> String:
	for days in [4, 3, 2, 1, 0]:
		for materials in [29, 30, 31]:
			var t := ImperialTribute.new()
			t.days_until_due = days
			var s := _stockpile(materials)
			var alert := t.is_low_materials_alert(s)
			var error := _expect("T12 %d days, %d Materials" % [days, materials],
					[alert, _fields(t), _amounts(s)],
					[days == 3 and materials == 29, [days, 30, false], [materials, 30, 20]])
			if error != "":
				return error
	# The alert uses the amount field, not a fixed 30.
	for case in [[41, true], [40, false]]:
		var t := ImperialTribute.new()
		t.days_until_due = 3
		t.amount = case[0]
		var error := _expect("T12 40 Materials, amount %d" % case[0],
				t.is_low_materials_alert(_stockpile(40)), case[1])
		if error != "":
			return error
	return ""


func test_t13_once_per_tribute() -> String:
	for seed_value in SEEDS:
		var state := _new_game(seed_value)
		var alert_ticks := []
		for tick in range(1, 38):
			_run(state, 1000 if tick in [7, 37] else 0, 1)
			if state.tribute.is_low_materials_alert(state.resources):
				alert_ticks.append(tick)
		var error := _expect("T13 seed %d [ticks with an alert, lines]" % seed_value,
				[alert_ticks, _tribute_lines(state)], [[4, 34], [PAID % 8, PAID % 38]])
		if error != "":
			return error
	return ""


func _d6() -> DicePool:
	var pool := DicePool.new()
	pool.dice = [6]
	return pool


func test_t14_judged_when_the_tick_is_complete() -> String:
	# [materials before, materials after, alert]
	for case in [[30, 29, true], [31, 30, false]]:
		var state := GameState.new(RandomNumberGenerator.new())
		state.subordinates = [Subordinate.new("agent", "Test Administrator", _d6(), _d6(), _d6())]
		state.tasks = []
		state.resources.materials = case[0]
		state.tribute.days_until_due = 4
		state.add_task("push", "Last Push", Subordinate.GovernanceArea.LOGISTICS, 1)
		if not state.assign_subordinate_to_task("agent", "push"):
			return "T14: assigning agent to push was refused"
		state.rng.seed = 198
		state.advance_tick()
		var rng_state := state.rng.state
		var alert := state.tribute.is_low_materials_alert(state.resources)
		var error := _expect("T14 Materials %d [after, days_until_due, alert, rng.state is the same]" % case[0],
				[state.resources.materials, state.tribute.days_until_due, alert, state.rng.state == rng_state],
				[case[1], 3, case[2], true])
		if error != "":
			return error
	return ""
