class_name TestMainMenu
extends GdUnitTestSuite

const MENU: PackedScene = preload("res://ui/menus/main_menu.tscn")
const ID: String = "123456789012345678"

var _lobby: SteamLobby
var _menu: MainMenu


## The engine needs a moment to let go of a sound, and these can be the last tests.
func after() -> void:
	AudioManager.stop_sounds()
	await get_tree().create_timer(0.1).timeout


## With a false Steam: its answer never arrives, so the attempt lasts.
func before_test() -> void:
	_lobby = NetSession.get("_lobby")
	var steam: FakeSteam = auto_free(FakeSteam.new())
	steam.is_available = true
	NetSession.set("_lobby", SteamLobby.new(steam, NetSession.version))
	_menu = auto_free(MENU.instantiate())
	add_child(_menu)


func after_test() -> void:
	NetSession.set("_lobby", _lobby)


## An invitation of Steam enters without touching the menu.
func test_entering_a_lobby_shows_that_it_is_connecting() -> void:
	NetSession.join_lobby(ID)
	await _check_connecting()


func test_creating_a_lobby_shows_that_it_is_connecting() -> void:
	NetSession.create_lobby()
	await _check_connecting()


## To leave on purpose is not one. Not with the signal: the SceneRouter would open another menu.
func test_only_what_goes_wrong_is_an_error() -> void:
	var errors: Array[StringName] = []
	var note: Callable = func(reason_key: StringName) -> void: errors.append(reason_key)
	EventBus.error_reported.connect(note)
	_menu.call("_report", SessionLink.LEFT)
	assert_array(errors).is_empty()
	assert_str((_menu.get_node("%Message") as Label).text).is_empty()
	_menu.call("_report", NetSession.NO_STEAM)
	EventBus.error_reported.disconnect(note)
	var key: String = MainMenu.key_of(NetSession.NO_STEAM)
	assert_array(errors).is_equal([StringName(key)])
	assert_str((_menu.get_node("%Message") as Label).text).is_equal(key)


func test_how_to_play_shows_both_cards_and_comes_back() -> void:
	var cards: Control = _menu.get_node("%Cards")
	(_menu.get_node("%HowToPlay") as Button).pressed.emit()
	assert_bool(cards.visible).is_true()
	assert_bool((_menu.get_node("%Create") as Button).is_visible_in_tree()).is_false()
	(cards.get_node("%Back") as Button).pressed.emit()
	assert_bool(cards.visible).is_false()
	assert_bool((_menu.get_node("%Create") as Button).is_visible_in_tree()).is_true()


func test_the_key_of_the_menu_closes_how_to_play() -> void:
	var cards: HowToPlay = _menu.get_node("%Cards")
	(_menu.get_node("%HowToPlay") as Button).pressed.emit()
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	get_viewport().push_input(key)
	assert_bool(cards.visible).is_false()
	assert_bool((_menu.get_node("%Create") as Button).is_visible_in_tree()).is_true()


func _check_connecting() -> void:
	await get_tree().process_frame
	assert_str((_menu.get_node("%Message") as Label).text).is_equal("UI_MENU_CONNECTING")
	assert_bool((_menu.get_node("%Cancel") as Button).visible).is_true()
	assert_bool((_menu.get_node("%Create") as Button).disabled).is_true()
