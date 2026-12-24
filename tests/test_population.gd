extends RefCounted
## Tests T13 to T18 of hub/specs/resources.md.
## Each method starting with "test_" returns "" to pass, or a message to fail.


func _stockpile(biologics: int) -> ResourceStockpile:
	var s := ResourceStockpile.new()
	s.biologics = biologics
	return s


func _amounts(s: ResourceStockpile) -> Array:
	return [s.materials, s.biologics, s.minerals]


func _hungry(day: int, had: int) -> String:
	return "Day %d: The city went hungry. It needed 4 Biologics and had %d." % [day, had]


## Returns "" if equal, or a message starting with the label.
func _expect(label: String, actual: Variant, expected: Variant) -> String:
	if actual == expected:
		return ""
	return "%s: expected %s, got %s" % [label, str(expected), str(actual)]


## Feeds one population on day 2, day 3 and so on. Each meal is
## [biologics before, biologics after, hungry_days, starved, lines returned].
func _check_meals(label: String, meals: Array) -> String:
	var population := Population.new()
	var s := ResourceStockpile.new()
	for i in meals.size():
		var meal: Array = meals[i]
		var day: int = i + 2
		s.biologics = meal[0]
		var lines := Array(population.eat(s, day))
		var error := _expect("%s day %d [amounts, hungry_days, starved, size]" % [label, day],
				[_amounts(s), population.hungry_days, population.starved, population.size],
				[[50, meal[1], 20], meal[2], meal[3], 4000])
		if error == "":
			error = _expect("%s day %d lines" % [label, day], "\n".join(lines), "\n".join(meal[4]))
		if error != "":
			return error
	return ""


func test_t13_new_population() -> String:
	var in_a_game := GameState.new(RandomNumberGenerator.new()).population
	for population: Population in [Population.new(), in_a_game]:
		var label := "T13 %s [size, hungry_days, starved, food_needed]" % (
				"in a new game" if population == in_a_game else "on its own")
		var needed := population.food_needed()
		var error := _expect(label,
				[population.size, population.hungry_days, population.starved, needed],
				[4000, 0, false, 4])
		if error != "":
			return error
	return ""


func test_t14_one_meal() -> String:
	# [biologics before, biologics after, hungry_days, lines returned]
	for case in [
		[5, 1, 0, []],
		[4, 0, 0, []],
		[3, 0, 1, ["Day 5: The city went hungry. It needed 4 Biologics and had 3."]],
		[0, 0, 1, ["Day 5: The city went hungry. It needed 4 Biologics and had 0."]],
		[-2, -2, 1, ["Day 5: The city went hungry. It needed 4 Biologics and had 0."]],
	]:
		var population := Population.new()
		var s := _stockpile(case[0])
		var lines := Array(population.eat(s, 5))
		var error := _expect("T14 from %d [amounts, hungry_days, starved, size]" % case[0],
				[_amounts(s), population.hungry_days, population.starved, population.size],
				[[50, case[1], 20], case[2], false, 4000])
		if error == "":
			error = _expect("T14 from %d lines" % case[0], "\n".join(lines), "\n".join(case[3]))
		if error != "":
			return error
	return ""


func test_t15_full_meal_clears_the_count() -> String:
	var error := _check_meals("T15 first row", [
		[3, 0, 1, false, [_hungry(2, 3)]],
		[4, 0, 0, false, []],
	])
	if error != "":
		return error
	return _check_meals("T15 second row", [
		[3, 0, 1, false, [_hungry(2, 3)]],
		[0, 0, 2, false, [_hungry(3, 0)]],
		[4, 0, 0, false, []],
	])


func test_t16_three_in_a_row() -> String:
	return _check_meals("T16", [
		[3, 0, 1, false, ["Day 2: The city went hungry. It needed 4 Biologics and had 3."]],
		[0, 0, 2, false, ["Day 3: The city went hungry. It needed 4 Biologics and had 0."]],
		[0, 0, 3, true, ["Day 4: The city went hungry. It needed 4 Biologics and had 0.",
				"Day 4: FAMINE: The city has starved."]],
		[0, 0, 4, true, ["Day 5: The city went hungry. It needed 4 Biologics and had 0.",
				"Day 5: FAMINE: The city has starved."]],
		[4, 0, 0, true, []],
	])


func test_t17_not_in_a_row() -> String:
	return _check_meals("T17", [
		[0, 0, 1, false, [_hungry(2, 0)]],
		[0, 0, 2, false, [_hungry(3, 0)]],
		[4, 0, 0, false, []],
		[0, 0, 1, false, [_hungry(5, 0)]],
		[0, 0, 2, false, [_hungry(6, 0)]],
		[5, 1, 0, false, []],
		[0, 0, 1, false, [_hungry(8, 0)]],
		[0, 0, 2, false, [_hungry(9, 0)]],
	])


func test_t18_whole_days() -> String:
	var rng := RandomNumberGenerator.new()
	var state := GameState.new(rng)
	state.tasks = []
	state.resources.biologics = 0
	# After construction, which makes draws.
	rng.seed = 6
	# [day, amounts, hungry_days, cause]
	for row: Array in [
		[2, [52, 0, 22], 1, GameState.GameOverCause.NONE],
		[3, [55, 0, 24], 2, GameState.GameOverCause.NONE],
		[4, [58, 0, 25], 3, GameState.GameOverCause.FAMINE],
	]:
		state.advance_tick()
		var error := _expect("T18 [day, amounts, hungry_days, cause]",
				[state.day, _amounts(state.resources), state.population.hungry_days, state.game_over_cause()],
				row)
		if error != "":
			return error
	return _expect("T18 log", Array(state.events_log), [
		"Day 2: The city went hungry. It needed 4 Biologics and had 1.",
		"Day 3: The city went hungry. It needed 4 Biologics and had 2.",
		"Day 4: The city went hungry. It needed 4 Biologics and had 2.",
		"Day 4: FAMINE: The city has starved.",
	])
