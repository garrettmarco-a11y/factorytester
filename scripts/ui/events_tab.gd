extends VBoxContainer
## Shows the end of the events log. It never changes the game.
## Spec: hub/specs/main-screen.md, rule M10

const MAX_ENTRIES := 50


## Shows the newest entries of this game's log, oldest first, and scrolls to the
## end. The game is only read, and not kept.
func refresh(game: GameState) -> void:
	var log_text: RichTextLabel = get_node("%LogText")
	var first := maxi(0, game.events_log.size() - MAX_ENTRIES)
	# With scroll_following on, new text is followed to its end once it is laid
	# out, even if the tab is hidden now and opened later. Setting the same text
	# again does nothing, so the bar must be moved for a log that did not change.
	if is_inside_tree():
		var bar := log_text.get_v_scroll_bar()
		bar.value = bar.max_value
	log_text.text = "\n".join(game.events_log.slice(first))
