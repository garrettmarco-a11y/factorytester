extends VBoxContainer
## Shows the day, the tribute countdown, the population, the food it eats, the
## hungry days in a row, the threat, the work freeze, the informants and the banked
## favours, and reports presses of the favour buttons. It never changes the game.
## The lines from the hungry days down are empty when there is nothing to say. Their
## labels and rows stay visible then and keep their height, so that nothing below
## the panel moves. Only the buttons are hidden.
## The button signals are connected in scenes/ui/status_panel.tscn.
## Spec: hub/specs/main-screen.md, rules M2 and M17

signal garrison_pressed
signal delay_pressed
signal hold_pressed

## With this many days left or fewer, the tribute line is marked.
const WARNING_DAYS := 3


## Shows the state of this game. The game is only read, and not kept.
func refresh(game: GameState) -> void:
	var days := game.tribute.days_until_due
	var mark := "[!] " if days <= WARNING_DAYS else ""
	get_node("%DayLabel").text = "Day %d" % game.day
	get_node("%TributeLabel").text = "%sImperial Tribute Due: %s (%d Materials)" % [
		mark, _days_text(days), game.tribute.amount]
	get_node("%PopulationLabel").text = "Population: %s" % _with_commas(game.population.size)
	get_node("%FoodLabel").text = "Food: %d Biologics eaten each day" % game.population.food_needed()
	get_node("%HungerLabel").text = _hunger_text(game.population.hungry_days)
	get_node("%ThreatLabel").text = _threat_text(game.threat)
	get_node("%FreezeLabel").text = _freeze_text(game.frozen_days)
	get_node("%InformantsLabel").text = _informants_text(game)
	_show_favours(game)


## Shows each favour line and its buttons once the faction's task has arrived.
## Whether a favour can be called in is always the answer of GameState, which also
## says no after game over.
func _show_favours(game: GameState) -> void:
	var has_garrison := game.has_task("garrison")
	get_node("%SoldiersLabel").text = _soldiers_text(game) if has_garrison else ""
	get_node("%GarrisonButton").visible = has_garrison
	get_node("%GarrisonButton").disabled = not game.can_call_in_garrison()
	var has_nobles := game.has_task("nobles")
	get_node("%NoblesLabel").text = _nobles_text(game) if has_nobles else ""
	get_node("%DelayButton").visible = has_nobles
	get_node("%DelayButton").disabled = not game.can_call_in_tribute_delay()
	get_node("%HoldButton").visible = has_nobles
	get_node("%HoldButton").disabled = not game.can_call_in_tribute_hold()


## Empty while the city is fed.
func _hunger_text(hungry_days: int) -> String:
	if hungry_days == 0:
		return ""
	return "[!] Hungry Days in a Row: %d of %d" % [hungry_days, Balance.HUNGRY_DAYS_LIMIT]


## Empty without a threat. Whether a riot has broken out is read from riot_days
## alone.
func _threat_text(threat: Threat) -> String:
	if threat == null:
		return ""
	if threat.riot_days > 0:
		return "[!] Threat: %s, has lasted %s" % [threat.full_name(), _days_text(threat.riot_days)]
	return "[!] Threat: %s, strikes in %s" % [threat.full_name(), _days_text(threat.days_left)]


## Empty unless work is frozen, with or without a threat.
func _freeze_text(frozen_days: int) -> String:
	if frozen_days == 0:
		return ""
	return "[!] Work Frozen: paying tasks will not advance on the next day"


## Empty until the task that hires informants has arrived.
func _informants_text(game: GameState) -> String:
	if not game.has_task("informants"):
		return ""
	if game.informant_days == 0:
		return "Informants: not active"
	return "Informants: active for %s" % _days_text(game.informant_days)


func _soldiers_text(game: GameState) -> String:
	return "Soldiers' Favours: %d of %d" % [game.soldiers_favours, Balance.FAVOUR_LIMIT]


func _nobles_text(game: GameState) -> String:
	var hold := " (hold waiting)" if game.tribute.is_held else ""
	return "Nobles' Favours: %d of %d%s" % [game.nobles_favours, Balance.FAVOUR_LIMIT, hold]


func _days_text(days: int) -> String:
	return "1 day" if days == 1 else "%d days" % days


## The number with a comma between thousands. It is never negative.
func _with_commas(number: int) -> String:
	var text := str(number)
	for i in range(text.length() - 3, 0, -3):
		text = text.insert(i, ",")
	return text


func _on_garrison_button_pressed() -> void:
	garrison_pressed.emit()


func _on_delay_button_pressed() -> void:
	delay_pressed.emit()


func _on_hold_button_pressed() -> void:
	hold_pressed.emit()
