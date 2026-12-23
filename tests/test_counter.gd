extends RefCounted
## Each method starting with "test_" returns "" to pass, or a message to fail.

const CounterScript := preload("res://scripts/counter.gd")


func test_starts_at_zero() -> String:
	var c = CounterScript.new()
	return "" if c.value == 0 else "expected 0, got %d" % c.value


func test_add() -> String:
	var c = CounterScript.new()
	c.add(2)
	c.add(3)
	return "" if c.value == 5 else "expected 5, got %d" % c.value


func test_subtract() -> String:
	var c = CounterScript.new()
	c.add(5)
	c.subtract(2)
	if c.value != 3:
		return "expected 3, got %d" % c.value
	c.subtract(4)
	return "" if c.value == -1 else "expected -1, got %d" % c.value


func test_reset() -> String:
	var c = CounterScript.new()
	c.add(7)
	c.reset()
	return "" if c.value == 0 else "expected 0, got %d" % c.value
