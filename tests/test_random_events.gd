extends RefCounted
## Tests T1 to T7 of hub/specs/random-events.md.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const DAY := 5
const START := [50, 30, 20]

## The whole log line each event writes on day 5.
const LINES := {
	"asteroid_mining": "Day 5: Asteroid mining yields extra minerals!",
	"food_riots": "Day 5: Food riots in the lower sectors - biologics consumed.",
	"equipment_malfunction": "Day 5: Equipment malfunction - materials needed for repairs.",
	"merchant_convoy": "Day 5: Merchant convoy arrives with trade opportunities.",
	"heretic_cell": "Day 5: Heretic cell discovered in the manufacturing district.",
}


func _stockpile(start: Array = START) -> ResourceStockpile:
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


## Calls `apply` once and compares the amounts, the log and the next draw.
func _check_apply(label: String, id: String, seed_value: int, start: Array, result: Array, next: int) -> String:
	var rng := _rng(seed_value)
	var stock := _stockpile(start)
	var events_log: Array[String] = []
	RandomEvents.new().apply(id, rng, DAY, stock, events_log)
	return _expect("%s %s seed %d from %s [amounts, log, next]" % [label, id, seed_value, start],
			[_amounts(stock), Array(events_log), rng.randi_range(1, 1000)],
			[result, [LINES[id]], next])


func test_t1_events_with_an_amount() -> String:
	var cases := [
		["asteroid_mining", 3, [50, 30, 23], 119],
		["asteroid_mining", 1, [50, 30, 26], 369],
		["asteroid_mining", 5, [50, 30, 28], 998],
		["food_riots", 3, [50, 25, 20], 119],
		["food_riots", 1, [50, 22, 20], 369],
		["food_riots", 5, [50, 20, 20], 998],
		["equipment_malfunction", 2, [47, 30, 20], 684],
		["equipment_malfunction", 1, [45, 30, 20], 369],
		["equipment_malfunction", 3, [43, 30, 20], 119],
	]
	for case in cases:
		var error := _check_apply("T1", case[0], case[1], START, case[2], case[3])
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
		var error := _expect("T1 %s [amounts, log, rng.state]" % id,
				[_amounts(stock), Array(events_log), rng.state],
				[START, [LINES[id]], state_before])
		if error != "":
			return error
	return ""


func test_t2_losses_at_and_above_the_stock() -> String:
	var cases := [
		["food_riots", [50, 8, 20], [50, 0, 20]],
		["food_riots", [50, 7, 20], [50, 7, 20]],
		["food_riots", [50, 0, 20], [50, 0, 20]],
		["equipment_malfunction", [5, 30, 20], [0, 30, 20]],
		["equipment_malfunction", [4, 30, 20], [4, 30, 20]],
		["equipment_malfunction", [0, 30, 20], [0, 30, 20]],
	]
	for case in cases:
		var error := _check_apply("T2", case[0], 1, case[1], case[2], 369)
		if error != "":
			return error
	return ""


func test_t3_amount_ranges() -> String:
	# Each case is [id, index of the changed amount, sign, lowest, highest].
	var cases := [
		["asteroid_mining", 2, 1, 3, 8],
		["food_riots", 1, -1, 5, 10],
		["equipment_malfunction", 0, -1, 3, 7],
	]
	for case in cases:
		var seen := {}
		for seed_value in range(1, 101):
			var stock := _stockpile()
			var events_log: Array[String] = []
			RandomEvents.new().apply(case[0], _rng(seed_value), DAY, stock, events_log)
			seen[(_amounts(stock)[case[1]] - START[case[1]]) * case[2]] = true
		var amounts := seen.keys()
		amounts.sort()
		var error := _expect("T3 %s amounts" % case[0], amounts, range(case[3], case[4] + 1))
		if error != "":
			return error
	return ""


func test_t4_whole_check() -> String:
	var cases := [
		[1, "", [50, 30, 20], 790],
		[76, "asteroid_mining", [50, 30, 28], 840],
		[39, "food_riots", [50, 22, 20], 882],
		[101, "equipment_malfunction", [44, 30, 20], 880],
		[28, "merchant_convoy", [50, 30, 20], 443],
		[13, "heretic_cell", [50, 30, 20], 48],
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
	var events_log: Array[String] = []
	var below := RandomEvents.new().check(_rng(3436), DAY, _stockpile(), events_log)
	if below == "" or events_log != [LINES[below]]:
		return "T5 seed 3436: expected an event and its line, got '%s' and %s" % [below, events_log]
	events_log.clear()
	var above := RandomEvents.new().check(_rng(12542), DAY, _stockpile(), events_log)
	return _expect("T5 seed 12542 [id, log]", [above, Array(events_log)], ["", []])


func test_t6_odds() -> String:
	var counts := {}
	for seed_value in range(1, 1001):
		var events_log: Array[String] = []
		var id := RandomEvents.new().check(_rng(seed_value), DAY, _stockpile(), events_log)
		counts[id] = counts.get(id, 0) + 1
	return _expect("T6 counts", counts, {
		"": 903,
		"asteroid_mining": 17,
		"food_riots": 17,
		"equipment_malfunction": 18,
		"merchant_convoy": 26,
		"heretic_cell": 19,
	})


## Open question 4 in the spec: an unknown id does nothing.
func test_unknown_id_does_nothing() -> String:
	for id: String in ["", "no_such_event", "minerals"]:
		var rng := _rng(1)
		var state_before := rng.state
		var stock := _stockpile()
		var events_log: Array[String] = ["Day 4: earlier line"]
		RandomEvents.new().apply(id, rng, DAY, stock, events_log)
		var error := _expect("unknown id '%s' [amounts, log, rng.state]" % id,
				[_amounts(stock), Array(events_log), rng.state],
				[START, ["Day 4: earlier line"], state_before])
		if error != "":
			return error
	return ""


func test_t7_inside_a_day() -> String:
	# [seed, amounts, log]
	var cases := [
		[1, [51, 27, 21], []],
		[24, [51, 28, 28], ["Day 2: Asteroid mining yields extra minerals!"]],
		[4, [51, 22, 20], ["Day 2: Food riots in the lower sectors - biologics consumed."]],
		[26, [48, 27, 21], ["Day 2: Equipment malfunction - materials needed for repairs."]],
		[2, [52, 28, 20], ["Day 2: Merchant convoy arrives with trade opportunities."]],
		[8, [53, 28, 22], ["Day 2: Heretic cell discovered in the manufacturing district."]],
	]
	for case in cases:
		var rng := RandomNumberGenerator.new()
		var state := GameState.new(rng)
		state.tasks = []
		# After construction, which makes draws.
		rng.seed = case[0]
		state.advance_tick()
		var error := _expect("T7 seed %d [amounts, log]" % case[0],
				[_amounts(state.resources), Array(state.events_log)], [case[1], case[2]])
		if error != "":
			return error
	return ""
