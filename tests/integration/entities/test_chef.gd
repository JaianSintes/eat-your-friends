class_name TestChef
extends GdUnitTestSuite
## The real body of the chef on a real floor, alone and against an ingredient.

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const INGREDIENT: PackedScene = preload("res://entities/player_base/player_base.tscn")
const AHEAD: Vector2 = Vector2(0.0, 1.0)
## The steps are the same as in the game, but more of them fit in a second.
const HURRY: int = 32

var _data: CharacterData = GameConfig.characters[GameConfig.CHEF]
var _link: MovementLink


func before() -> void:
	Engine.time_scale = HURRY
	Engine.physics_ticks_per_second *= HURRY


func after() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second /= HURRY


func before_test() -> void:
	_link = auto_free(MovementLink.new())
	add_child(_link)
	_add_box(Vector3(60.0, 1.0, 60.0), Vector3(0.0, -0.5, 0.0))


func test_its_speeds_are_the_ones_of_the_table() -> void:
	var walker: PlayerBase = _add(CHEF, Vector3.ZERO)
	var croucher: PlayerBase = _add(CHEF, Vector3(5.0, 0.0, 0.0))
	for chef: PlayerBase in [walker, croucher]:
		_keys(chef).direction = AHEAD
		_keys(chef).wants_sprint = true
	_keys(croucher).wants_crouch = true
	await _wait(10)
	var starts: Array[float] = [walker.global_position.z, croucher.global_position.z]
	await _wait(30)
	var speed: float = GameConfig.balance.chef_speed_by_phase[0]
	assert_float(starts[0] - walker.global_position.z).is_equal_approx(speed * 0.5, 0.05)
	assert_float(starts[1] - croucher.global_position.z).is_equal_approx(
		_data.crouch_speed * 0.5, 0.05
	)
	assert_float(walker.allowed_speed(false)).is_equal(speed)
	assert_float(walker.allowed_speed(true)).is_equal(_data.crouch_speed)


func test_its_speed_grows_with_the_hunger() -> void:
	var chef: Chef = _add(CHEF, Vector3.ZERO)
	chef.hunger_phase = 2
	assert_float(chef.walk_speed()).is_equal(GameConfig.balance.chef_speed_by_phase[2])
	assert_float(chef.allowed_speed(false)).is_equal(GameConfig.balance.chef_speed_by_phase[2])


func test_it_neither_jumps_nor_has_a_flashlight() -> void:
	var chef: PlayerBase = _add(CHEF, Vector3.ZERO)
	await _wait(5)
	var ground: float = chef.global_position.y
	_keys(chef).wants_jump = true
	_keys(chef).wants_flashlight = true
	for _step: int in 20:
		await get_tree().physics_frame
		assert_float(chef.global_position.y).is_equal_approx(ground, 0.01)
	assert_bool(chef.is_lit()).is_false()
	# Nor if a modified client says so.
	chef.set_lit(true)
	assert_bool(chef.is_lit()).is_false()


func test_it_asks_to_grab_once_for_each_press() -> void:
	var chef: Chef = _add(CHEF, Vector3.ZERO)
	var presses: Array[int] = []
	chef.grab_pressed.connect(func() -> void: presses.append(1))
	_keys(chef).wants_grab = true
	await _wait(5)
	assert_array(presses).has_size(1)
	# Before everybody has loaded.
	chef.can_move = false
	_keys(chef).wants_grab = true
	await _wait(5)
	assert_array(presses).has_size(1)


func test_it_goes_up_the_steps_of_the_table_and_not_higher() -> void:
	# Straight, and at an angle.
	for yaw: float in [0.0, 0.7]:
		var step: StaticBody3D = _add_box(Vector3(30.0, 1.0, 8.0), Vector3(0.0, 0.0, -5.5))
		for height: float in [0.1, 0.2, 0.3, _data.step_height, _data.step_height + 0.1, 1.0]:
			step.position.y = height - 0.5
			var chef: PlayerBase = _add(CHEF, Vector3.ZERO)
			chef.input.yaw = yaw
			_keys(chef).direction = AHEAD
			await _wait(50)
			var reached: float = height if height <= _data.step_height else 0.0
			(
				assert_float(chef.global_position.y)
				. override_failure_message("step of %.1f, at %s" % [height, chef.global_position])
				. is_equal_approx(reached, 0.02)
			)
			assert_bool(chef.global_position.z < -2.5).is_equal(reached > 0.0)
			chef.free()
		step.free()


## There is a low roof over the step.
func test_it_does_not_go_in_where_it_does_not_fit() -> void:
	_add_box(Vector3(10.0, 0.3, 8.0), Vector3(0.0, 0.15, -5.5))
	_add_box(Vector3(10.0, 1.0, 8.0), Vector3(0.0, _data.body_height + 0.65, -5.5))
	var chef: PlayerBase = _add(CHEF, Vector3.ZERO)
	_keys(chef).direction = AHEAD
	await _wait(60)
	# The edge of the step.
	assert_float(chef.global_position.z).is_greater(-1.5)


