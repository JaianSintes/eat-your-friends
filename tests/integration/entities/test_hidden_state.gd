class_name TestHiddenState
extends GdUnitTestSuite
## An ingredient inside some furniture (GDD §7.5): what its body and its keys do.

const INGREDIENT: PackedScene = preload("res://entities/player_base/player_base.tscn")
const HIDEOUT: PackedScene = preload("res://gameplay/furniture/hideout.tscn")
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


## The key that takes it out is still down, and it can be looking at its own door. The host hears
## itself in the same step, and a client some steps later.
func test_the_press_that_takes_it_out_does_not_take_it_in_again() -> void:
	var hideout: Hideout = HIDEOUT.instantiate()
	hideout.size = Vector3(0.47, 2.0, 0.6)
	hideout.position = PLACE
	var level: Node3D = auto_free(Node3D.new())
	level.add_child(hideout)
	add_child(level)
	var presses: Array[Interactable] = []
	_player.interactor.pressed.connect(
		func(object: Interactable, _point: Vector3, _press: int) -> void: presses.append(object)
	)
	hideout.show_state(true, Hideout.NOBODY)
	for steps_later: int in [0, 4]:
		var seen: int = 0
		for turn: int in 12:
			_keys().wants_interact = false
			_player.captivity.be_hidden(hideout.seat_place(), hideout.front_yaw(), false)
			_player.input.yaw = TAU * turn / 12.0
			await _wait()
			var answer: Callable = func() -> void:
				for _step: int in steps_later:
					await get_tree().physics_frame
				_player.captivity.come_out(hideout.exit_place(_player.data))
			_player.captivity.leave_pressed.connect(answer, CONNECT_ONE_SHOT)
			_keys().wants_interact = true
			for _again: int in 4:
				await _wait()
			assert_bool(_player.captivity.is_active()).is_false()
			seen += int(_player.interactor.target == hideout.interactable)
			assert_array(presses).is_empty()
		assert_int(seen).is_greater(0)


## Its last look from the network was at the furniture, and no more arrive while it hides. Who
## watches the match through its eyes has to see the slit.
func test_the_others_see_it_look_out_too() -> void:
	var link: MovementLink = auto_free(MovementLink.new())
	add_child(link)
	var other: PlayerBase = auto_free(INGREDIENT.instantiate())
	add_child(other)
	other.start(3, link, null)
	other.head().rotation = Vector3(0.6, SIDEWAYS + PI, 0.0)
	other.set_watched(true)
	other.captivity.be_hidden(PLACE, SIDEWAYS, true)
	await _wait()
	var front: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, SIDEWAYS)
	var camera: Camera3D = other.head().get_node("Camera")
	assert_float(-camera.global_basis.z.dot(front)).is_greater(0.99)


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
