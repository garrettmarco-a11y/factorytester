extends VBoxContainer
## Shows the day, the tribute countdown, the population, the food it eats and the
## hungry days in a row. It never changes the game.
## Spec: hub/specs/main-screen.md, rule M2

## With this many days left or fewer, the tribute line is marked.
const WARNING_DAYS := 3


## Shows the state of this game. The game is only read, and not kept.
func refresh(game: GameState) -> void:
	var days := game.tribute.days_until_due
	var mark := "[!] " if days <= WARNING_DAYS else ""
	var unit := "day" if days == 1 else "days"
	get_node("%DayLabel").text = "Day %d" % game.day
	get_node("%TributeLabel").text = "%sImperial Tribute Due: %d %s (%d Materials)" % [
		mark, days, unit, game.tribute.amount]
	get_node("%PopulationLabel").text = "Population: %s" % _with_commas(game.population.size)
	get_node("%FoodLabel").text = "Food: %d Biologics eaten each day" % game.population.food_needed()
	get_node("%HungerLabel").text = _hunger_text(game.population.hungry_days)


## Empty while the city is fed. The label stays visible then and keeps its
## height, so that nothing below the panel moves.
func _hunger_text(hungry_days: int) -> String:
	if hungry_days == 0:
		return ""
	return "[!] Hungry Days in a Row: %d of %d" % [hungry_days, Balance.HUNGRY_DAYS_LIMIT]


## The number with a comma between thousands. It is never negative.
func _with_commas(number: int) -> String:
	var text := str(number)
	for i in range(text.length() - 3, 0, -3):
		text = text.insert(i, ",")
	return text
