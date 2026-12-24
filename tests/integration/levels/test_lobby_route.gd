class_name TestLobbyRoute
extends GdUnitTestSuite
## The route of tools/instances.py --rounds in the lobby.


## Always a whole match: a chef and the four ingredients, and nobody repeats.
func test_everybody_is_somebody_else_in_each_match() -> void:
	var seen: Dictionary[Array, bool] = {}
	for round_index: int in LobbyRoute.PLAYERS:
		var cast: Array[StringName] = []
		for place: int in LobbyRoute.PLAYERS:
			var character: StringName = LobbyRoute.character_for(place, round_index)
			cast.append(character)
			seen[[place, character]] = true
		assert_array(cast).contains_exactly_in_any_order(GameConfig.CHARACTERS)
	assert_int(seen.size()).is_equal(LobbyRoute.PLAYERS * LobbyRoute.PLAYERS)


func test_nobody_presses_anything_unless_it_is_asked_for() -> void:
	var lobby: Node = auto_free(Node.new())
	LobbyRoute.add_if_requested(lobby)
	assert_int(lobby.get_child_count()).is_equal(0)
