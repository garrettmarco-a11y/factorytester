extends RefCounted
## The 200-game balance check: tests T24 and T25 of hub/specs/daily-tick.md.
## They play whole games, so tuning a number in Balance may break them. If one
## fails after such a change, measure again and tell the owner. Never look for
## other seeds or limits to make it pass.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const LOGISTICS := Subordinate.GovernanceArea.LOGISTICS
const FAMINE := GameState.GameOverCause.FAMINE

const IDLE := "Nobody assigned"
const POLICY := "The simple policy"

# Seeds 201 to 400 are the block chosen in the spec, "How the seeds were chosen":
# of the ten blocks of 200 in seeds 1 to 2000, the first that meets every line.
# The line "no game ends before Day 40" does not hold for every seed: with the
# policy, about 1 game in 220 over those 2000 seeds ends before Day 40.
const FIRST_SEED := 201
const LAST_SEED := 400

## A game that gets this far is stopped, and fails the test.
const DAY_LIMIT := 1000

## T25: the last days for seeds 201, 202 and so on, for the current Balance.
const IDLE_LAST_DAYS: Array[int] = [15, 15, 15, 12, 15, 16, 14, 15, 17, 13]
const POLICY_LAST_DAYS: Array[int] = [98, 88, 98, 68, 108, 88, 108, 108, 128, 98]


func test_t24_nobody_assigned() -> String:
	var run := _play_run(IDLE)
	if run["error"] != "":
		return "T24 " + run["error"]
	var causes: Array = run["causes"]
	for i in causes.size():
		if causes[i] != FAMINE:
			return "T24 seed %d did not end with FAMINE. %s" % [FIRST_SEED + i, _summary(run)]
	if run["median"] < 13 or run["median"] > 18:
		return "T24 the median last day must be from 13 to 18. " + _summary(run)
	return ""


func test_t24_simple_policy() -> String:
	var run := _play_run(POLICY)
	if run["error"] != "":
		return "T24 " + run["error"]
	if run["lowest"] < 40:
		return "T24 the lowest last day must be 40 or more. " + _summary(run)
	if run["median"] <= 80:
		return "T24 the median last day must be above 80. " + _summary(run)
	return ""


func test_t25_exact_last_days() -> String:
	var wrong := PackedStringArray()
	for row: Array in [[IDLE, IDLE_LAST_DAYS], [POLICY, POLICY_LAST_DAYS]]:
		var expected: Array[int] = row[1]
		for i in expected.size():
			var seed_value := FIRST_SEED + i
			var game := _play_game(seed_value, row[0])
			if game["error"] != "":
				return "T25 " + game["error"]
			if game["last_day"] != expected[i]:
				wrong.append("%s, seed %d: expected last day %d, got %d"
						% [row[0], seed_value, expected[i], game["last_day"]])
	return "" if wrong.is_empty() else "T25 " + "; ".join(wrong)


## Plays one game for each seed. "causes" is in seed order. If "error" is not
## "", a game went wrong and the other values are missing.
func _play_run(run_name: String) -> Dictionary:
	var days: Array[int] = []
	var causes: Array[int] = []
	for seed_value in range(FIRST_SEED, LAST_SEED + 1):
		var game := _play_game(seed_value, run_name)
		if game["error"] != "":
			return {"error": game["error"]}
		days.append(game["last_day"])
		causes.append(game["cause"])

	var in_order := days.duplicate()
	in_order.sort()
	# The number of games is even: the average of the 100th and 101st of 200.
	@warning_ignore("integer_division")
	var upper_middle := in_order.size() / 2
	return {
		"error": "",
		"name": run_name,
		"causes": causes,
		"lowest": in_order[0],
		"lowest_seed": FIRST_SEED + days.find(in_order[0]),
		"median": (in_order[upper_middle - 1] + in_order[upper_middle]) / 2.0,
		"highest": in_order[-1],
	}


func _summary(run: Dictionary) -> String:
	return "%s: lowest last day %d (seed %d), median %.1f, highest %d" % [
			run["name"], run["lowest"], run["lowest_seed"], run["median"], run["highest"]]


## "One game" in the spec. The generator is new, and is seeded only once.
func _play_game(seed_value: int, run_name: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var state := GameState.new(rng)
	var ranked := _rank(state.subordinates)
	while not state.is_game_over():
		if state.day >= DAY_LIMIT:
			return {"error": "%s, seed %d: not over by Day %d" % [run_name, seed_value, DAY_LIMIT]}
		if run_name == POLICY:
			var refused := _assign_free(state, ranked)
			if refused != "":
				return {"error": "%s, seed %d, day %d: %s" % [run_name, seed_value, state.day, refused]}
		state.advance_tick()
	return {"error": "", "last_day": state.day, "cause": state.game_over_cause()}


## Highest average Logistics roll first. Array.sort_custom does not keep ties in
## order, so each one is put in by hand, after everyone who is at least as good.
func _rank(subordinates: Array[Subordinate]) -> Array[Subordinate]:
	var ranked: Array[Subordinate] = []
	for subordinate in subordinates:
		var place := 0
		while place < ranked.size() and _average_roll(ranked[place]) >= _average_roll(subordinate):
			place += 1
		ranked.insert(place, subordinate)
	return ranked


## Needs are ignored, because nothing in the game fulfils one.
func _average_roll(subordinate: Subordinate) -> float:
	var total := 0.0
	for sides in subordinate.get_stat(LOGISTICS).dice:
		total += (sides + 1) / 2.0
	return total


## Gives everyone who is free a task, in rank order. Returns "", or a message if
## an assignment was refused.
func _assign_free(state: GameState, ranked: Array[Subordinate]) -> String:
	for i in ranked.size():
		if ranked[i].current_task != "":
			continue
		var task_id := "quota"
		if i == 1 or (i == 2 and state.resources.biologics < 6 * state.population.food_needed()):
			task_id = "harvest"
		if not state.assign_subordinate_to_task(ranked[i].id, task_id):
			return "assigning %s to %s was refused" % [ranked[i].id, task_id]
	return ""
