extends RefCounted
## Tests T1 to T6 and T8 to T28 of hub/specs/imperial-tribute.md.
## T7 is checked by reading the code.
## Each method starting with "test_" returns "" to pass, or a message to fail.

## The day, then the amount just paid.
const PAID := "Day %d: Imperial tribute of %d Materials paid."
const MISSED := "Day %d: WARNING: Failed to pay Imperial tribute! Consequences incoming..."
## The lines of the two calls. The day of the call.
const DELAY_LINE := "Day %d: A nobles' favour was called in. The tribute is due 5 days later."
const HOLD_LINE := "Day %d: A nobles' favour was called in. The next tribute paid will not make the amount grow."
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
## `pair` is [is_delayed, is_held] before the tick.
func _after_a_hungry_tick(seed_value: int, hungry_days: int, days_until_due: int, materials: int,
		pair: Array = [false, false]) -> GameState:
	var state := _new_game(seed_value)
	state.population.hungry_days = hungry_days
	state.resources.biologics = 0
	state.tribute.days_until_due = days_until_due
	state.tribute.is_delayed = pair[0]
	state.tribute.is_held = pair[1]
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


# Calls in whole days. A call "after Day 8" is made once the tick that makes it
# Day 8 has returned.

enum Call { DELAY, HOLD }


func _game_with_favours(seed_value: int, nobles_favours: int) -> GameState:
	var state := _new_game(seed_value)
	state.nobles_favours = nobles_favours
	return state


## Ticks until it is this day, with Materials 1000 before every tick. Returns
## [days_until_due, amount, is_delayed, is_held] after each tick.
func _run_to(state: GameState, day: int) -> Array:
	var rows := []
	for i in day - state.day:
		_run(state, 1000, 1)
		rows.append(_row(state))
	return rows


func _row(state: GameState) -> Array:
	return [state.tribute.days_until_due, state.tribute.amount] + _calls(state.tribute)


## The rows of _run_to for a countdown between these two values, both included.
func _countdown(first: int, last: int, amount: int, pair: Array) -> Array:
	var rows := []
	for days in range(first, last - 1, -1):
		rows.append([days, amount] + pair)
	return rows


## Makes the call and checks everything it changes and everything it must not.
func _call_in(label: String, state: GameState, what: Call, is_accepted: bool = true) -> String:
	var t := state.tribute
	var fields := _fields(t)
	var pair := _calls(t)
	var favours := state.nobles_favours
	# A copy, because Array() alone gives the same array.
	var events := state.events_log.duplicate()
	var rng_state := state.rng.state
	if is_accepted:
		favours -= 1
		if what == Call.DELAY:
			fields[0] += 5
			pair[0] = true
			events.append(DELAY_LINE % state.day)
		else:
			pair[1] = true
			events.append(HOLD_LINE % state.day)
	var returned := state.call_in_tribute_delay() if what == Call.DELAY else state.call_in_tribute_hold()
	return _expect("%s, %s after Day %d [returned, fields, delayed and held, favours, log, rng.state is the same]" % [
			label, Call.find_key(what), state.day],
			[returned, _fields(t), _calls(t), state.nobles_favours, Array(state.events_log),
			state.rng.state == rng_state],
			[is_accepted, fields, pair, favours, events, true])


## The tribute lines of T21 and T22.
func _lines_with_a_delay(day: int) -> Array:
	return [PAID % [8, 30], DELAY_LINE % day, PAID % [23, 40], PAID % [33, 50], PAID % [43, 60]]


func test_t21_a_delayed_tribute_is_paid_on_its_new_day() -> String:
	for seed_value in SEEDS:
		var no_call := _new_game(seed_value)
		_run_to(no_call, 43)
		# [day of the call, days_until_due before it, after it]
		for case in [[8, 10, 15], [14, 4, 9], [15, 3, 8], [17, 1, 6]]:
			var label := "T21 seed %d, delay after Day %d" % [seed_value, case[0]]
			var state := _game_with_favours(seed_value, 1)
			var rows := _run_to(state, case[0])
			var error := _expect(label + ", before the call", _row(state), [case[1], 40, false, false])
			if error == "":
				error = _call_in(label, state, Call.DELAY)
			if error == "":
				error = _expect(label + ", after the call", _row(state), [case[2], 40, true, false])
			if error != "":
				return error
			rows += _run_to(state, 43)
			var expected_rows := (_countdown(6, 1, 30, [false, false])
					+ _countdown(10, case[1], 40, [false, false])
					+ _countdown(case[2] - 1, 1, 40, [true, false])
					+ _countdown(10, 1, 50, [false, false])
					+ _countdown(10, 1, 60, [false, false])
					+ [[10, 70, false, false]])
			error = _expect(label + " [day, rows, lines, rng.state as without a call]",
					[state.day, rows, _tribute_lines(state), state.rng.state == no_call.rng.state],
					[43, expected_rows, _lines_with_a_delay(case[0]), true])
			if error != "":
				return error
	return ""


