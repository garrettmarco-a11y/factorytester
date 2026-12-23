extends VBoxContainer
## Shows the three stockpiles. It never changes the game.
## Spec: hub/specs/main-screen.md, rule M6


## Shows the stockpiles of this game. The game is only read, and not kept.
func refresh(game: GameState) -> void:
	get_node("%MaterialsLabel").text = "Materials: %d" % game.resources.materials
	get_node("%BiologicsLabel").text = "Biologics: %d" % game.resources.biologics
	get_node("%MineralsLabel").text = "Minerals: %d" % game.resources.minerals
