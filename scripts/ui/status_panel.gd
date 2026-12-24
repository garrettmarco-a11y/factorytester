extends VBoxContainer
## Shows the day, the tribute countdown, the population, the food it eats, the
## hungry days in a row, the threat and the work freeze. It never changes the game.
## The last three lines are empty when there is nothing to say. Their labels stay
## visible then and keep their height, so that nothing below the panel moves.
## Spec: hub/specs/main-screen.md, rule M2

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


func _days_text(days: int) -> String:
	return "1 day" if days == 1 else "%d days" % days


## The number with a comma between thousands. It is never negative.
func _with_commas(number: int) -> String:
	var text := str(number)
	for i in range(text.length() - 3, 0, -3):
		text = text.insert(i, ",")
	return text
