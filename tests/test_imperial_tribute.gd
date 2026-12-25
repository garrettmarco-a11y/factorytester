extends RefCounted
## Tests T1 to T6 and T8 to T20 of hub/specs/imperial-tribute.md.
## T7 is checked by reading the code.
## Each method starting with "test_" returns "" to pass, or a message to fail.

## The day, then the amount just paid.
const PAID := "Day %d: Imperial tribute of %d Materials paid."
const MISSED := "Day %d: WARNING: Failed to pay Imperial tribute! Consequences incoming..."
## For the whole-tick tests. The results hold for any seed. With seed 26 a riot
## breaks out and never ends. With the others bandit raids take Materials, with
## seed 176 on two days on which a tribute is due.
const SEEDS := [1, 2, 3, 26, 176]


func _stockpile(materials: int) -> ResourceStockpile:
	var s := ResourceStockpile.new()
	s.materials = materials
	return s


func _amounts(s: ResourceStockpile) -> Array:
	return [s.materials, s.biologics, s.minerals]


func _fields(t: ImperialTribute) -> Array:
	return [t.days_until_due, t.amount, t.failed]


## The spec's "Fields" of Stage D.
func _calls(t: ImperialTribute) -> Array:
	return [t.is_delayed, t.is_held]


## Returns "" if equal, or a message starting with the label.
func _expect(label: String, actual: Variant, expected: Variant) -> String:
	if actual == expected:
		return ""
	return "%s: expected %s, got %s" % [label, str(expected), str(actual)]


func test_t1_starting_values() -> String:
	var error := _expect("T1 [first days, first amount, interval, growth, delay]",
			[Balance.FIRST_TRIBUTE_DAYS, Balance.FIRST_TRIBUTE_AMOUNT,
			Balance.TRIBUTE_INTERVAL, Balance.TRIBUTE_GROWTH, Balance.TRIBUTE_DELAY_DAYS],
			[7, 30, 10, 10, 5])
	if error != "":
		return error
	var first := ImperialTribute.new()
	error = _expect("T1 start", _fields(first) + _calls(first), [7, 30, false, false, false])
	if error != "":
		return error
	first.days_until_due = 3
	first.amount = 99
	first.failed = true
	first.is_delayed = true
	first.is_held = true
	var second := ImperialTribute.new()
	return _expect("T1 second object", _fields(second) + _calls(second), [7, 30, false, false, false])


func test_t2_countdown() -> String:
	var t := ImperialTribute.new()
	var seen := []
	for i in 7:
		t.count_down()
		seen.append([t.days_until_due, t.is_due()])
	return _expect("T2", seen, [[6, false], [5, false], [4, false], [3, false],
			[2, false], [1, false], [0, true]])


## Calls handle with these Materials. `row` is [materials, materials after,
## days_until_due after, amount after, failed after, returned line].
func _check_handle(label: String, t: ImperialTribute, day: int, row: Array) -> String:
	var s := _stockpile(row[0])
	var line := t.handle(s, day)
	return _expect("%s, Materials %d" % [label, row[0]], [line, _amounts(s), _fields(t)],
			[row[5], [row[1], 30, 20], [row[2], row[3], row[4]]])


func test_t3_paid_and_missed() -> String:
	for row in [
		[100, 70, 10, 40, false, PAID % [8, 30]],
		[31, 1, 10, 40, false, PAID % [8, 30]],
		[30, 0, 10, 40, false, PAID % [8, 30]],
		[29, 29, 0, 30, true, MISSED % 8],
		[0, 0, 0, 30, true, MISSED % 8],
		[-10, -10, 0, 30, true, MISSED % 8],
	]:
		var t := ImperialTribute.new()
		t.days_until_due = 0
		var error := _check_handle("T3 first tribute", t, 8, row)
		if error != "":
			return error

	for row in [
		[100, 60, 10, 50, false, PAID % [18, 40]],
		[41, 1, 10, 50, false, PAID % [18, 40]],
		[40, 0, 10, 50, false, PAID % [18, 40]],
		[39, 39, 0, 40, true, MISSED % 18],
		[30, 30, 0, 40, true, MISSED % 18],
		[0, 0, 0, 40, true, MISSED % 18],
	]:
		var t := ImperialTribute.new()
		t.days_until_due = 0
		t.handle(_stockpile(30), 8)
		var due := []
		for i in 10:
			t.count_down()
			due.append(t.is_due())
		var error := _expect("T3 second tribute, [tick it is due, ticks it is due]",
				[due.find(true) + 1, due.count(true)], [10, 1])
		if error == "":
			error = _check_handle("T3 second tribute", t, 18, row)
		if error != "":
			return error
	return ""


