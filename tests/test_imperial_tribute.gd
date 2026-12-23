extends RefCounted
## Tests T1 to T6 of hub/specs/imperial-tribute.md.
## T7 is checked by reading the code. T8 to T11 need GameState and belong to a
## later order.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const PAID_DAY_8 := "Day 8: Imperial tribute of 30 Materials paid."
const MISSED_DAY_8 := "Day 8: WARNING: Failed to pay Imperial tribute! Consequences incoming..."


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
