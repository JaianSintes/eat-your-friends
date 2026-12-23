class_name TestFlashlight
extends GdUnitTestSuite

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")

var _player: PlayerBase
var _keys: FixedInput


func before_test() -> void:
	_player = auto_free(PLAYER.instantiate())
	_keys = FixedInput.new()
	_player.add_child(_keys)
	add_child(_player)
	var link: MovementLink = auto_free(MovementLink.new())
	add_child(link)
	_player.start(1, link, _keys)


func test_it_starts_off_and_the_key_changes_it() -> void:
	assert_bool(_light().is_visible_in_tree()).is_false()
	for is_lit: bool in [true, false, true]:
		await _press()
		assert_bool(_light().is_visible_in_tree()).is_equal(is_lit)
		assert_bool(_player.state_at(0.0).is_lit).is_equal(is_lit)


func test_its_range_and_angle_are_the_ones_of_the_table() -> void:
	assert_float(_light().spot_range).is_equal(_player.data.flashlight_range)
	assert_float(_light().spot_angle * 2.0).is_equal(_player.data.flashlight_angle)


func test_it_does_not_change_while_waiting_for_the_others() -> void:
	_player.can_move = false
	await _press()
	assert_bool(_player.is_lit()).is_false()


func test_the_others_see_it_where_the_player_looks() -> void:
	var other: PlayerBase = auto_free(PLAYER.instantiate())
	add_child(other)
	var look: Vector2 = Vector2(1.0, -0.4)
	other.show_state(MovementState.create(0.0, Vector3.ZERO, look, false, true))
	assert_bool(_light(other).is_visible_in_tree()).is_true()
	var direction: Vector3 = Basis.from_euler(Vector3(look.y, look.x, 0.0)) * Vector3.FORWARD
	assert_vector(-_light(other).global_basis.z).is_equal_approx(direction, Vector3.ONE * 0.001)
	other.show_state(MovementState.create(0.0, Vector3.ZERO, look, false, false))
	assert_bool(_light(other).is_visible_in_tree()).is_false()


func _press() -> void:
	_keys.keys.wants_flashlight = true
	await get_tree().physics_frame
	await get_tree().physics_frame


func _light(player: PlayerBase = _player) -> SpotLight3D:
	return player.get_node("Head/Flashlight")
