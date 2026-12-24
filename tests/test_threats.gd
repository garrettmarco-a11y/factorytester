extends RefCounted
## Tests T1 to T3 from hub/specs/threats.md: the constants and Threat.form.
## Expected values are for today's numbers in Balance.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const GANG := Threat.Kind.GANG_RAID
const BANDIT := Threat.Kind.BANDIT_RAID
const RIOT := Threat.Kind.RIOT

const CONSTANTS := {
	"THREAT_CHANCE": 0.08,
	"THREAT_CHANCE_HUNGRY": 0.24,
	"RIOT_SHARE": 0.5,
	"RIOT_SHARE_HUNGRY": 0.75,
	"GANG_SHARE": 0.5,
	"LARGE_SHARE": 0.3,
	"WARNING_DAYS_SMALL": 3,
	"WARNING_DAYS_LARGE": 4,
	"RESPONSE_PROGRESS_SMALL": 12,
	"RESPONSE_PROGRESS_LARGE": 24,
	"RAID_LOSS_SMALL": 15,
	"RAID_LOSS_LARGE": 30,
	"RIOT_FOOD_SHARE": 0.5,
	"RIOT_FREEZE_SHARE": 0.35,
	"RIOT_INJURY_SHARE": 0.15,
	"RIOT_FOOD_SMALL": 6,
	"RIOT_FOOD_LARGE": 10,
	"RIOT_FOOD_GROWTH": 2,
	"FREEZE_DAYS": 1,
	"INJURY_DAYS": 3,
}

## The first T2 table: hungry, seed, [kind, is_large, days_left, riot_days] or
## null, and the next randi_range(1, 1000).
const FORMED := [
	[false, 1, null, 790],
	[false, 144, [GANG, false, 3, 0], 276],
	[false, 28, [GANG, true, 4, 0], 170],
	[false, 122, [BANDIT, false, 3, 0], 264],
	[false, 76, [BANDIT, true, 4, 0], 189],
	[false, 13, [RIOT, false, 3, 0], 431],
	[false, 105, [RIOT, true, 4, 0], 749],
	[true, 1, null, 790],
	[true, 74, [GANG, false, 3, 0], 743],
	[true, 28, [GANG, true, 4, 0], 170],
	[true, 122, [BANDIT, false, 3, 0], 264],
	[true, 150, [BANDIT, true, 4, 0], 412],
	[true, 76, [RIOT, false, 3, 0], 587],
	[true, 42, [RIOT, true, 4, 0], 499],
]

## The second T2 table: hungry, seed, whether a threat forms.
const THRESHOLDS := [
	[false, 16917, true],
	[false, 17834, false],
	[true, 2994, true],
	[true, 6938, false],
]

## The T3 table: null, then small and large gang, bandit and riot.
const ODDS := {
	false: [9209, 142, 55, 140, 62, 265, 127],
	true: [7631, 187, 88, 215, 105, 1208, 566],
}


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_t1_constants() -> String:
	var actual: Dictionary = (Balance as Script).get_script_constant_map()
	for constant: String in CONSTANTS:
		if not actual.has(constant):
			return "T1: Balance has no %s" % constant
		if actual[constant] != CONSTANTS[constant]:
			return "T1 %s: expected %s, got %s" % [
				constant, CONSTANTS[constant], actual[constant]
			]
	var sum := Balance.RIOT_FOOD_SHARE + Balance.RIOT_FREEZE_SHARE + Balance.RIOT_INJURY_SHARE
	if not is_equal_approx(sum, 1.0):
		return "T1: the riot shares add up to %s, not 1" % sum
	return ""


func test_t2_form_every_kind_and_size() -> String:
	for row: Array in FORMED:
		var label := "T2 seed %d, hungry %s" % [row[1], row[0]]
		var rng := _rng(row[1])
		var threat := Threat.form(rng, row[0])
		var actual: Variant = null
		if threat != null:
			actual = [threat.kind, threat.is_large, threat.days_left, threat.riot_days]
		if actual != row[2]:
			return "%s: expected %s, got %s" % [label, row[2], actual]
		var next := rng.randi_range(1, 1000)
		if next != row[3]:
			return "%s: expected next draw %d, got %d" % [label, row[3], next]
	return ""


func test_t2_thresholds() -> String:
	for row: Array in THRESHOLDS:
		var formed := Threat.form(_rng(row[1]), row[0]) != null
		if formed != row[2]:
			return "T2 threshold, seed %d, hungry %s: expected formed %s, got %s" % [
				row[1], row[0], row[2], formed
			]
	return ""


func test_t3_odds() -> String:
	for hungry: bool in ODDS:
		var counts := [0, 0, 0, 0, 0, 0, 0]
		for seed_value in range(1, 10001):
			var threat := Threat.form(_rng(seed_value), hungry)
			if threat == null:
				counts[0] += 1
			else:
				counts[1 + 2 * [GANG, BANDIT, RIOT].find(threat.kind) + int(threat.is_large)] += 1
		if counts != ODDS[hungry]:
			return "T3 hungry %s: expected %s, got %s" % [hungry, ODDS[hungry], counts]
	return ""
