extends VBoxContainer
## Shows the day and the tribute countdown. It never changes the game.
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
