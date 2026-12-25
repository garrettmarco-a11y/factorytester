extends RefCounted
## The 200-game balance check: tests T24 and T25 of hub/specs/daily-tick.md.
## They play whole games, so tuning a number in Balance may break them. If one
## fails after such a change, measure again and tell the owner. Never look for
## other seeds or limits to make it pass.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const LOGISTICS := Subordinate.GovernanceArea.LOGISTICS
const SECURITY := Subordinate.GovernanceArea.SECURITY
const FAMINE := GameState.GameOverCause.FAMINE

const IDLE := "Nobody assigned"
const IGNORED := "Threats ignored"
const ANSWERED := "Threats answered"
const INFORMANTS := "Informants"
const NOBLES := "Nobles"

# The block chosen in the spec, "How the seeds were chosen": of the ten blocks of
# 200 in seeds 1 to 2000, the first that meets every line for all five runs.
const FIRST_SEED := 1
const LAST_SEED := 200

## A game that gets this far is stopped, and fails the test.
const DAY_LIMIT := 1000

## T25: the last days for seeds 1, 2 and so on, for the current Balance.
const LAST_DAYS := {
	IDLE: [9, 16, 15, 14, 15, 15, 15, 16, 15, 14],
	IGNORED: [28, 58, 19, 25, 88, 76, 17, 24, 45, 35],
	ANSWERED: [58, 128, 11, 78, 108, 118, 88, 88, 88, 88],
	INFORMANTS: [58, 128, 48, 88, 88, 118, 14, 98, 88, 88],
	NOBLES: [198, 198, 11, 98, 178, 208, 148, 108, 258, 168],
}

# Each run that has been played, by name. The runner uses one instance for the
# whole file, so "threats answered" is played once for the two tests that need it.
var _played := {}


func test_t24_nobody_assigned() -> String:
	var run := _play_run(IDLE)
	if run["error"] != "":
		return "T24 " + run["error"]
	if run["median"] < 13 or run["median"] > 18:
		return "T24 the median last day must be from 13 to 18. " + _summary(run)
	return ""


func test_t24_threats_ignored() -> String:
	var run := _play_run(IGNORED)
	if run["error"] != "":
		return "T24 " + run["error"]
	if run["median"] < 25 or run["median"] > 60:
		return "T24 the median last day must be from 25 to 60. " + _summary(run)
	if run["famines"] <= 100:
		return "T24 more than 100 games must end in FAMINE. " + _summary(run)
	return ""


func test_t24_threats_answered() -> String:
	var run := _play_run(ANSWERED)
	if run["error"] != "":
		return "T24 " + run["error"]
	if run["median"] <= 80:
		return "T24 the median last day must be above 80. " + _summary(run)
	# In whole numbers: at least 70 in 100. With no threats there is no share.
	if run["formed"] == 0 or run["averted"] * 100 < run["formed"] * 70:
		return "T24 at least 70% of threats must be averted. " + _summary(run)
	return ""


func test_t24_informants() -> String:
	var run := _play_run(INFORMANTS)
	if run["error"] != "":
		return "T24 " + run["error"]
	# In whole numbers: at least 85 in 100. With no threats there is no share.
	if run["formed"] == 0 or run["averted"] * 100 < run["formed"] * 85:
		return "T24 at least 85% of threats must be averted. " + _summary(run)
	return ""


## The baseline is measured here, on the same seeds, and is never a fixed number.
func test_t24_nobles() -> String:
	var baseline := _play_run(ANSWERED)
	if baseline["error"] != "":
		return "T24 " + baseline["error"]
	var run := _play_run(NOBLES)
	if run["error"] != "":
		return "T24 " + run["error"]
	if run["median"] < baseline["median"] + 30:
		return ("T24 the median last day must be at least 30 days later than in \"%s\", which is %.1f. "
				% [ANSWERED, baseline["median"]]) + _summary(run)
	return ""


func test_t25_exact_last_days() -> String:
	var wrong := PackedStringArray()
	for run_name: String in LAST_DAYS:
		var expected: Array = LAST_DAYS[run_name]
		for i in expected.size():
			var seed_value := FIRST_SEED + i
			var game := _play_game(seed_value, run_name)
			if game["error"] != "":
				return "T25 " + game["error"]
			if game["last_day"] != expected[i]:
				wrong.append("%s, seed %d: expected last day %d, got %d"
						% [run_name, seed_value, expected[i], game["last_day"]])
	return "" if wrong.is_empty() else "T25 " + "; ".join(wrong)


## Plays one game for each seed, unless this run was played before. If "error" is
## not "", a game went wrong and the other values are missing.
func _play_run(run_name: String) -> Dictionary:
	if not _played.has(run_name):
		_played[run_name] = _measure_run(run_name)
	return _played[run_name]


