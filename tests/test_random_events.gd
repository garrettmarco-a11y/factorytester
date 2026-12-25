extends RefCounted
## Tests T1 to T7 of hub/specs/random-events.md.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const DAY := 5
const START := [50, 30, 20]

## The whole log line each event writes on day 5.
const LINES := {
	"asteroid_mining": "Day 5: Asteroid mining yields extra minerals!",
	"merchant_convoy": "Day 5: Merchant convoy arrives with trade opportunities.",
	"heretic_cell": "Day 5: Heretic cell discovered in the manufacturing district.",
}


func _stockpile() -> ResourceStockpile:
	var s := ResourceStockpile.new()
	s.materials = START[0]
	s.biologics = START[1]
	s.minerals = START[2]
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


## T1: the id, the seed, the amounts after it and the next draw.
func test_t1_events_with_an_amount() -> String:
	for case: Array in [
		["asteroid_mining", 3, [50, 30, 23], 119],
		["asteroid_mining", 1, [50, 30, 26], 369],
		["asteroid_mining", 5, [50, 30, 28], 998],
	]:
		var rng := _rng(case[1])
		var stock := _stockpile()
		var events_log: Array[String] = []
		RandomEvents.new().apply(case[0], rng, DAY, stock, events_log)
		var error := _expect("T1 %s seed %d [amounts, log, next]" % [case[0], case[1]],
				[_amounts(stock), Array(events_log), rng.randi_range(1, 1000)],
				[case[2], [LINES[case[0]]], case[3]])
		if error != "":
			return error
	return ""


func test_t1_events_without_an_amount() -> String:
	for id: String in ["merchant_convoy", "heretic_cell"]:
		var rng := _rng(1)
		var state_before := rng.state
		var stock := _stockpile()
		var events_log: Array[String] = []
		RandomEvents.new().apply(id, rng, DAY, stock, events_log)
		var error := _expect("T1 %s [amounts, log, rng.state, next]" % id,
				[_amounts(stock), Array(events_log), rng.state, rng.randi_range(1, 1000)],
				[START, [LINES[id]], state_before, 498])
		if error != "":
			return error
	return ""


func test_t2_unknown_and_retired_ids() -> String:
	for id: String in ["food_riots", "equipment_malfunction", "", "no_such_event", "minerals"]:
		var rng := _rng(1)
		var state_before := rng.state
		var stock := _stockpile()
		var events_log: Array[String] = ["Day 4: earlier line"]
		RandomEvents.new().apply(id, rng, DAY, stock, events_log)
		var error := _expect("T2 '%s' [amounts, log, rng.state, next]" % id,
				[_amounts(stock), Array(events_log), rng.state, rng.randi_range(1, 1000)],
				[START, ["Day 4: earlier line"], state_before, 498])
		if error != "":
			return error
	return ""


func test_t3_amount_range() -> String:
	var counts := {}
	for seed_value in range(1, 101):
		var stock := _stockpile()
		var events_log: Array[String] = []
		RandomEvents.new().apply("asteroid_mining", _rng(seed_value), DAY, stock, events_log)
		var amount: int = stock.minerals - START[2]
		counts[amount] = counts.get(amount, 0) + 1
	return _expect("T3 times each amount is seen", counts, {3: 20, 4: 16, 5: 11, 6: 14, 7: 21, 8: 18})


func test_t4_choice() -> String:
	for case: Array in [
		[1, "asteroid_mining", 369],
		[3, "asteroid_mining", 119],
		[2, "merchant_convoy", 684],
		[6, "merchant_convoy", 779],
		[5, "heretic_cell", 998],
		[7, "heretic_cell", 522],
	]:
		var rng := _rng(case[0])
		var id := RandomEvents.new().choose(rng)
		var error := _expect("T4 choose, seed %d [id, next]" % case[0],
				[id, rng.randi_range(1, 1000)], [case[1], case[2]])
		if error != "":
			return error
	return ""


func test_t4_whole_check() -> String:
	var cases := [
		[1, "", [50, 30, 20], 790],
		[60, "asteroid_mining", [50, 30, 25], 417],
		[122, "asteroid_mining", [50, 30, 28], 151],
		[28, "merchant_convoy", [50, 30, 20], 443],
		[39, "merchant_convoy", [50, 30, 20], 794],
		[13, "heretic_cell", [50, 30, 20], 48],
		[76, "heretic_cell", [50, 30, 20], 738],
	]
	for case in cases:
		var rng := _rng(case[0])
		var stock := _stockpile()
		var events_log: Array[String] = []
		var id := RandomEvents.new().check(rng, DAY, stock, events_log)
		var expected_log := [] if case[1] == "" else [LINES[case[1]]]
		var error := _expect("T4 seed %d [id, amounts, log, next]" % case[0],
				[id, _amounts(stock), Array(events_log), rng.randi_range(1, 1000)],
				[case[1], case[2], expected_log, case[3]])
		if error != "":
			return error
	return ""


func test_t5_threshold() -> String:
	# [seed, id, log, next]
	for case: Array in [
		[3436, "merchant_convoy", [LINES["merchant_convoy"]], 20],
		[12542, "", [], 150],
	]:
		var rng := _rng(case[0])
		var events_log: Array[String] = []
		var id := RandomEvents.new().check(rng, DAY, _stockpile(), events_log)
		var error := _expect("T5 seed %d [id, log, next]" % case[0],
				[id, Array(events_log), rng.randi_range(1, 1000)], case.slice(1))
		if error != "":
			return error
	return ""


func test_t6_odds() -> String:
	var counts := {}
	for seed_value in range(1, 1001):
		var stock := _stockpile()
		var events_log: Array[String] = []
		var id := RandomEvents.new().check(_rng(seed_value), DAY, stock, events_log)
		counts[id] = counts.get(id, 0) + 1
		var error := _expect("T6 seed %d [Materials, Biologics]" % seed_value,
				[stock.materials, stock.biologics], [50, 30])
		if error != "":
			return error
	return _expect("T6 counts", counts, {
		"": 903,
		"asteroid_mining": 34,
		"merchant_convoy": 33,
		"heretic_cell": 30,
	})


func test_t7_inside_a_day() -> String:
	# [seed, amounts, log, next]
	var cases := [
		[1, [51, 27, 21], [], 130],
		[58, [51, 27, 27], ["Day 2: Asteroid mining yields extra minerals!"], 775],
		[42, [53, 27, 22], ["Day 2: Merchant convoy arrives with trade opportunities."], 10],
		[5, [53, 28, 22], ["Day 2: Heretic cell discovered in the manufacturing district."], 760],
		# A threat forms on the same day.
		[189, [52, 28, 25], [
			"Day 2: THREAT: A small riot is forming. It strikes in 3 days.",
			"Day 2: NEW TASK: Informant Network is now available.",
			"Day 2: Asteroid mining yields extra minerals!",
		], 311],
		[551, [52, 27, 27], [
			"Day 2: THREAT: A small underhive gang raid is forming. It strikes in 3 days.",
			"Day 2: NEW TASK: Informant Network is now available.",
			"Day 2: Asteroid mining yields extra minerals!",
		], 107],
	]
	for case in cases:
		var rng := RandomNumberGenerator.new()
		var state := GameState.new(rng)
		state.tasks = []
		# After construction, which makes draws.
		rng.seed = case[0]
		state.advance_tick()
		var error := _expect("T7 seed %d [amounts, log, next]" % case[0],
				[_amounts(state.resources), Array(state.events_log), rng.randi_range(1, 1000)],
				case.slice(1))
		if error != "":
			return error
	return ""