func test_t4_counter_below_zero() -> String:
	# [materials, days_until_due after, amount after, failed after]
	for case in [[30, 10, 40, false], [29, -3, 30, true]]:
		var t := ImperialTribute.new()
		t.days_until_due = -3
		var due := t.is_due()
		t.handle(_stockpile(case[0]), 8)
		var error := _expect("T4 Materials %d" % case[0], [due, _fields(t)],
				[true, [case[1], case[2], case[3]]])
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
			[PAID % [10, 30], [70, 30, 20], [10, 40, true]])


func test_t6_amount_in_text() -> String:
	var t := ImperialTribute.new()
	t.amount = 45
	var s := _stockpile(105)
	var first := [t.handle(s, 12), s.materials, t.amount]
	var second := [t.handle(s, 22), s.materials, t.amount]
	return _expect("T6 [line, Materials, amount] twice", [first, second], [
		["Day 12: Imperial tribute of 45 Materials paid.", 60, 55],
		["Day 22: Imperial tribute of 55 Materials paid.", 5, 65],
	])


func _new_game(seed_value: int) -> GameState:
	var rng := RandomNumberGenerator.new()
	var state := GameState.new(rng)
	# After construction, which makes draws.
	rng.seed = seed_value
	return state


## Before every tick, sets Materials, and Biologics so that no day is hungry.
## Returns [days_until_due, amount, is_game_over()] after each tick.
func _run(state: GameState, materials: int, ticks: int) -> Array:
	var rows := []
	for i in ticks:
		state.resources.materials = materials
		state.resources.biologics = 1000
		state.advance_tick()
		rows.append([state.tribute.days_until_due, state.tribute.amount, state.is_game_over()])
	return rows


func _tribute_lines(state: GameState) -> Array:
	return Array(state.events_log).filter(
			func(line: String) -> bool: return line.contains("tribute"))


## The tribute lines of T8 and T13.
const FOUR_PAID := [
	"Day 8: Imperial tribute of 30 Materials paid.",
	"Day 18: Imperial tribute of 40 Materials paid.",
	"Day 28: Imperial tribute of 50 Materials paid.",
	"Day 38: Imperial tribute of 60 Materials paid.",
]


func test_t8_always_paid() -> String:
	var expected_rows := []
	# [first days_until_due, last days_until_due, amount]
	for part in [[6, 1, 30], [10, 1, 40], [10, 1, 50], [10, 1, 60], [10, 7, 70]]:
		for days in range(part[0], part[1] - 1, -1):
			expected_rows.append([days, part[2], false])
	for seed_value in SEEDS:
		var label := "T8 seed %d " % seed_value
		var state := _new_game(seed_value)
		var rows := _run(state, 1000, 6)
		var error := _expect(label + "lines after 6 ticks", _tribute_lines(state), [])
		if error != "":
			return error
		rows += _run(state, 1000, 34)
		error = _expect(label + "[day, rows, lines]", [state.day, rows, _tribute_lines(state)],
				[41, expected_rows, FOUR_PAID])
		if error != "":
			return error
	return ""


func test_t9_always_missed() -> String:
	var expected_rows := []
	for days in [6, 5, 4, 3, 2, 1]:
		expected_rows.append([days, 30, false])
	for i in 15:
		expected_rows.append([0, 30, true])
	for seed_value in SEEDS:
		var state := _new_game(seed_value)
		var rows := _run(state, 0, 21)
		var error := _expect("T9 seed %d [day, rows, lines, last line, cause]" % seed_value,
				[state.day, rows, _tribute_lines(state), state.events_log.back(), state.game_over_cause()],
				[8, expected_rows, [MISSED % 8], MISSED % 8, GameState.GameOverCause.TRIBUTE])
		if error != "":
			return error
	return ""


func test_t10_missing_a_later_tribute() -> String:
	for seed_value in SEEDS:
		var state := _new_game(seed_value)
		var overs := (_run(state, 1000, 26) + _run(state, 0, 11)).map(
				func(row: Array) -> bool: return row[2])
		var error := _expect(
				"T10 seed %d [ticks, first tick over, ticks over, day, fields, cause, lines, last line]" % seed_value,
				[overs.size(), overs.find(true) + 1, overs.count(true), state.day, _fields(state.tribute),
				state.game_over_cause(), _tribute_lines(state), state.events_log.back()],
				[37, 27, 11, 28, [0, 50, true], GameState.GameOverCause.TRIBUTE,
				[PAID % [8, 30], PAID % [18, 40], MISSED % 28], MISSED % 28])
		if error != "":
			return error
	return ""