func _measure_run(run_name: String) -> Dictionary:
	var days: Array[int] = []
	var famines := 0
	var formed := 0
	var averted := 0
	for seed_value in range(FIRST_SEED, LAST_SEED + 1):
		var game := _play_game(seed_value, run_name)
		if game["error"] != "":
			return {"error": game["error"]}
		days.append(game["last_day"])
		if game["cause"] == FAMINE:
			famines += 1
		formed += game["formed"]
		averted += game["averted"]

	var in_order := days.duplicate()
	in_order.sort()
	# The number of games is even: the average of the 100th and 101st of 200.
	@warning_ignore("integer_division")
	var upper_middle := in_order.size() / 2
	return {
		"error": "",
		"name": run_name,
		"lowest": in_order[0],
		"lowest_seed": FIRST_SEED + days.find(in_order[0]),
		"median": (in_order[upper_middle - 1] + in_order[upper_middle]) / 2.0,
		"highest": in_order[-1],
		"famines": famines,
		"formed": formed,
		"averted": averted,
	}


func _summary(run: Dictionary) -> String:
	return ("%s: lowest last day %d (seed %d), median %.1f, highest %d, %d famines, "
			+ "%d threats formed, %d averted") % [
			run["name"], run["lowest"], run["lowest_seed"], run["median"], run["highest"],
			run["famines"], run["formed"], run["averted"]]


## "One game" in the spec. The generator is new, and is seeded only once.
func _play_game(seed_value: int, run_name: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var state := GameState.new(rng)
	var ranked := _rank(state.subordinates)
	while not state.is_game_over():
		if state.day >= DAY_LIMIT:
			return {"error": "%s, seed %d: not over by Day %d" % [run_name, seed_value, DAY_LIMIT]}
		var refused := ""
		if run_name == NOBLES and state.can_call_in_tribute_hold() and not state.call_in_tribute_hold():
			refused = "calling in the tribute hold was refused"
		if refused == "" and run_name in [ANSWERED, INFORMANTS, NOBLES]:
			refused = _answer_threat(state)
		if refused == "" and run_name != IDLE:
			refused = _assign_free(state, ranked, run_name)
		if refused != "":
			return {"error": "%s, seed %d, day %d: %s" % [run_name, seed_value, state.day, refused]}
		state.advance_tick()

	var formed := 0
	var averted := 0
	for line in state.events_log:
		if line.contains("THREAT:"):
			formed += 1
		if line.ends_with("was averted."):
			averted += 1
	return {"error": "", "last_day": state.day, "cause": state.game_over_cause(),
			"formed": formed, "averted": averted}


## Highest average Logistics roll first. Array.sort_custom does not keep ties in
## order, so each one is put in by hand, after everyone who is at least as good.
func _rank(subordinates: Array[Subordinate]) -> Array[Subordinate]:
	var ranked: Array[Subordinate] = []
	for subordinate in subordinates:
		var place := 0
		while place < ranked.size() \
				and _average_roll(ranked[place], LOGISTICS) >= _average_roll(subordinate, LOGISTICS):
			place += 1
		ranked.insert(place, subordinate)
	return ranked


## Needs are ignored, because nothing in the game fulfils one.
func _average_roll(subordinate: Subordinate, area: Subordinate.GovernanceArea) -> float:
	var total := 0.0
	for sides in subordinate.get_stat(area).dice:
		total += (sides + 1) / 2.0
	return total


## Gives everyone who is free and uninjured a task, in rank order. The task goes
## with the rank, and only rank 3 ever has a choice. Returns "", or a message if an
## assignment was refused.
func _assign_free(state: GameState, ranked: Array[Subordinate], run_name: String) -> String:
	for i in ranked.size():
		if ranked[i].current_task != "" or ranked[i].injured_days > 0:
			continue
		var task_id := "quota"
		if i == 1:
			task_id = "harvest"
		elif i == 2:
			task_id = _choose_for_rank_3(state, run_name)
		if not state.assign_subordinate_to_task(ranked[i].id, task_id):
			return "assigning %s to %s was refused" % [ranked[i].id, task_id]
	return ""


## Low food always means Harvest. Otherwise it is the task that the run adds, if it
## is there and what it grants is running out, or else Quota.
func _choose_for_rank_3(state: GameState, run_name: String) -> String:
	if state.resources.biologics < 6 * state.population.food_needed():
		return "harvest"
	if run_name == INFORMANTS and state.has_task("informants") and state.informant_days < 3:
		return "informants"
	if run_name == NOBLES and state.has_task("nobles") and state.nobles_favours < 2:
		return "nobles"
	return "quota"


## Sends the best uninjured Security roller to a response task that nobody is on,
## busy or not. With a tie, the first in `subordinates`. Returns "", or a message
## if the assignment was refused.
func _answer_threat(state: GameState) -> String:
	for task in state.tasks:
		if not task.is_response or not task.assigned_subordinates.is_empty():
			continue
		var best: Subordinate = null
		for subordinate in state.subordinates:
			if subordinate.injured_days > 0:
				continue
			if best == null or _average_roll(subordinate, SECURITY) > _average_roll(best, SECURITY):
				best = subordinate
		if best != null and not state.assign_subordinate_to_task(best.id, task.id):
			return "assigning %s to %s was refused" % [best.id, task.id]
	return ""
