class_name TestInteractor
extends GdUnitTestSuite
## What a real player points at, and when it asks.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const ID: int = 1

var _player: PlayerBase
var _keys: FixedInput
var _object: Interactable
var _asked: Array[Interactable] = []
var _presses: Array[int] = []
var _releases: Array[int] = []


func before_test() -> void:
	_asked.clear()
	_presses.clear()
	_releases.clear()
	var ground: LevelBlock = auto_free(LevelBlock.new())
	ground.size = Vector3(20.0, 1.0, 20.0)
	ground.position.y = -1.0
	add_child(ground)
	_player = auto_free(PLAYER.instantiate())
	_object = _add_object(&"bell", Vector3(0.0, _player.data.camera_height, -1.5))
	_keys = FixedInput.new()
	_player.add_child(_keys)
	add_child(_player)
	var link: MovementLink = auto_free(MovementLink.new())
	add_child(link)
	_player.start(ID, link, _keys)
	_player.interactor.pressed.connect(
		func(object: Interactable, _point: Vector3, press: int) -> void:
			_asked.append(object)
			_presses.append(press)
	)
	_player.interactor.released.connect(func() -> void: _releases.append(1))
	await _steps(3)


func test_it_points_only_at_what_is_in_front_and_close() -> void:
	assert_object(_player.interactor.target).is_same(_object)
	_object.position.z = -1.9 - GameConfig.balance.interact_ray_length
	await _steps(2)
	assert_object(_player.interactor.target).is_null()
	_object.position.z = 1.5
	await _steps(2)
	assert_object(_player.interactor.target).is_null()
	_keys.turn(Vector2(PI, 0.0))
	await _steps(2)
	assert_object(_player.interactor.target).is_same(_object)


func test_a_wall_or_a_piece_of_furniture_hides_it() -> void:
	for layer: int in [CollisionLayers.WORLD_WALLS, CollisionLayers.WORLD_PROPS]:
		var block: LevelBlock = LevelBlock.new()
		block.size = Vector3(2.0, 2.0, 0.1)
		block.position.z = -0.8
		block.collision_layer = layer
		add_child(block)
		await _steps(2)
		assert_object(_player.interactor.target).is_null()
		block.free()
		await _steps(2)
		assert_object(_player.interactor.target).is_same(_object)


func test_what_is_full_or_not_allowed_is_not_offered() -> void:
	_object.set_users([7], [1])
	await _steps(1)
	assert_object(_player.interactor.target).is_null()
	_object.max_users = 2
	await _steps(1)
	assert_object(_player.interactor.target).is_same(_object)
	_object.can_use = func(player_id: int) -> bool: return player_id != ID
	await _steps(1)
	assert_object(_player.interactor.target).is_null()


func test_it_asks_once_for_each_press() -> void:
	_keys.keys.wants_interact = true
	await _steps(10)
	assert_int(_asked.size()).is_equal(1)
	_keys.keys.wants_interact = false
	await _steps(2)
	assert_array(_releases).is_empty()
	_keys.keys.wants_interact = true
	await _steps(2)
	assert_int(_asked.size()).is_equal(2)


func test_the_progress_waits_for_the_host_and_starts_again() -> void:
	_object.hold_time = 1.0
	_keys.keys.wants_interact = true
	await _steps(10)
	assert_float(_player.interactor.progress()).is_equal(0.0)
	_object.set_users([ID], [_presses[-1]])
	await _steps(30)
	assert_float(_player.interactor.progress()).is_equal_approx(0.5, 0.05)
	_keys.keys.wants_interact = false
	await _steps(2)
	assert_int(_releases.size()).is_equal(1)
	assert_float(_player.interactor.progress()).is_equal(0.0)


## The bar shows it before pressing, and goes on from there.
func test_the_progress_of_others_counts() -> void:
	_object.hold_time = 1.0
	_object.keeps_progress = true
	_object.set_users([], [], 0.4)
	await _steps(2)
	assert_float(_player.interactor.progress()).is_equal_approx(0.4, 0.01)
	_keys.keys.wants_interact = true
	await _steps(2)
	_object.set_users([ID], [_presses[-1]])
	await _steps(30)
	assert_float(_player.interactor.progress()).is_equal_approx(0.9, 0.05)


