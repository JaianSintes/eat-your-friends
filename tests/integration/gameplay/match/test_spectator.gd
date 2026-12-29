class_name TestSpectator
extends GdUnitTestSuite
## Who is out of the match sees it from another player. The local player is the number 1.

const MATCH: PackedScene = preload("res://gameplay/match/match.tscn")
const ME: int = 1
const CHEF: int = 9
const CAST: Dictionary[int, StringName] = {5: &"potato", ME: &"carrot", 7: &"steak", CHEF: &"chef"}

var _scene: MatchScene
var _spectator: Spectator


func before_test() -> void:
	NetSession.set("_characters", CAST.duplicate())
	NetSession.ending.prepare(CAST, func(id: int) -> String: return "Ana" if id == 7 else "")
	_scene = auto_free(MATCH.instantiate())
	add_child(_scene)
	NetSession.everybody_loaded.emit()
	_spectator = _scene.get_node("Spectator")


func after_test() -> void:
	var nobody: Dictionary[int, StringName] = {}
	NetSession.set("_characters", nobody)
	NetSession.ending.prepare(nobody, Callable())


func test_nobody_is_followed_while_the_player_is_in_play() -> void:
	_eliminate(5)
	assert_int(_spectator.followed_id).is_equal(Spectator.NOBODY)
	assert_int(_seen_from()).is_equal(ME)
	assert_bool(_label().visible).is_false()


func test_who_escapes_follows_the_match_too() -> void:
	EventBus.ingredient_escaped.emit(5)
	assert_int(_spectator.followed_id).is_equal(Spectator.NOBODY)
	EventBus.ingredient_escaped.emit(ME)
	assert_int(_seen_from()).is_equal(7)


func test_an_eliminated_one_changes_of_player_in_both_directions() -> void:
	_eliminate(ME)
	assert_int(_seen_from()).is_equal(5)
	var order: Array[int] = []
	for step: int in [1, 1, 1, -1, -1]:
		_spectator.follow_next(step)
		order.append(_seen_from())
	assert_array(order).is_equal([7, CHEF, 5, CHEF, 7])


func test_the_buttons_of_the_mouse_change_of_player() -> void:
	_eliminate(ME)
	# With the menu open, the click only closes it.
	_spectator.is_mouse_captured = func() -> bool: return false
	_click(MOUSE_BUTTON_LEFT)
	assert_int(_seen_from()).is_equal(5)
	_spectator.is_mouse_captured = func() -> bool: return true
	_click(MOUSE_BUTTON_LEFT)
	assert_int(_seen_from()).is_equal(7)
	_click(MOUSE_BUTTON_RIGHT)
	assert_int(_seen_from()).is_equal(5)


## It sees the arms of the followed one, and not its head, that has the camera inside.
func test_only_the_followed_one_is_seen_from_inside() -> void:
	_eliminate(ME)
	assert_bool(_is_seen_from_inside(5)).is_true()
	assert_bool(_is_seen_from_inside(7)).is_false()
	_spectator.follow_next(1)
	assert_bool(_is_seen_from_inside(5)).is_false()
	assert_bool(_is_seen_from_inside(7)).is_true()
	for id: int in [5, 7]:
		assert_bool(_visual(id).visible).is_true()


func test_if_the_followed_one_is_out_it_follows_another() -> void:
	_eliminate(ME)
	_eliminate(5)
	assert_int(_seen_from()).is_equal(7)
	EventBus.player_left.emit(7)
	assert_int(_seen_from()).is_equal(CHEF)
	# With only one left there is nobody else to change to.
	_spectator.follow_next(1)
	assert_int(_seen_from()).is_equal(CHEF)


func test_another_one_that_is_out_changes_nothing() -> void:
	_eliminate(ME)
	_eliminate(7)
	assert_int(_seen_from()).is_equal(5)
	_spectator.follow_next(1)
	assert_int(_seen_from()).is_equal(CHEF)


func test_the_screen_says_who_it_is_and_how_many_are_left() -> void:
	_eliminate(ME)
	_spectator.follow_next(1)
	assert_bool(_label().visible).is_true()
	assert_str((_label().get_node("Player") as Label).text).is_equal("Watching Ana (Steak)")
	assert_str((_label().get_node("Left") as Label).text).is_equal("Ingredients left: 2")
	_eliminate(5)
	assert_str((_label().get_node("Left") as Label).text).is_equal("Ingredients left: 1")
	EventBus.match_aborted.emit(MatchEnd.CHEF_LEFT)
	assert_bool(_label().visible).is_false()
	# Its text does not come back if somebody leaves while the results are on the screen.
	EventBus.player_left.emit(7)
	assert_int(_seen_from()).is_equal(CHEF)
	assert_bool(_label().visible).is_false()