## Plays a new game to `last_day` with one call. After each tick, sets Materials
## to one less than the amount, or to the amount on `enough_day`, and then asks for
## the alert. Checks the days on which it is on, and the tribute lines.
func _check_alert_days(label: String, seed_value: int, last_day: int, what: Call, call_day: int,
		enough_day: int, alert_days: Array, lines: Array) -> String:
	var state := _game_with_favours(seed_value, 1)
	var seen := []
	for day in range(2, last_day + 1):
		_run_to(state, day)
		state.resources.materials = state.tribute.amount - (0 if day == enough_day else 1)
		if state.tribute.is_low_materials_alert(state.resources):
			seen.append(day)
		if day == call_day:
			var error := _call_in(label, state, what)
			if error == "":
				error = _expect(label + ", alert straight after the call",
						state.tribute.is_low_materials_alert(state.resources), false)
			if error != "":
				return error
	return _expect(label + " [day, days with an alert, lines]",
			[state.day, seen, _tribute_lines(state)], [last_day, alert_days, lines])


func test_t22_the_alert_after_a_delay() -> String:
	# [day of the call, day with enough Materials or 0, days with an alert]
	for case in [
		[8, 0, [5, 20, 30, 40]],
		[14, 0, [5, 20, 30, 40]],
		[15, 0, [5, 15, 20, 30, 40]],
		[17, 0, [5, 15, 20, 30, 40]],
		[15, 15, [5, 20, 30, 40]],
		[15, 20, [5, 15, 30, 40]],
	]:
		for seed_value in SEEDS:
			var error := _check_alert_days(
					"T22 seed %d, delay after Day %d, enough on Day %d" % [seed_value, case[0], case[1]],
					seed_value, 43, Call.DELAY, case[0], case[1], case[2], _lines_with_a_delay(case[0]))
			if error != "":
				return error
	return ""


func _lines_with_a_hold(day: int) -> Array:
	return [PAID % [8, 30], HOLD_LINE % day, PAID % [18, 40], PAID % [28, 40], PAID % [38, 50]]


func test_t23_a_held_payment_and_the_ones_after_it() -> String:
	for seed_value in SEEDS:
		# [day of the call, days_until_due before and after it]
		for case in [[8, 10], [17, 1]]:
			var label := "T23 seed %d, hold after Day %d" % [seed_value, case[0]]
			var state := _game_with_favours(seed_value, 1)
			var rows := _run_to(state, case[0])
			var error := _expect(label + ", before the call", _row(state), [case[1], 40, false, false])
			if error == "":
				error = _call_in(label, state, Call.HOLD)
			if error == "":
				error = _expect(label + ", after the call", _row(state), [case[1], 40, false, true])
			if error != "":
				return error
			rows += _run_to(state, 38)
			var expected_rows := (_countdown(6, 1, 30, [false, false])
					+ _countdown(10, case[1], 40, [false, false])
					+ _countdown(case[1] - 1, 1, 40, [false, true])
					+ _countdown(10, 1, 40, [false, false])
					+ _countdown(10, 1, 50, [false, false])
					+ [[10, 60, false, false]])
			error = _expect(label + " [day, rows, lines]", [state.day, rows, _tribute_lines(state)],
					[38, expected_rows, _lines_with_a_hold(case[0])])
			if error != "":
				return error
		var alert_error := _check_alert_days("T23 seed %d, alert" % seed_value, seed_value, 38,
				Call.HOLD, 8, 0, [5, 15, 25, 35], _lines_with_a_hold(8))
		if alert_error != "":
			return alert_error
	return ""


