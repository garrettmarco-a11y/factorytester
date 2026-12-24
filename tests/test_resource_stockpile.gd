extends RefCounted
## Tests T1 to T12 of hub/specs/resources.md.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const MATERIALS := ResourceStockpile.ResourceType.MATERIALS
const BIOLOGICS := ResourceStockpile.ResourceType.BIOLOGICS
const MINERALS := ResourceStockpile.ResourceType.MINERALS
const UNKNOWN := 99


func _stockpile(start: Array = [50, 30, 20]) -> ResourceStockpile:
	var s := ResourceStockpile.new()
	s.materials = start[0]
	s.biologics = start[1]
	s.minerals = start[2]
	return s


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _amounts(s: ResourceStockpile) -> Array:
	return [s.materials, s.biologics, s.minerals]


## Returns "" if equal, or a message starting with the label.
func _expect(label: String, actual: Variant, expected: Variant) -> String:
	if actual == expected:
		return ""
	return "%s: expected %s, got %s" % [label, str(expected), str(actual)]


## Each case is [type, amount, returned, amounts after], with an optional start.
func _check_subtract(label: String, cases: Array) -> String:
	for case in cases:
		var s := _stockpile(case[4]) if case.size() > 4 else ResourceStockpile.new()
		var returned := s.subtract(case[0], case[1])
		var error := _expect("%s %s" % [label, str(case)], [returned, _amounts(s)], [case[2], case[3]])
		if error != "":
			return error
	return ""


## Each case is [start, type, amount, returned, amounts after].
func _check_take_up_to(label: String, cases: Array) -> String:
	for case in cases:
		var s := _stockpile(case[0])
		var returned := s.take_up_to(case[1], case[2])
		var error := _expect("%s %s" % [label, str(case)], [returned, _amounts(s)], [case[3], case[4]])
		if error != "":
			return error
	return ""


func test_t1_types_and_names() -> String:
	var error := _expect("T1 enum", ResourceStockpile.ResourceType,
			{"MATERIALS": 0, "BIOLOGICS": 1, "MINERALS": 2})
	if error != "":
		return error
	var names := [0, 1, 2, UNKNOWN, -1].map(
			func(type: int) -> String: return ResourceStockpile.type_name(type))
	return _expect("T1 names", names, ["Materials", "Biologics", "Minerals", "", ""])


func test_t1_starting_amounts() -> String:
	var first := ResourceStockpile.new()
	var error := _expect("T1 start", _amounts(first), [50, 30, 20])
	if error != "":
		return error
	first.add(MATERIALS, 7)
	return _expect("T1 second stockpile", _amounts(ResourceStockpile.new()), [50, 30, 20])


func test_t2_add() -> String:
	var expected := {
		MATERIALS: [57, 30, 20],
		BIOLOGICS: [50, 37, 20],
		MINERALS: [50, 30, 27],
	}
	for type in expected:
		var s := ResourceStockpile.new()
		s.add(type, 7)
		var error := _expect("T2 add 7 of type %d" % type, _amounts(s), expected[type])
		if error != "":
			return error
	return ""


func test_t3_subtract() -> String:
	return _check_subtract("T3", [
		[MATERIALS, 20, true, [30, 30, 20]],
		[MATERIALS, 50, true, [0, 30, 20]],
		[MATERIALS, 51, false, [50, 30, 20]],
		[BIOLOGICS, 30, true, [50, 0, 20]],
		[BIOLOGICS, 31, false, [50, 30, 20]],
		[MINERALS, 20, true, [50, 30, 0]],
		[MINERALS, 21, false, [50, 30, 20]],
	])


func test_t4_subtract_twice() -> String:
	var s := ResourceStockpile.new()
	var returned := [s.subtract(MATERIALS, 50), s.subtract(MATERIALS, 1)]
	return _expect("T4", [returned, _amounts(s)], [[true, false], [0, 30, 20]])


func test_t5_seeded_generation() -> String:
	# seed: [amounts after one day, next randi_range(1, 1000)]
	var expected := {
		1: [[51, 31, 21], 749],
		2: [[52, 32, 20], 837],
		3: [[51, 31, 20], 410],
		5: [[53, 32, 22], 79],
	}
	for seed_value in expected:
		var s := ResourceStockpile.new()
		var rng := _rng(seed_value)
		s.generate_daily(rng)
		var error := _expect("T5 seed %d" % seed_value,
				[_amounts(s), rng.randi_range(1, 1000)], expected[seed_value])
		if error != "":
			return error
	return ""


