class_name TestLobbyScreen
extends GdUnitTestSuite

const LOBBY: PackedScene = preload("res://ui/lobby/lobby.tscn")
const GUEST: int = 7

var _link: SessionLink
var _lobby: LobbyScreen
var _roster: SessionRoster


## A session without a network: a real one would change the scene.
func before_test() -> void:
	_link = NetSession.get("_link")
	_roster = SessionRoster.new()
	_roster.add(SessionLink.HOST_ID, "Host")
	_roster.add(GUEST, "Guest")
	_link.set("_roster", _roster)
	_lobby = auto_free(LOBBY.instantiate())
	add_child(_lobby)


func after_test() -> void:
	_link.set("_roster", null)
	GameConfig.is_push_to_talk = false


func test_who_speaks_is_still_highlighted_when_somebody_leaves() -> void:
	EventBus.player_speaking_changed.emit(SessionLink.HOST_ID, true)
	assert_that(_color_of(SessionLink.HOST_ID)).is_equal(LobbyScreen.SPEAKING_COLOR)
	_roster.remove(GUEST)
	EventBus.player_left.emit(GUEST)
	assert_that(_color_of(SessionLink.HOST_ID)).is_equal(LobbyScreen.SPEAKING_COLOR)
	EventBus.player_speaking_changed.emit(SessionLink.HOST_ID, false)
	assert_that(_color_of(SessionLink.HOST_ID)).is_equal(Color.WHITE)


func test_the_way_of_speaking_is_chosen_here() -> void:
	var choice: Button = _lobby.get_node("%PushToTalk")
	choice.button_pressed = true
	assert_bool(GameConfig.is_push_to_talk).is_true()
	assert_str(choice.text).is_equal("UI_LOBBY_PUSH_TO_TALK")
	choice.button_pressed = false
	assert_bool(GameConfig.is_push_to_talk).is_false()
	assert_str(choice.text).is_equal("UI_LOBBY_OPEN_MICROPHONE")


func _color_of(player_id: int) -> Color:
	var labels: Dictionary[int, Label] = _lobby.get("_labels")
	return labels[player_id].modulate
