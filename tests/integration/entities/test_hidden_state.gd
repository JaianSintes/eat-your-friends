class_name TestHiddenState
extends GdUnitTestSuite
## An ingredient inside some furniture (GDD §7.5): what its body and its keys do.

const INGREDIENT: PackedScene = preload("res://entities/player_base/player_base.tscn")
const PLACE: Vector3 = Vector3(3.0, 0.1, -2.0)
const SIDEWAYS: float = PI * 0.5

var _player: PlayerBase
var _asked: int = 0


func before_test() -> void:
	_asked = 0
	var link: MovementLink = auto_free(MovementLink.new())
	add_child(link)
	var ground: LevelBlock = auto_free(LevelBlock.new())
	ground.size = Vector3(50.0, 1.0, 50.0)
	ground.position.y = -1.0
	add_child(ground)
	var source: FixedInput = FixedInput.new()
	_player = auto_free(INGREDIENT.instantiate())
	_player.add_child(source)
	add_child(_player)
	_player.start(2, link, source)
	_player.captivity.leave_pressed.connect(func() -> void: _asked += 1)
	await _wait()


## The key that has taken it in is still down.
func test_only_a_new_press_takes_it_out() -> void:
	_keys().wants_interact = true
	_player.captivity.be_hidden(PLACE, SIDEWAYS, true)
	await _wait()
	assert_int(_asked).is_equal(0)
	_keys().wants_interact = false
	await _wait()
	_keys().wants_interact = true
	await _wait()
	assert_int(_asked).is_equal(1)
	# Nobody comes out until the host says it.
	assert_str(_player.captivity.state_name()).is_equal(Captivity.HIDDEN)


func test_it_only_looks_around_and_rests() -> void:
	_player.stamina.advance(1.0, true, true)
	var tired: float = _player.stamina.fraction()
	_player.captivity.be_hidden(PLACE, SIDEWAYS, true)
	assert_float(_player.input.yaw).is_equal_approx(SIDEWAYS, 0.001)
	_keys().direction = Vector2.UP
	_keys().wants_jump = true
	_player.input.turn(Vector2(0.4, 0.0))
	for _turn: int in 40:
		await _wait()
	assert_vector(_player.global_position).is_equal(PLACE)
	assert_float(_player.input.yaw).is_not_equal(SIDEWAYS)
	assert_bool(_player.is_crouched).is_true()
	assert_bool(_player.interactor.is_active).is_false()
	assert_float(_player.stamina.fraction()).is_greater(tired)


func test_outside_it_moves_again() -> void:
	_player.captivity.be_hidden(PLACE, SIDEWAYS, true)
	_player.captivity.come_out(Vector3.ZERO)
	assert_bool(_player.captivity.is_active()).is_false()
	assert_str(_player.interactor.note).is_empty()
	await _wait()
	assert_bool(_player.is_crouched).is_false()
	assert_bool(_player.interactor.is_active).is_true()
	# It is not in there any more: a late message changes nothing.
	_player.captivity.come_out(PLACE)
	assert_float(_player.global_position.distance_to(Vector3.ZERO)).is_less(0.1)


## The chef opens it and takes it out.
func test_who_is_caught_is_seen_again() -> void:
	_player.captivity.be_hidden(PLACE, SIDEWAYS, false)
	assert_bool(_player.visual.visible).is_true()
	_player.captivity.be_hidden(PLACE, SIDEWAYS, true)
	assert_bool(_player.visual.visible).is_false()
	_player.captivity.be_placed(Vector3.ZERO)
	assert_bool(_player.visual.visible).is_true()
	assert_bool(_player.captivity.is_sheltered).is_false()
	assert_str(_player.interactor.note).is_empty()
	_player.captivity.come_out(PLACE)
	assert_str(_player.captivity.state_name()).is_equal(Captivity.MARINATING)


func _wait() -> void:
	for _step: int in 3:
		await get_tree().physics_frame


func _keys() -> PlayerIntent:
	return (_player.input as FixedInput).keys
