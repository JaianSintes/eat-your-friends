class_name TestPlayerBase
extends GdUnitTestSuite
## The real body on a real floor. Each case waits for less than a second of physics.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const AHEAD: Vector2 = Vector2(0.0, 1.0)

var _data: CharacterData = GameConfig.characters[&"mushroom"]
var _link: MovementLink


func before_test() -> void:
	_link = auto_free(MovementLink.new())
	add_child(_link)
	_add_box(Vector3(60.0, 1.0, 60.0), Vector3(0.0, -0.5, 0.0))


func test_the_speeds_are_the_ones_of_the_table() -> void:
	var walker: PlayerBase = _add_player(-5.0)
	var sprinter: PlayerBase = _add_player(0.0)
	var croucher: PlayerBase = _add_player(5.0)
	for player: PlayerBase in [walker, sprinter, croucher]:
		_keys(player).direction = AHEAD
	_keys(sprinter).wants_sprint = true
	_keys(croucher).wants_crouch = true
	await _wait(10)
	var starts: Array[float] = [
		walker.global_position.z, sprinter.global_position.z, croucher.global_position.z
	]
	await _wait(30)
	assert_float(starts[0] - walker.global_position.z).is_equal_approx(_data.walk_speed * 0.5, 0.05)
	assert_float(starts[1] - sprinter.global_position.z).is_equal_approx(
		_data.sprint_speed * 0.5, 0.05
	)
	assert_float(starts[2] - croucher.global_position.z).is_equal_approx(
		_data.crouch_speed * 0.5, 0.05
	)
	assert_float(sprinter.stamina.fraction()).is_less(1.0)
	assert_float(walker.stamina.fraction()).is_equal(1.0)


## What is drawn, and not only the node: the interpolation of the physics made it judder.
func test_the_camera_turns_at_once_with_the_mouse() -> void:
	var player: PlayerBase = _add_player(0.0)
	var camera: Camera3D = player.get_node("Head/Camera")
	for _frame: int in 30:
		player.input.turn(Vector2(0.05, 0.0))
		await get_tree().process_frame
		await get_tree().process_frame
		var drawn: Basis = camera.get_global_transform_interpolated().basis
		var difference: float = angle_difference(drawn.get_euler().y, player.input.yaw)
		assert_float(difference).is_equal_approx(0.0, 0.001)


func test_the_key_of_the_ability_is_told_once_and_only_in_play() -> void:
	var player: PlayerBase = _add_player(0.0)
	var presses: Array[bool] = []
	player.ability_pressed.connect(func() -> void: presses.append(player.can_move))
	for can_move: bool in [true, false]:
		player.can_move = can_move
		_keys(player).wants_ability = true
		await _wait(3)
	assert_array(presses).is_equal([true])


func test_the_limit_of_the_host_depends_on_the_posture() -> void:
	var player: PlayerBase = _add_player(0.0)
	assert_float(player.allowed_speed(false)).is_equal(_data.sprint_speed)
	assert_float(player.allowed_speed(true)).is_equal(_data.crouch_speed)


func test_the_jump_reaches_the_height_of_the_table() -> void:
	var player: PlayerBase = _add_player(0.0)
	await _wait(5)
	var ground: float = player.global_position.y
	_keys(player).wants_jump = true
	var highest: float = 0.0
	for _frame: int in 50:
		await get_tree().physics_frame
		highest = maxf(highest, player.global_position.y - ground)
	assert_float(highest).is_equal_approx(_data.jump_height, 0.02)
	assert_bool(player.is_on_floor()).is_true()


func test_nobody_stands_up_under_a_low_ceiling() -> void:
	var player: PlayerBase = _add_player(0.0)
	_keys(player).wants_crouch = true
	await _wait(5)
	var between: float = (_data.body_height + _data.body_height_crouched) * 0.5
	var ceiling: StaticBody3D = _add_box(Vector3(2.0, 0.4, 2.0), Vector3(0.0, between + 0.2, 0.0))
	await _wait(2)
	_keys(player).wants_crouch = false
	await _wait(5)
	assert_bool(player.is_crouched).is_true()
	ceiling.position.y = 10.0
	await _wait(5)
	assert_bool(player.is_crouched).is_false()


func test_ingredients_do_not_collide_with_each_other() -> void:
	var player: PlayerBase = _add_player(0.0)
	var other: PlayerBase = _add_player(0.0)
	other.teleport(Vector3(0.0, 0.0, -1.0))
	_keys(player).direction = AHEAD
	await _wait(30)
	assert_float(player.global_position.z).is_less(-1.5)
	assert_int(player.solid_characters & CollisionLayers.CHEF).is_not_equal(0)


func _wait(steps: int) -> void:
	for _step: int in steps:
		await get_tree().physics_frame


func _keys(player: PlayerBase) -> PlayerIntent:
	var source: FixedInput = player.input
	return source.keys


func _add_player(x: float) -> PlayerBase:
	var player: PlayerBase = auto_free(PLAYER.instantiate())
	add_child(player)
	player.teleport(Vector3(x, 0.0, 0.0))
	var source: FixedInput = FixedInput.new()
	player.add_child(source)
	player.start(1, _link, source)
	return player


func _add_box(size: Vector3, place: Vector3) -> StaticBody3D:
	var body: StaticBody3D = auto_free(StaticBody3D.new())
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	body.collision_layer = CollisionLayers.WORLD_WALLS
	body.position = place
	add_child(body)
	return body