## With delay, the host says later what is done. Pressing again before that changes nothing.
func test_the_progress_does_not_jump_back_when_letting_go() -> void:
	_object.hold_time = 1.0
	_object.keeps_progress = true
	_keys.keys.wants_interact = true
	await _steps(2)
	_object.set_users([ID], [_presses[-1]])
	await _steps(30)
	for is_pressed: bool in [false, true, false, true]:
		_keys.keys.wants_interact = is_pressed
		await _steps(3)
		assert_float(_player.interactor.progress()).is_equal_approx(0.5, 0.05)
	_object.set_users([], [], 0.45)
	await _steps(1)
	assert_float(_player.interactor.progress()).is_equal_approx(0.45, 0.001)


## Its value was only good until the answer of the host: another one has gone on since then.
func test_what_was_let_go_does_not_come_back_with_the_next_press() -> void:
	_object.hold_time = 1.0
	_object.keeps_progress = true
	_keys.keys.wants_interact = true
	await _steps(2)
	_object.set_users([ID], [_presses[-1]])
	await _steps(20)
	_keys.keys.wants_interact = false
	await _steps(2)
	_object.set_users([], [], 0.8)
	_keys.keys.wants_interact = true
	await _steps(2)
	# The host accepts the new press, and the next step has not come yet.
	_object.set_users([ID], [_presses[-1]])
	assert_float(_player.interactor.progress()).is_equal_approx(0.8, 0.001)


## The answer to a press can arrive when it has already been let go.
func test_a_press_accepted_too_late_shows_what_was_done() -> void:
	_object.hold_time = 1.0
	_object.keeps_progress = true
	_object.set_users([], [], 0.3)
	for is_pressed: bool in [true, false]:
		_keys.keys.wants_interact = is_pressed
		await _steps(2)
	_object.set_users([ID], [_presses[-1]])
	await _steps(5)
	assert_float(_player.interactor.progress()).is_equal_approx(0.3, 0.001)


## The host never started to count it.
func test_a_press_without_an_answer_leaves_what_was_done() -> void:
	_object.hold_time = 1.0
	_object.keeps_progress = true
	_object.set_users([], [], 0.3)
	_keys.keys.wants_interact = true
	await _steps(10)
	assert_float(_player.interactor.progress()).is_equal_approx(0.3, 0.001)
	_keys.keys.wants_interact = false
	await _steps(2)
	assert_float(_player.interactor.progress()).is_equal_approx(0.3, 0.001)


func test_looking_away_lets_go() -> void:
	_object.hold_time = 1.0
	_keys.keys.wants_interact = true
	await _steps(2)
	_keys.turn(Vector2(PI, 0.0))
	await _steps(2)
	assert_int(_releases.size()).is_equal(1)


func test_when_the_host_finishes_the_key_has_to_be_pressed_again() -> void:
	_object.hold_time = 1.0
	_keys.keys.wants_interact = true
	await _steps(2)
	_object.set_users([ID], [_presses[-1]])
	await _steps(2)
	_object.set_users([], [])
	await _steps(5)
	assert_int(_asked.size()).is_equal(1)
	assert_array(_releases).is_empty()
	assert_float(_player.interactor.progress()).is_equal(0.0)


## With delay, they arrive when the key is already pressed again.
func test_the_answers_to_the_press_before_change_nothing() -> void:
	_object.hold_time = 1.0
	for is_pressed: bool in [true, false, true]:
		_keys.keys.wants_interact = is_pressed
		await _steps(2)
	assert_int(_presses.size()).is_equal(2)
	_object.set_users([ID], [_presses[0]])
	await _steps(5)
	assert_float(_player.interactor.progress()).is_equal(0.0)
	_object.set_users([], [])
	await _steps(2)
	_object.set_users([ID], [_presses[1]])
	await _steps(5)
	assert_float(_player.interactor.progress()).is_greater(0.0)
	_releases.clear()
	_keys.keys.wants_interact = false
	await _steps(2)
	assert_int(_releases.size()).is_equal(1)


func test_nothing_can_be_used_while_waiting_for_the_others() -> void:
	_player.can_move = false
	_keys.keys.wants_interact = true
	await _steps(3)
	assert_array(_asked).is_empty()
	assert_object(_player.interactor.target).is_null()


func _add_object(id: StringName, place: Vector3) -> Interactable:
	var object: Interactable = auto_free(Interactable.new())
	var collision: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3.ONE * 0.5
	collision.shape = box
	object.add_child(collision)
	object.id = id
	object.position = place
	add_child(object)
	return object


func _steps(count: int) -> void:
	for _step: int in count:
		await get_tree().physics_frame
	await get_tree().process_frame