func test_t24_hold_and_delay_together() -> String:
	# [[day, call] twice, days_until_due after the last call, lines of the calls]
	for case in [
		[[[8, Call.HOLD], [8, Call.DELAY]], 15, [HOLD_LINE % 8, DELAY_LINE % 8]],
		[[[8, Call.DELAY], [8, Call.HOLD]], 15, [DELAY_LINE % 8, HOLD_LINE % 8]],
		[[[15, Call.DELAY], [20, Call.HOLD]], 3, [DELAY_LINE % 15, HOLD_LINE % 20]],
	]:
		for seed_value in SEEDS:
			var label := "T24 seed %d, %s" % [seed_value, case[2]]
			var state := _game_with_favours(seed_value, 2)
			for step in case[0]:
				_run_to(state, step[0])
				var call_error := _call_in(label, state, step[1])
				if call_error != "":
					return call_error
			var error := _expect(label + ", after the calls [row, favours]",
					[_row(state), state.nobles_favours], [[case[1], 40, true, true], 0])
			if error != "":
				return error
			var paid_days := []
			for day in [23, 33, 43]:
				_run_to(state, day)
				paid_days.append(_row(state))
			error = _expect(label + " [day, rows after Days 23, 33 and 43, lines]",
					[state.day, paid_days, _tribute_lines(state)],
					[43, [[10, 40, false, false], [10, 50, false, false], [10, 60, false, false]],
					[PAID % [8, 30]] + case[2] + [PAID % [23, 40], PAID % [33, 40], PAID % [43, 50]]])
			if error != "":
				return error
	return ""


func test_t25_twice_in_a_row() -> String:
	# [[[day, call, is accepted, days_until_due after it, favours after it]...],
	# {day: amount after it}, lines]
	for case in [
		[
			[[8, Call.HOLD, true, 10, 1], [8, Call.HOLD, false, 10, 1], [18, Call.HOLD, true, 10, 0]],
			{8: 40, 18: 40, 28: 40, 38: 50, 48: 60},
			[PAID % [8, 30], HOLD_LINE % 8, PAID % [18, 40], HOLD_LINE % 18,
			PAID % [28, 40], PAID % [38, 40], PAID % [48, 50]],
		],
		[
			[[8, Call.DELAY, true, 15, 1], [8, Call.DELAY, false, 15, 1],
			[22, Call.DELAY, false, 1, 1], [23, Call.DELAY, true, 15, 0]],
			{8: 40, 23: 50, 38: 60, 48: 70},
			[PAID % [8, 30], DELAY_LINE % 8, PAID % [23, 40], DELAY_LINE % 23,
			PAID % [38, 50], PAID % [48, 60]],
		],
	]:
		for seed_value in SEEDS:
			var label := "T25 seed %d, two of %s" % [seed_value, Call.find_key(case[0][0][1])]
			var state := _game_with_favours(seed_value, 2)
			var rows := []
			for step in case[0]:
				rows += _run_to(state, step[0])
				var error := _call_in(label, state, step[1], step[2])
				if error == "":
					error = _expect("%s, after Day %d [days_until_due, favours]" % [label, step[0]],
							[state.tribute.days_until_due, state.nobles_favours], [step[3], step[4]])
				if error != "":
					return error
			rows += _run_to(state, 48)
			var amounts := {}
			for day in case[1]:
				# The first row is Day 2.
				amounts[day] = rows[day - 2][1]
			var end_error := _expect(label + " [day, amounts, lines, favours]",
					[state.day, amounts, _tribute_lines(state), state.nobles_favours],
					[48, case[1], case[2], 0])
			if end_error != "":
				return end_error
	return ""


