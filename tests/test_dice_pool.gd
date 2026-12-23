extends RefCounted
## Tests T1 to T13 from hub/specs/dice-pools.md.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const D3 := DicePool.DieType.D3
const D6 := DicePool.DieType.D6
const D10 := DicePool.DieType.D10


func _pool(dice: Array[int]) -> DicePool:
	var pool := DicePool.new()
	pool.dice = dice
	return pool


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _check_text(label: String, dice: Array[int], expected: String) -> String:
	var text := str(_pool(dice))
	return "" if text == expected else "%s: expected '%s', got '%s'" % [label, expected, text]


## Rolls the pool for seeds 1 to 100 and compares the total and generator state
## with draws made by hand, in the order of `sides`, on a second generator.
func _check_draws(label: String, dice: Array[int], sides: Array[int]) -> String:
	for seed_value in range(1, 101):
		var rng := _rng(seed_value)
		var by_hand := _rng(seed_value)
		var total := _pool(dice).roll(rng)
		var expected := 0
		for s in sides:
			expected += by_hand.randi_range(1, s)
		if total != expected:
			return "%s seed %d: expected total %d, got %d" % [label, seed_value, expected, total]
		if rng.state != by_hand.state:
			return "%s seed %d: generator state differs from draws by hand" % [label, seed_value]
	return ""


func test_t1_die_types() -> String:
	var expected := {"D3": 3, "D6": 6, "D10": 10}
	var actual: Dictionary = DicePool.DieType
	return "" if actual == expected else "T1: expected %s, got %s" % [expected, actual]


func test_t2_single_die_ranges() -> String:
	var rng := _rng(1)
	for sides: int in [3, 6, 10]:
		var pool := _pool([sides])
		var seen := {}
		for i in 1000:
			seen[pool.roll(rng)] = true
		var results := seen.keys()
		results.sort()
		if results != range(1, sides + 1):
			return "T2 D%d: expected 1 to %d, got %s" % [sides, sides, results]
	return ""


func test_t3_draws_in_pool_order() -> String:
	return _check_draws("T3", [D10, D3, D6], [10, 3, 6])


func test_t4_one_draw_per_die() -> String:
	return _check_draws("T4", [D6, D6], [6, 6])


func test_t5_empty_pool_rolls_zero() -> String:
	var rng := _rng(1)
	var before := rng.state
	var total := _pool([]).roll(rng)
	if total != 0:
		return "T5: expected 0, got %d" % total
	return "" if rng.state == before else "T5: rolling an empty pool changed rng.state"


func test_t6_empty_pool_text() -> String:
	return _check_text("T6", [], "0")


func test_t7_single_die_text() -> String:
	for sides: int in [3, 6, 10]:
		var problem := _check_text("T7", [sides], "D%d" % sides)
		if problem != "":
			return problem
	return ""


func test_t8_two_of_a_kind_text() -> String:
	return _check_text("T8", [D6, D6], "2D6")


func test_t9_mixed_text() -> String:
	return _check_text("T9", [D10, D6, D6], "2D6+D10")


func test_t10_all_types_text() -> String:
	return _check_text("T10", [D10, D6, D3, D6, D10, D6], "D3+3D6+2D10")


func test_t11_large_count_text() -> String:
	var dice: Array[int] = []
	dice.resize(12)
	dice.fill(D6)
	return _check_text("T11", dice, "12D6")


func test_t12_die_added_later() -> String:
	var pool := _pool([D6])
	if str(pool) != "D6":
		return "T12: expected 'D6', got '%s'" % str(pool)
	pool.dice.append(D6)
	return "" if str(pool) == "2D6" else "T12: expected '2D6', got '%s'" % str(pool)


func test_t13_pool_unchanged() -> String:
	var original: Array[int] = [D10, D3, D6]
	var pool := _pool(original.duplicate())
	pool.roll(_rng(1))
	if pool.dice != original:
		return "T13: rolling changed dice to %s" % [pool.dice]
	var text := str(pool)
	if pool.dice != original:
		return "T13: making the text changed dice to %s" % [pool.dice]
	return "" if text == "D3+D6+D10" else "T13: expected 'D3+D6+D10', got '%s'" % text
