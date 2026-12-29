class_name TestLobbySize
extends GdUnitTestSuite
## Development: the host chooses the size of the ingredients in the lobby, until the author chooses
## one for good (GDD §4.1).

const LOBBY: PackedScene = preload("res://ui/lobby/lobby.tscn")

var _link: SessionLink = NetSession.get("_link")


## A session without a network: a real one would change the scene.
func before_test() -> void:
	var roster: SessionRoster = SessionRoster.new()
	roster.add(SessionLink.HOST_ID, "Host")
	_link.set("_roster", roster)


func after_test() -> void:
	_link.set("_roster", null)
	NetSession.choices.current = LobbyChoices.new()
	GameConfig.debug_ingredient_size = 0


func test_each_press_goes_to_the_next_size() -> void:
	var lobby: LobbyScreen = auto_free(LOBBY.instantiate())
	add_child(lobby)
	var button: Button = lobby.get_node("%Size")
	assert_bool(button.visible).is_true()
	var seen: Array[int] = []
	for _press: int in GameConfig.SIZES.size():
		var size: int = GameConfig.wanted_ingredient_size()
		assert_str(button.text).is_equal(tr("UI_LOBBY_SIZE") % size)
		seen.append(size)
		button.pressed.emit()
	assert_array(seen).contains_exactly_in_any_order(GameConfig.SIZES)
	assert_int(GameConfig.wanted_ingredient_size()).is_equal(seen[0])