func test_t6_draw_order_and_ranges() -> String:
	var seen: Array[Dictionary] = [{}, {}, {}]
	for seed_value in range(1, 101):
		var s := ResourceStockpile.new()
		var rng := _rng(seed_value)
		s.generate_daily(rng)
		var by_hand := _rng(seed_value)
		var draws := []
		draws.append(by_hand.randi_range(1, 3))
		draws.append(by_hand.randi_range(1, 2))
		draws.append(by_hand.randi_range(0, 2))
		var increases := [s.materials - 50, s.biologics - 30, s.minerals - 20]
		var error := _expect("T6 seed %d increases" % seed_value, increases, draws)
		if error == "":
			error = _expect("T6 seed %d state" % seed_value, rng.state, by_hand.state)
		if error != "":
			return error
		for i in 3:
			seen[i][increases[i]] = true
	var values := []
	for found in seen:
		var keys := found.keys()
		keys.sort()
		values.append(keys)
	return _expect("T6 increases seen", values, [[1, 2, 3], [1, 2], [0, 1, 2]])


func test_t7_ten_days() -> String:
	var s := ResourceStockpile.new()
	var rng := _rng(1)
	for day in 10:
		s.generate_daily(rng)
	return _expect("T7", _amounts(s), [72, 47, 27])


func test_t9_only_generation_makes_draws() -> String:
	# No method called here takes a generator, so this mostly holds by reading the code.
	var s := ResourceStockpile.new()
	var rng := _rng(1)
	var state := rng.state
	s.add(MATERIALS, 7)
	s.subtract(MATERIALS, 20)
	s.subtract(MINERALS, 100)
	s.take_up_to(BIOLOGICS, 100)
	return _expect("T9 state", rng.state, state)


func test_t10_add_edge_cases() -> String:
	# [type, amount, amounts after]
	for case in [
		[MATERIALS, 1000000, [1000050, 30, 20]],
		[MATERIALS, 0, [50, 30, 20]],
		[MATERIALS, -60, [-10, 30, 20]],
		[UNKNOWN, 5, [50, 30, 20]],
	]:
		var s := ResourceStockpile.new()
		s.add(case[0], case[1])
		var error := _expect("T10 add %s" % str(case), _amounts(s), case[2])
		if error != "":
			return error
	return ""


func test_t10_subtract_edge_cases() -> String:
	return _check_subtract("T10 subtract", [
		[MATERIALS, 0, true, [50, 30, 20]],
		[MATERIALS, 0, true, [0, 30, 20], [0, 30, 20]],
		[MATERIALS, 0, false, [-10, 30, 20], [-10, 30, 20]],
		[MATERIALS, -5, true, [55, 30, 20]],
		[UNKNOWN, 0, false, [50, 30, 20]],
	])


func test_t11_take_up_to() -> String:
	return _check_take_up_to("T11", [
		[[50, 30, 20], MATERIALS, 20, 20, [30, 30, 20]],
		[[50, 30, 20], MATERIALS, 50, 50, [0, 30, 20]],
		[[50, 30, 20], MATERIALS, 51, 50, [0, 30, 20]],
		[[50, 30, 20], MATERIALS, 0, 0, [50, 30, 20]],
		[[50, 30, 20], BIOLOGICS, 29, 29, [50, 1, 20]],
		[[50, 30, 20], BIOLOGICS, 30, 30, [50, 0, 20]],
		[[50, 30, 20], BIOLOGICS, 31, 30, [50, 0, 20]],
		[[50, 30, 20], MINERALS, 19, 19, [50, 30, 1]],
		[[50, 30, 20], MINERALS, 20, 20, [50, 30, 0]],
		[[50, 30, 20], MINERALS, 21, 20, [50, 30, 0]],
	])


func test_t12_take_up_to_edge_cases() -> String:
	return _check_take_up_to("T12", [
		[[0, 30, 20], MATERIALS, 5, 0, [0, 30, 20]],
		[[0, 30, 20], MATERIALS, 0, 0, [0, 30, 20]],
		[[-10, 30, 20], MATERIALS, 5, 0, [-10, 30, 20]],
		[[50, 30, 20], MATERIALS, -5, 0, [50, 30, 20]],
		[[50, 30, 20], UNKNOWN, 5, 0, [50, 30, 20]],
	])


func test_t8_one_day() -> String:
	var rng := RandomNumberGenerator.new()
	var state := GameState.new(rng)
	state.tasks = []
	# After construction, which makes draws.
	rng.seed = 1
	state.advance_tick()
	return _expect("T8 [amounts, log]", [_amounts(state.resources), Array(state.events_log)],
			[[51, 27, 21], []])