## What is on the screen of the match is of who plays (GDD §8.5).
func test_who_is_out_does_not_see_its_slots() -> void:
	var slots: ItemSlots = _scene.get_node("%ItemSlots")
	await get_tree().process_frame
	assert_bool(slots.visible).is_true()
	_eliminate(ME)
	await get_tree().process_frame
	assert_bool(slots.visible).is_false()


## The host decides who hears whom with these places.
func test_who_is_out_has_no_place_for_its_voice() -> void:
	_eliminate(ME)
	var places: Dictionary[int, Vector3] = NetSession.voice.places.call()
	assert_array(places.keys()).contains_exactly_in_any_order([5, 7, CHEF])
	assert_bool(NetSession.voice.is_spectator(ME)).is_true()
	var following: Dictionary[int, int] = NetSession.voice.get("_following")
	assert_int(following[ME]).is_equal(5)
	_spectator.follow_next(1)
	assert_int(following[ME]).is_equal(7)


## A wall between them muffles the voice for who watches, not for its own body.
func test_it_hears_the_walls_of_the_followed_one() -> void:
	_eliminate(ME)
	const HEIGHT: float = 100.0
	const PLACES: Dictionary[int, float] = {5: 0.0, CHEF: 4.0, 7: 7.0}
	for player_id: int in PLACES:
		var player: PlayerBase = _scene.get_node(str(player_id))
		player.process_mode = Node.PROCESS_MODE_DISABLED
		player.global_position = Vector3(PLACES[player_id], HEIGHT, 0.0)
	_add_wall(Vector3(2.0, HEIGHT, 0.0))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var chef: PlayerBase = _scene.get_node(str(CHEF))
	var speaker: VoiceSpeaker = auto_free(VoiceSpeaker.create(GameConfig.balance))
	add_child(speaker)
	speaker.global_position = chef.head().global_position
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(_is_muffled(speaker)).is_true()
	_spectator.follow_next(1)
	assert_int(_seen_from()).is_equal(7)
	var start: int = Time.get_ticks_msec()
	while _is_muffled(speaker) and Time.get_ticks_msec() < start + 1000:
		await get_tree().process_frame
	assert_bool(_is_muffled(speaker)).is_false()


## The tension of the music is of the ears that listen (B4-D34).
func test_it_hears_the_danger_of_the_followed_one() -> void:
	const HEIGHT: float = 100.0
	var full: float = GameConfig.balance.music_tension_full
	var places: Dictionary[int, float] = {
		CHEF: 0.0, 5: full, 7: GameConfig.balance.music_tension_start, ME: -full
	}
	for player_id: int in places:
		var player: PlayerBase = _scene.get_node(str(player_id))
		player.process_mode = Node.PROCESS_MODE_DISABLED
		player.global_position = Vector3(places[player_id], HEIGHT, 0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(AudioManager.tension).is_equal_approx(1.0, 0.01)
	_eliminate(ME)
	for expected: float in [1.0, 0.0, 0.0]:
		await get_tree().process_frame
		await get_tree().process_frame
		assert_float(AudioManager.tension).is_equal_approx(expected, 0.01)
		_spectator.follow_next(1)


func _is_muffled(speaker: VoiceSpeaker) -> bool:
	var occlusion: Occlusion = speaker.get("_occlusion")
	return occlusion.cutoff_hz() < VoiceSpeaker.NO_FILTER_HZ


func _add_wall(place: Vector3) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(0.2, 10.0, 10.0)
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	var wall: StaticBody3D = auto_free(StaticBody3D.new())
	wall.collision_layer = CollisionLayers.WORLD_WALLS
	wall.add_child(collision)
	wall.position = place
	add_child(wall)


func _click(button: MouseButton) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	_spectator._unhandled_input(event)


func _eliminate(player_id: int) -> void:
	NetSession.capture.notify_ingredient_eliminated(player_id, CaptureRules.CAPTURES)


## Whose eyes the screen looks through.
func _seen_from() -> int:
	for player_id: int in CAST:
		var player: PlayerBase = _scene.get_node_or_null(str(player_id))
		if player != null and (player.head().get_node("Camera") as Camera3D).current:
			return player_id
	return Spectator.NOBODY


func _visual(player_id: int) -> CharacterLook:
	return _scene.get_node("%d/Visual" % player_id)


func _is_seen_from_inside(player_id: int) -> bool:
	return DrawnBody.vertices_of(_visual(player_id), [&"eye_l"]).is_empty()


func _label() -> SpectatorLabel:
	return _scene.get_node("%SpectatorLabel")
