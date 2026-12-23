extends RefCounted
## Test T14 from hub/specs/main-screen.md, under "Resources" (rule M6).
## Each method starting with "test_" returns "" to pass, or a message to fail.

const TAB := preload("res://scenes/ui/resources_tab.tscn")


func _new_game() -> GameState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	return GameState.new(rng)


func _set_amounts(game: GameState, materials: int, biologics: int, minerals: int) -> void:
	game.resources.materials = materials
	game.resources.biologics = biologics
	game.resources.minerals = minerals


## Returns "" if the three named labels have these texts, or a message.
func _check_lines(tab: Control, label: String, materials: String, biologics: String, minerals: String) -> String:
	var expected := {
		"%MaterialsLabel": materials,
		"%BiologicsLabel": biologics,
		"%MineralsLabel": minerals,
	}
	for path in expected:
		var text: String = tab.get_node(path).text
		if text != expected[path]:
			return "%s: %s expected '%s', got '%s'" % [label, path, expected[path], text]
	return ""


func test_t14_amounts_after_each_refresh() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	tab.refresh(game)
	var error := _check_lines(tab, "T14 (new game)",
			"Materials: 50", "Biologics: 30", "Minerals: 20")
	_set_amounts(game, 0, 7, 1200)
	tab.refresh(game)
	if error == "":
		error = _check_lines(tab, "T14 (second refresh)",
				"Materials: 0", "Biologics: 7", "Minerals: 1200")
	tab.free()
	return error


## The labels from top to bottom are the heading and the three lines, and
## nothing else.
func test_m6_heading_then_lines_in_order() -> String:
	var tab: Control = TAB.instantiate()
	tab.refresh(_new_game())
	var texts := []
	for label in tab.find_children("*", "Label", true, false):
		texts.append(label.text)
	var heading: Label = tab.find_children("*", "Label", true, false)[0]
	var variation := heading.theme_type_variation
	tab.free()
	var expected := ["RESOURCE STOCKPILES", "Materials: 50", "Biologics: 30", "Minerals: 20"]
	if texts != expected:
		return "M6: expected the labels %s, got %s" % [expected, texts]
	if variation != &"HeadingLabel":
		return "M6: the heading has theme_type_variation '%s'" % variation
	return ""


func test_m6_refresh_does_not_change_the_game() -> String:
	var tab: Control = TAB.instantiate()
	var game := _new_game()
	_set_amounts(game, 0, 7, 1200)
	var rng_state := game.rng.state
	tab.refresh(game)
	tab.free()
	var amounts := [game.resources.materials, game.resources.biologics, game.resources.minerals]
	if amounts != [0, 7, 1200]:
		return "M6: refresh changed the amounts to %s" % [amounts]
	if game.rng.state != rng_state:
		return "M6: refresh changed rng.state"
	return ""
