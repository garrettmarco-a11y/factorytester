extends RefCounted
## Tests T1 to T9 from hub/specs/subordinates.md. T10 is checked by reading.
## Where the spec constructs GameState with a seed, these tests call
## Subordinate.generate_starting with a generator that has that seed.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const D3 := DicePool.DieType.D3
const D6 := DicePool.DieType.D6
const D10 := DicePool.DieType.D10

const LOGISTICS := Subordinate.GovernanceArea.LOGISTICS
const SECURITY := Subordinate.GovernanceArea.SECURITY
const INTELLIGENCE := Subordinate.GovernanceArea.INTELLIGENCE

## The T4 table. Per seed, for Vex, Korrath and Illyana in that order:
## logistics, security, intelligence, need.
const STARTING := {
	1: [
		[[D3], [D3], [D6, D10], "Rare spices"],
		[[D6], [D10, D10], [D3, D10], ""],
		[[D6], [D3], [D10], "Combat stimulants"],
	],
	2: [
		[[D6, D6], [D3], [D3, D3], ""],
		[[D3, D3], [D6, D10], [D6], "Personal guard detail"],
		[[D6, D10], [D10], [D3, D3], "Luxurious quarters"],
	],
	8: [
		[[D10, D10], [D6, D3], [D10, D6], "Rare spices"],
		[[D3], [D3], [D6], "Information network access"],
		[[D3], [D6], [D6], "Combat stimulants"],
	],
	20: [
		[[D3], [D6], [D3], "Rare spices"],
		[[D3], [D3], [D6], "Combat stimulants"],
		[[D10], [D10], [D10], "Information network access"],
	],
}


func _pool(dice: Array[int]) -> DicePool:
	var pool := DicePool.new()
	pool.dice = dice
	return pool


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_t1_governance_areas() -> String:
	var expected := {"LOGISTICS": 0, "SECURITY": 1, "INTELLIGENCE": 2}
	var actual: Dictionary = Subordinate.GovernanceArea
	if actual != expected:
		return "T1: expected %s, got %s" % [expected, actual]
	var names := {0: "Logistics", 1: "Security", 2: "Intelligence", 99: ""}
	for area: int in names:
		var text := Subordinate.area_name(area)
		if text != names[area]:
			return "T1 area %d: expected '%s', got '%s'" % [area, names[area], text]
	return ""


func test_t2_starting_fields() -> String:
	var logistics := _pool([D3])
	var security := _pool([D6])
	var intelligence := _pool([D10])
	var sub := Subordinate.new("grimm", "Overseer Grimm", logistics, security, intelligence)
	if sub.id != "grimm" or sub.name != "Overseer Grimm":
		return "T2: wrong id or name: '%s', '%s'" % [sub.id, sub.name]
	if not (
		is_same(sub.logistics, logistics)
		and is_same(sub.security, security)
		and is_same(sub.intelligence, intelligence)
	):
		return "T2: the pools are not the objects given"
	if sub.need != "" or sub.need_fulfilled or sub.current_task != "":
		return "T2: expected no need, not fulfilled and no task, got '%s', %s, '%s'" % [
			sub.need, sub.need_fulfilled, sub.current_task
		]
	return ""


func test_t3_starting_three() -> String:
	var expected := [
		["vex", "Administrator Vex"],
		["korrath", "Strategos Korrath"],
		["illyana", "Courtier Illyana"],
	]
	for seed_value: int in STARTING:
		var actual := []
		for sub in Subordinate.generate_starting(_rng(seed_value)):
			actual.append([sub.id, sub.name])
		if actual != expected:
			return "T3 seed %d: expected %s, got %s" % [seed_value, expected, actual]
	return ""


func test_t4_seeded_pools_and_needs() -> String:
	for seed_value: int in STARTING:
		var subs := Subordinate.generate_starting(_rng(seed_value))
		if subs.size() != 3:
			return "T4 seed %d: expected 3 subordinates, got %d" % [seed_value, subs.size()]
		for i in 3:
			var sub := subs[i]
			var label := "T4 seed %d %s" % [seed_value, sub.id]
			var expected: Array = STARTING[seed_value][i]
			var actual := [
				Array(sub.logistics.dice, TYPE_NIL, "", null),
				Array(sub.security.dice, TYPE_NIL, "", null),
				Array(sub.intelligence.dice, TYPE_NIL, "", null),
				sub.need,
			]
			if actual != expected:
				return "%s: expected %s, got %s" % [label, expected, actual]
			if sub.need_fulfilled or sub.current_task != "":
				return "%s: expected not fulfilled and no task" % label
	return ""


func test_t5_number_of_draws() -> String:
	var expected := {1: 345, 2: 64, 8: 10, 20: 977}
	for seed_value: int in expected:
		var rng := _rng(seed_value)
		Subordinate.generate_starting(rng)
		var next := rng.randi_range(1, 1000)
		if next != expected[seed_value]:
			return "T5 seed %d: expected next draw %d, got %d" % [
				seed_value, expected[seed_value], next
			]
	return ""


func test_t6_get_stat() -> String:
	# Equal contents, so only the right object passes.
	var logistics := _pool([D6])
	var security := _pool([D6])
	var intelligence := _pool([D6])
	var sub := Subordinate.new("vex", "Administrator Vex", logistics, security, intelligence)
	var expected := {
		LOGISTICS: logistics, SECURITY: security, INTELLIGENCE: intelligence, 99: intelligence
	}
	for area: int in expected:
		if not is_same(sub.get_stat(area), expected[area]):
			return "T6: get_stat(%d) returned the wrong pool" % area
	return ""


func test_t7_t8_rolls_and_bonus() -> String:
	var cases := [["Rare spices", false, 13], ["Rare spices", true, 15], ["", true, 15]]
	for case: Array in cases:
		var label := "need '%s', fulfilled %s" % [case[0], case[1]]
		var sub := Subordinate.new(
			"vex", "Administrator Vex", _pool([D6, D10]), _pool([D3]), _pool([D3]), case[0]
		)
		sub.need_fulfilled = case[1]
		var rng := _rng(1)
		# The second pass resets the generator: the bonus must not be used up.
		for attempt in [1, 2]:
			rng.seed = 1
			var total := sub.roll_for_area(LOGISTICS, rng)
			if total != case[2]:
				return "%s %s, roll %d: expected %d, got %d" % [
					"T7" if attempt == 1 else "T8", label, attempt, case[2], total
				]
			var next := rng.randi_range(1, 1000)
			if next != 790:
				return "T8 %s, roll %d: expected next draw 790, got %d" % [label, attempt, next]
			if sub.need != case[0] or sub.need_fulfilled != case[1]:
				return "T8 %s, roll %d: rolling changed the need" % [label, attempt]
	return ""


func test_t9_empty_pool() -> String:
	var sub := Subordinate.new("vex", "Administrator Vex", _pool([D6]), _pool([]), _pool([D6]))
	for fulfilled: bool in [false, true]:
		sub.need_fulfilled = fulfilled
		var expected := 2 if fulfilled else 0
		for seed_value in range(1, 21):
			var total := sub.roll_for_area(SECURITY, _rng(seed_value))
			if total != expected:
				return "T9 seed %d, fulfilled %s: expected %d, got %d" % [
					seed_value, fulfilled, expected, total
				]
	return ""
