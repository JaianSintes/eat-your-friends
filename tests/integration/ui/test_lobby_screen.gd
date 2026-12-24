class_name TestLobbyScreen
extends GdUnitTestSuite

const LOBBY: PackedScene = preload("res://ui/lobby/lobby.tscn")
const GUEST: int = 7


## A connection of a client that carries nothing.
class GuestPeer:
	extends MultiplayerPeerExtension

	func _get_unique_id() -> int:
		return GUEST

	func _get_connection_status() -> ConnectionStatus:
		return CONNECTION_CONNECTED

	func _is_server() -> bool:
		return false

	func _get_available_packet_count() -> int:
		return 0

	func _poll() -> void:
		pass

	func _close() -> void:
		pass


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
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_link.set("_roster", null)
	NetSession.choices.current = LobbyChoices.new()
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


## With enough players, Start waits for the button of the others.
func test_the_host_starts_when_everybody_is_ready() -> void:
	for player_id: int in [8, 9]:
		_roster.add(player_id, "")
	NetSession.choices.changed.emit()
	assert_bool(_button("%Start").disabled).is_true()
	assert_str(_hint()).is_equal("UI_LOBBY_NOT_ALL_READY")
	for player_id: int in [GUEST, 8, 9]:
		NetSession.choices.current.set_ready(player_id, true)
	NetSession.choices.changed.emit()
	assert_bool(_button("%Start").disabled).is_false()
	assert_str(_hint()).is_empty()
	assert_bool(_button("%Ready").visible).is_false()


func test_who_is_not_the_host_says_that_it_is_ready() -> void:
	var asked: Array[bool] = []
	_be_the_guest()
	var button: Button = _button("%Ready")
	button.toggled.disconnect(NetSession.choices.set_ready)
	button.toggled.connect(func(value: bool) -> void: asked.append(value))
	assert_bool(button.visible).is_true()
	assert_bool(_button("%Start").visible).is_false()
	assert_str(_hint()).is_equal("UI_LOBBY_PRESS_READY")
	button.button_pressed = true
	assert_array(asked).is_equal([true])
	NetSession.choices.current.set_ready(GUEST, true)
	NetSession.choices.changed.emit()
	assert_str(_hint()).is_equal("UI_LOBBY_WAITING")
	# After a match everybody says it again. The button does not ask on its own.
	NetSession.choices.return_to_lobby()
	assert_bool(button.button_pressed).is_false()
	assert_array(asked).is_equal([true])


## The same screen for somebody that is not the host.
func _be_the_guest() -> void:
	multiplayer.multiplayer_peer = GuestPeer.new()
	_lobby.free()
	_lobby = auto_free(LOBBY.instantiate())
	add_child(_lobby)


func _button(path: String) -> Button:
	return _lobby.get_node(path)


func _hint() -> String:
	return (_lobby.get_node("%Hint") as Label).text


func _color_of(player_id: int) -> Color:
	var labels: Dictionary[int, Label] = _lobby.get("_labels")
	return labels[player_id].modulate