func test_t11_enough_after_a_miss() -> String:
	for seed_value in SEEDS:
		var state := _new_game(seed_value)
		_run(state, 0, 7)
		_run(state, 1000, 10)
		var error := _expect(
				"T11 seed %d [day, Materials, fields, over, lines, last line]" % seed_value,
				[state.day, state.resources.materials, _fields(state.tribute),
				state.is_game_over(), _tribute_lines(state), state.events_log.back()],
				[8, 1000, [0, 30, true], true, [MISSED % 8], MISSED % 8])
		if error != "":
			return error
	return ""


func test_t12_when_the_alert_is_on() -> String:
	for amount in [30, 40]:
		for days in [4, 3, 2, 1, 0]:
			for materials in [amount - 1, amount, amount + 1]:
				var t := ImperialTribute.new()
				t.days_until_due = days
				t.amount = amount
				var s := _stockpile(materials)
				var alert := t.is_low_materials_alert(s)
				var error := _expect("T12 amount %d, %d days, %d Materials" % [amount, days, materials],
						[alert, _fields(t), _amounts(s)],
						[days == 3 and materials < amount, [days, amount, false], [materials, 30, 20]])
				if error != "":
					return error
	return ""


func test_t13_once_per_tribute() -> String:
	# [Materials short of the amount after each tick, ticks with an alert]
	for case in [[1, [4, 14, 24, 34]], [0, []]]:
		for seed_value in SEEDS:
			var state := _new_game(seed_value)
			var alert_ticks := []
			for tick in range(1, 38):
				_run(state, 1000, 1)
				state.resources.materials = state.tribute.amount - case[0]
				if state.tribute.is_low_materials_alert(state.resources):
					alert_ticks.append(tick)
			var error := _expect("T13 %d short, seed %d [ticks with an alert, lines]" % [case[0], seed_value],
					[alert_ticks, _tribute_lines(state)], [case[1], FOUR_PAID])
			if error != "":
				return error
	return ""


func test_t14_judged_when_the_tick_is_complete() -> String:
	var raid := [
		"Day 2: THREAT: A small outland bandit raid is forming. It strikes in 3 days.",
		"Day 2: NEW TASK: Informant Network is now available.",
		"Day 5: The small outland bandit raid struck and took 15 Materials.",
		"Day 5: NEW TASK: Court the Garrison is now available.",
	]
	# [seed, amount, Materials before the fourth tick, Materials after it, alert, log]
	for case: Array in [
		[85, 30, 41, 29, true, raid],
		[85, 30, 42, 30, false, raid],
		[85, 40, 51, 39, true, raid],
		[85, 40, 52, 40, false, raid],
		[3, 30, 26, 29, true, []],
		[3, 30, 27, 30, false, []],
		[3, 40, 36, 39, true, []],
		[3, 40, 37, 40, false, []],
	]:
		var state := _new_game(case[0])
		state.tribute.amount = case[1]
		for tick in range(1, 5):
			state.resources.materials = case[2] if tick == 4 else 1000
			state.resources.biologics = 1000
			state.advance_tick()
		var rng_state := state.rng.state
		var alert := state.tribute.is_low_materials_alert(state.resources)
		var error := _expect(
				"T14 seed %d, amount %d, Materials %d [day, after, days_until_due, alert, log, rng.state is the same]" % [
				case[0], case[1], case[2]],
				[state.day, state.resources.materials, state.tribute.days_until_due, alert,
				Array(state.events_log), state.rng.state == rng_state],
				[5, case[3], 3, case[4], case[5], true])
		if error != "":
			return error
	return ""


## A new game after one tick with no Biologics, so that the day is a hungry one.
func _after_a_hungry_tick(seed_value: int, hungry_days: int, days_until_due: int, materials: int) -> GameState:
	var state := _new_game(seed_value)
	state.population.hungry_days = hungry_days
	state.resources.biologics = 0
	state.tribute.days_until_due = days_until_due
	state.resources.materials = materials
	state.advance_tick()
	return state


