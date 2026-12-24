extends VBoxContainer
## Shows the whole events log. It never changes the game.
## Spec: hub/specs/main-screen.md, rule M10


## Shows every entry of this game's log, oldest first. The game is only read,
## and not kept.
##
## The label has scroll_following on: it follows the end by itself, and keeps its
## place while the player is scrolled up. That only works if text is added.
## Setting `text` jumps to the end, and clear() makes it follow the end again,
## which is what a new game needs.
func refresh(game: GameState) -> void:
	var log_text: RichTextLabel = get_node("%LogText")
	var new_text := "\n".join(game.events_log)
	var shown := log_text.get_parsed_text()
	if not new_text.begins_with(shown):
		log_text.clear()
		shown = ""
	if new_text.length() > shown.length():
		log_text.add_text(new_text.substr(shown.length()))