## Crouched under a ceiling that does not let it go up.
func test_it_does_not_go_up_through_a_ceiling() -> void:
	const CEILING: float = 1.6
	_add_box(Vector3(10.0, 0.3, 8.0), Vector3(0.0, 0.15, -5.5))
	_add_box(Vector3(10.0, 1.0, 20.0), Vector3(0.0, CEILING + 0.5, 0.0))
	var chef: PlayerBase = _add(CHEF, Vector3.ZERO)
	_keys(chef).direction = AHEAD
	_keys(chef).wants_crouch = true
	for _step: int in 60:
		await get_tree().physics_frame
		if chef.is_crouched:
			assert_float(chef.global_position.y + _data.body_height_crouched).is_less(
				CEILING + 0.02
			)
	assert_float(chef.global_position.z).is_between(-1.5, -0.5)


func test_the_chef_and_an_ingredient_do_not_pass_through_each_other() -> void:
	# Who walks against whom: the chef, the ingredient and both.
	for walkers: Array in [[CHEF], [INGREDIENT], [CHEF, INGREDIENT]]:
		var chef: PlayerBase = _add(CHEF, Vector3(0.0, 0.0, 2.0))
		var ingredient: PlayerBase = _add(INGREDIENT, Vector3(0.0, 0.0, -2.0))
		ingredient.input.yaw = PI
		_keys(chef).direction = AHEAD if walkers.has(CHEF) else Vector2.ZERO
		_keys(ingredient).direction = AHEAD if walkers.has(INGREDIENT) else Vector2.ZERO
		var closest: float = INF
		for _step: int in 60:
			await get_tree().physics_frame
			var way: Vector3 = chef.global_position - ingredient.global_position
			closest = minf(closest, Vector2(way.x, way.z).length())
		var touching: float = chef.data.body_radius + ingredient.data.body_radius
		assert_float(closest).is_between(touching - 0.15, touching + 0.1)
		chef.free()
		ingredient.free()


## With the delay, the copy of the chef can appear over somebody who is next to a wall.
func test_nobody_is_pushed_through_the_level() -> void:
	const WALL: float = 0.5
	_add_box(Vector3(1.0, 4.0, 20.0), Vector3(WALL + 0.5, 2.0, 0.0))
	for place: Vector3 in [Vector3.ZERO, Vector3(-0.3, 0.0, 0.0), Vector3(0.0, -0.2, 0.3)]:
		var ingredient: PlayerBase = _add(INGREDIENT, Vector3(0.15, 0.0, 0.0))
		var chef: PlayerBase = _add_copy(CHEF, place)
		for _step: int in 30:
			await get_tree().physics_frame
			assert_float(ingredient.global_position.y).is_equal_approx(0.0, 0.02)
			assert_float(ingredient.global_position.x).is_less(
				WALL - ingredient.data.body_radius + 0.02
			)
		ingredient.free()
		chef.free()


## If not, who runs against somebody could get through.
func test_the_bodies_get_apart_faster_than_anybody_runs() -> void:
	assert_float(PlayerBase.SEPARATION_SPEED).is_greater(GameConfig.fastest_speed())


func test_nobody_stands_on_the_head_of_the_chef() -> void:
	var chef: PlayerBase = _add_copy(CHEF, Vector3.ZERO)
	var ingredient: PlayerBase = _add(INGREDIENT, Vector3(0.1, 2.6, 0.0))
	await _wait(60)
	assert_float(ingredient.global_position.y).is_equal_approx(0.0, 0.02)
	var touching: float = chef.data.body_radius + ingredient.data.body_radius
	assert_float(ingredient.global_position.distance_to(chef.global_position)).is_greater(
		touching - 0.1
	)


## A crouched ingredient can be pushed faster than it walks, but only by the chef.
func test_the_push_of_the_chef_is_not_punished() -> void:
	const SPEED: float = 5.0
	var ingredient: PlayerBase = _add_copy(INGREDIENT, Vector3.ZERO)
	var chef: PlayerBase = _add_copy(CHEF, Vector3(0.0, 0.0, 20.0))
	for is_near: bool in [false, true]:
		var now: Array[float] = [0.0]
		ingredient.sync.clock = func() -> float: return now[0]
		ingredient.sync.start_checking(Vector3.ZERO)
		var problems: Array[StringName] = []
		for step: int in 30:
			now[0] += 1.0 / 30.0
			var place: Vector3 = Vector3.FORWARD * SPEED * now[0]
			chef.global_position = place + Vector3.BACK * (1.0 if is_near else 20.0)
			await get_tree().physics_frame
			var state: MovementState = MovementState.create(now[0], place, Vector2.ZERO, true)
			problems.append(ingredient.sync.find_problem(state))
		assert_bool(problems.has(&"too fast")).is_equal(not is_near)


func _wait(steps: int) -> void:
	for _step: int in steps:
		await get_tree().physics_frame


func _keys(player: PlayerBase) -> PlayerIntent:
	var source: FixedInput = player.input
	return source.keys


func _add(scene: PackedScene, place: Vector3) -> PlayerBase:
	var player: PlayerBase = auto_free(scene.instantiate())
	add_child(player)
	player.teleport(place)
	var source: FixedInput = FixedInput.new()
	player.add_child(source)
	player.start(1, _link, source)
	return player


## The body of another player, seen from here. Nothing moves it.
func _add_copy(scene: PackedScene, place: Vector3) -> PlayerBase:
	var player: PlayerBase = auto_free(scene.instantiate())
	add_child(player)
	player.teleport(place)
	player.start(2, _link, null)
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