func test_t15_starving() -> String:
	for seed_value in SEEDS:
		var by_hand := RandomNumberGenerator.new()
		by_hand.seed = seed_value
		var income := by_hand.randi_range(1, 3)
		# [days_until_due before, materials before, days_until_due after, alert]
		for case in [[1, 1000, 0, false], [1, 0, 0, false], [4, 0, 3, true]]:
			var state := _after_a_hungry_tick(seed_value, 2, case[0], case[1])
			var error := _expect(
					"T15 seed %d, %d days, Materials %d [fields, Materials, alert, cause, lines]" % [
					seed_value, case[0], case[1]],
					[_fields(state.tribute), state.resources.materials,
					state.tribute.is_low_materials_alert(state.resources),
					state.game_over_cause(), _tribute_lines(state)],
					[[case[2], 30, false], case[1] + income, case[3],
					GameState.GameOverCause.FAMINE, []])
			if error != "":
				return error
	return ""


func test_t16_hungry_but_not_starving() -> String:
	for seed_value in SEEDS:
		# [materials before, fields after, cause, the only tribute line]
		for case in [
			[1000, [10, 40, false], GameState.GameOverCause.NONE, PAID % [2, 30]],
			[0, [0, 30, true], GameState.GameOverCause.TRIBUTE, MISSED % 2],
		]:
			var state := _after_a_hungry_tick(seed_value, 1, 1, case[0])
			var error := _expect("T16 seed %d, Materials %d [fields, cause, lines]" % [seed_value, case[0]],
					[_fields(state.tribute), state.game_over_cause(), _tribute_lines(state)],
					[case[1], case[2], [case[3]]])
			if error != "":
				return error
	return ""


# Delay and hold. The pairs are [is_delayed, is_held].

const PAIRS := [[false, false], [true, false], [false, true], [true, true]]


func _tribute(days: int, amount: int, pair: Array) -> ImperialTribute:
	var t := ImperialTribute.new()
	t.days_until_due = days
	t.amount = amount
	t.is_delayed = pair[0]
	t.is_held = pair[1]
	return t


func test_t17_delay() -> String:
	for row in [[10, 15], [5, 10], [4, 9], [3, 8], [2, 7], [1, 6]]:
		var t := ImperialTribute.new()
		t.days_until_due = row[0]
		t.delay()
		var error := _expect("T17 %d days" % row[0], [_fields(t), _calls(t)],
				[[row[1], 30, false], [true, false]])
		if error != "":
			return error
	return ""


func test_t18_hold() -> String:
	var held := ImperialTribute.new()
	held.hold()
	var error := _expect("T18 hold", [_fields(held), _calls(held)], [[7, 30, false], [false, true]])
	if error != "":
		return error
	var hold_first := _tribute(3, 30, [false, false])
	hold_first.hold()
	hold_first.delay()
	var delay_first := _tribute(3, 30, [false, false])
	delay_first.delay()
	delay_first.hold()
	for t: ImperialTribute in [hold_first, delay_first]:
		error = _expect("T18 both", [_fields(t), _calls(t)], [[8, 30, false], [true, true]])
		if error != "":
			return error
	return ""


func test_t19_paid_and_missed_with_the_fields_set() -> String:
	var amounts_after_paying := [50, 50, 40, 40]
	for i in PAIRS.size():
		var pair: Array = PAIRS[i]
		var paid := _tribute(0, 40, pair)
		var error := _check_handle("T19 %s" % [pair], paid, 18,
				[40, 0, 10, amounts_after_paying[i], false, PAID % [18, 40]])
		if error == "":
			error = _expect("T19 %s, fields after paying" % [pair], _calls(paid), [false, false])
		if error != "":
			return error
		var missed := _tribute(0, 40, pair)
		error = _check_handle("T19 %s" % [pair], missed, 18, [39, 39, 0, 40, true, MISSED % 18])
		if error == "":
			error = _expect("T19 %s, fields after a miss" % [pair], _calls(missed), pair)
		if error != "":
			return error

	var t := ImperialTribute.new()
	var s := _stockpile(200)
	t.hold()
	var rows := []
	for day in [8, 18, 28]:
		rows.append([t.handle(s, day), t.amount, s.materials])
	return _expect("T19 one hold, [line, amount, Materials]", rows, [
		[PAID % [8, 30], 30, 170],
		[PAID % [18, 30], 40, 140],
		[PAID % [28, 40], 50, 100],
	])


func test_t20_the_alert_does_not_look_at_the_fields() -> String:
	for pair: Array in PAIRS:
		for days in [8, 4, 3, 2]:
			for materials in [29, 30]:
				var t := _tribute(days, 30, pair)
				var s := _stockpile(materials)
				var alert := t.is_low_materials_alert(s)
				var error := _expect("T20 %s, %d days, %d Materials" % [pair, days, materials],
						[alert, _fields(t), _calls(t), _amounts(s)],
						[days == 3 and materials == 29, [days, 30, false], pair, [materials, 30, 20]])
				if error != "":
					return error
	return ""
