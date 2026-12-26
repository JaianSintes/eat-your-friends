class_name TestMatchMenu
extends GdUnitTestSuite
## The menu over the match: the voice of each one and the way out.

const MENU: PackedScene = preload("res://ui/menus/match_menu.tscn")
const GUEST: int = 7

var _link: SessionLink
var _roster: SessionRoster
var _menu: MatchMenu


## The engine needs a moment to let go of a sound, and these can be the last tests.
func after() -> void:
	AudioManager.stop_sounds()
	await get_tree().create_timer(0.1).timeout


## A session without a network: a real one would change the scene.
func before_test() -> void:
	_link = NetSession.get("_link")
	_roster = SessionRoster.new()
	_roster.add(SessionLink.HOST_ID, "Host")
	_roster.add(GUEST, "Guest")
	_link.set("_roster", _roster)
	NetSession.voice.volumes = PlayerVolumes.new()
	_menu = auto_free(MENU.instantiate())
	add_child(_menu)


func after_test() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_link.set("_roster", null)
	NetSession.voice.volumes = PlayerVolumes.new()


func test_each_one_of_the_others_has_its_volume() -> void:
	_menu.open()
	var cells: Array[Node] = _cells()
	assert_array(cells).has_size(3)
	assert_str((cells[0] as Label).text).is_equal("Guest")
	(cells[1] as HSlider).value = 0.5
	(cells[2] as CheckBox).button_pressed = true
	assert_float(NetSession.voice.volumes.volume_of(GUEST)).is_equal(0.5)
	assert_bool(NetSession.voice.volumes.is_silenced(GUEST)).is_true()


func test_it_remembers_what_was_chosen() -> void:
	NetSession.voice.volumes.set_volume(GUEST, 0.25)
	NetSession.voice.volumes.silence(GUEST, true)
	_menu.open()
	assert_float((_cells()[1] as HSlider).value).is_equal(0.25)
	assert_bool((_cells()[2] as CheckBox).button_pressed).is_true()


func test_who_leaves_disappears() -> void:
	_menu.open()
	var alone: Label = _menu.get_node("%Alone")
	assert_bool(alone.visible).is_false()
	_roster.remove(GUEST)
	EventBus.player_left.emit(GUEST)
	assert_array(_cells()).is_empty()
	assert_bool(alone.visible).is_true()


## The one that is being moved cannot disappear because another player leaves.
func test_the_rows_of_the_rest_stay() -> void:
	_roster.add(8, "Second")
	_menu.open()
	var slider: Node = _cells()[4]
	_roster.remove(GUEST)
	EventBus.player_left.emit(GUEST)
	assert_array(_cells()).has_size(3)
	assert_object(_cells()[1]).is_same(slider)


func test_the_host_has_to_say_twice_that_it_leaves() -> void:
	var is_closed: Array[bool] = [false]
	_menu.closed.connect(func() -> void: is_closed[0] = true)
	_menu.open()
	(_menu.get_node("%Leave") as Button).pressed.emit()
	assert_bool(NetSession.is_active()).is_true()
	assert_bool((_menu.get_node("%Confirmation") as Control).visible).is_true()
	assert_bool((_menu.get_node("%Main") as Control).visible).is_false()
	(_menu.get_node("%Stay") as Button).pressed.emit()
	assert_bool(is_closed[0]).is_true()
	_menu.open()
	assert_bool((_menu.get_node("%Confirmation") as Control).visible).is_false()


func test_both_ways_out_end_the_session() -> void:
	# What follows the end would change the scene.
	var follow: Callable = _link.ended.get_connections().filter(_is_of_the_session)[0]["callable"]
	_link.ended.disconnect(follow)
	(_menu.get_node("%End") as Button).pressed.emit()
	assert_bool(NetSession.is_active()).is_false()
	_link.set("_roster", _roster)
	multiplayer.multiplayer_peer = GuestPeer.new(GUEST)
	_menu.ask_to_leave()
	assert_bool(NetSession.is_active()).is_false()
	assert_bool((_menu.get_node("%Confirmation") as Control).visible).is_false()
	_link.ended.connect(follow)


func _is_of_the_session(connection: Dictionary) -> bool:
	var callable: Callable = connection["callable"]
	return callable.get_object() == NetSession


func _cells() -> Array[Node]:
	return _menu.get_node("%Players").get_children()