func test_t26_a_delayed_or_held_tribute_missed() -> String:
	# [favours, day of the calls, calls, first day with Materials 0, day of the
	# miss, delayed and held at the end, lines of the calls]
	for case in [
		[3, 15, [Call.DELAY, Call.HOLD], 9, 23, [true, true], [DELAY_LINE % 15, HOLD_LINE % 15]],
		[1, 8, [Call.DELAY], 23, 23, [true, false], [DELAY_LINE % 8]],
		[1, 8, [Call.HOLD], 18, 18, [false, true], [HOLD_LINE % 8]],
	]:
		for seed_value in SEEDS:
			var label := "T26 seed %d, %s" % [seed_value, case[6]]
			var state := _game_with_favours(seed_value, case[0])
			var alert_days := []
			for tick in range(1, 31):
				# The day this tick makes it, while the game goes on.
				var day := tick + 1
				_run(state, 0 if day >= case[3] else 1000, 1)
				if state.tribute.is_low_materials_alert(state.resources):
					alert_days.append(day)
				if day == case[1]:
					for what in case[2]:
						var error := _call_in(label, state, what)
						if error != "":
							return error
				# Every row but the first has used its last favour by then.
				if day == 23 and case[0] == 3:
					for what in [Call.DELAY, Call.HOLD]:
						var error := _call_in(label, state, what, false)
						if error != "":
							return error
			var end_error := _expect(
					label + " [day, fields, delayed and held, cause, lines, last line, favours]",
					[state.day, _fields(state.tribute), _calls(state.tribute), state.game_over_cause(),
					_tribute_lines(state), state.events_log.back(), state.nobles_favours],
					[case[4], [0, 40, true], case[5], GameState.GameOverCause.TRIBUTE,
					[PAID % [8, 30]] + case[6] + [MISSED % case[4]], MISSED % case[4],
					case[0] - case[2].size()])
			if end_error == "" and case[0] == 3:
				end_error = _expect(label + ", days with an alert", alert_days, [15, 20])
			if end_error != "":
				return end_error
	return ""


func test_t27_court_the_noble_houses_arrives_once() -> String:
	var arrival := "Day 8: NEW TASK: Court the Noble Houses is now available."
	for seed_value in SEEDS:
		var label := "T27 seed %d" % seed_value
		var state := _new_game(seed_value)
		_run(state, 1000, 17)
		var events := Array(state.events_log)
		var naming_it := events.filter(
				func(line: String) -> bool: return line.contains("Court the Noble Houses"))
		var ids := state.tasks.map(func(task: SimTask) -> String: return task.id)
		var paid_at := events.find(PAID % [8, 30])
		var error := _expect(
				label + " [day, paid on Day 8, lines naming the task, lines after paying, paid on Day 18, tasks]",
				[state.day, paid_at >= 0, naming_it, events.find(arrival) - paid_at,
				events.has(PAID % [18, 40]), ids.count("nobles")],
				[18, true, [arrival], 1, true, 1])
		if error == "" and seed_value == 176:
			error = _expect(label + " [log, tasks, Materials, next draw]",
					[events, ids, state.resources.materials, state.rng.randi_range(1, 1000)],
					[[
						"Day 3: Asteroid mining yields extra minerals!",
						"Day 5: THREAT: A small outland bandit raid is forming. It strikes in 3 days.",
						"Day 5: NEW TASK: Informant Network is now available.",
						"Day 8: The small outland bandit raid struck and took 15 Materials.",
						"Day 8: NEW TASK: Court the Garrison is now available.",
						"Day 8: Imperial tribute of 30 Materials paid.",
						"Day 8: NEW TASK: Court the Noble Houses is now available.",
						"Day 8: Merchant convoy arrives with trade opportunities.",
						"Day 11: Asteroid mining yields extra minerals!",
						"Day 18: Imperial tribute of 40 Materials paid.",
					], ["quota", "harvest", "audit", "informants", "garrison", "nobles"], 962, 805])
		if error != "":
			return error

		var missed := _new_game(seed_value)
		_run(missed, 0, 17)
		error = _expect(label + ", missed [last line, has the task]",
				[missed.events_log.back(), missed.has_task("nobles")], [MISSED % 8, false])
		if error != "":
			return error
	return ""


func test_t28_starving_with_a_delayed_and_held_tribute_due() -> String:
	for seed_value in SEEDS:
		var state := _after_a_hungry_tick(seed_value, 2, 1, 1000, [true, true])
		var error := _expect("T28 seed %d [fields, delayed and held, cause, lines]" % seed_value,
				[_fields(state.tribute), _calls(state.tribute), state.game_over_cause(), _tribute_lines(state)],
				[[0, 30, false], [true, true], GameState.GameOverCause.FAMINE, []])
		if error != "":
			return error
	return ""
