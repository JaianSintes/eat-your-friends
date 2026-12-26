class_name TestLeaps
extends GdUnitTestSuite
## The jumps and the landings are heard (GDD §11.2).

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const INGREDIENT: PackedScene = preload("res://entities/player_base/player_base.tscn")
const SOUNDS: SoundLibrary = preload(SoundLibrary.PATH)

var _link: MovementLink
var _heard: Array[AudioStream] = []
var _last_radius: float = 0.0
var _last_gain: float = 0.0


func before_test() -> void:
	_heard.clear()
	_link = auto_free(MovementLink.new())
	add_child(_link)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(90.0, 1.0, 90.0)
	var ground: StaticBody3D = auto_free(StaticBody3D.new())
	ground.collision_layer = CollisionLayers.WORLD
	ground.position.y = -0.5
	ground.add_child(shape)
	add_child(ground)


func test_a_jump_sounds_at_its_start_and_at_its_end() -> void:
	var body: PlayerBase = await _add(true)
	(body.input as FixedInput).keys.wants_jump = true
	await _wait(6)
	(body.input as FixedInput).keys.wants_jump = false
	assert_array(_heard).is_equal([SOUNDS.find(SoundLibrary.JUMP)])
	await _wait(70)
	assert_array(_heard).is_equal([SOUNDS.find(SoundLibrary.JUMP), SOUNDS.find(SoundLibrary.LAND)])
	assert_float(_last_radius).is_equal(GameConfig.balance.footstep_radius_walk)
	assert_float(_last_gain).is_equal(Footsteps.OWN_DB)


## The one of another player moves as the network says. To fall is not to jump.
func test_another_player_sounds_too() -> void:
	var body: PlayerBase = await _add(false)
	await _move(body, 0.1, 10)
	assert_array(_heard).is_equal([SOUNDS.find(SoundLibrary.JUMP)])
	await _move(body, -0.1, 10)
	await _wait(2)
	assert_array(_heard).has_size(2)
	_heard.clear()
	body.global_position.x = 0.0
	body.global_position.y = 1.2
	await _wait(2)
	_heard.clear()
	await _move(body, -0.1, 12)
	await _wait(2)
	assert_array(_heard).not_contains([SOUNDS.find(SoundLibrary.JUMP)])


func test_crouched_it_is_heard_as_far_as_its_steps() -> void:
	var body: PlayerBase = await _add(false)
	body.set_crouched(true)
	await _move(body, 0.1, 10)
	await _wait(2)
	assert_array(_heard).is_equal([SOUNDS.find(SoundLibrary.JUMP)])
	assert_float(_last_radius).is_equal(GameConfig.balance.footstep_radius_crouch)


## Neither the network nor a slow machine shows the instant when it touches the floor.
func test_who_jumps_as_soon_as_it_lands_sounds_twice() -> void:
	var body: PlayerBase = await _add(false)
	await _move(body, 0.1, 10)
	_heard.clear()
	await _move(body, -0.05, 14)
	await _move(body, 0.05, 6)
	await _wait(2)
	assert_array(_heard).is_equal([SOUNDS.find(SoundLibrary.LAND), SOUNDS.find(SoundLibrary.JUMP)])


func test_the_steps_of_a_stair_are_not_jumps() -> void:
	var body: PlayerBase = await _add(false)
	for _step: int in 10:
		await _move(body, 0.1, 1)
		await _move(body, -0.1, 1)
	assert_array(_heard).is_empty()


## The chef does not jump (B3-D27): in its machine it goes up at once, and in the others with the
## movement that arrives, little by little.
func test_the_chef_goes_up_a_step_without_jumping() -> void:
	for height: float in [0.1, 0.2, 0.3, GameConfig.characters[GameConfig.CHEF].step_height]:
		_heard.clear()
		var step: StaticBody3D = _add_step(height)
		var chef: PlayerBase = await _add(true, CHEF)
		var shown: PlayerBase = await _add(false, CHEF)
		(chef.input as FixedInput).keys.direction = Vector2(0.0, 1.0)
		var sent: Array[Vector3] = [chef.global_position, chef.global_position]
		for frame: int in 60:
			await get_tree().physics_frame
			if frame % 2 == 0:
				sent = [sent[1], chef.global_position]
			shown.global_position = sent[0].lerp(sent[1], 0.5 + 0.5 * (frame % 2))
			shown.global_position.x = 5.0
		assert_float(chef.global_position.y).is_equal_approx(height, 0.05)
		assert_array(_heard).is_empty()
		for node: Node in [step, chef, shown]:
			node.free()


## An ingredient does not go up them, but it can lean on the lowest ones.
func test_an_ingredient_against_a_step_does_not_jump() -> void:
	for height: float in [0.05, 0.1, 0.2, 0.3]:
		var step: StaticBody3D = _add_step(height)
		var body: PlayerBase = await _add(true)
		(body.input as FixedInput).keys.direction = Vector2(0.0, 1.0)
		(body.input as FixedInput).keys.wants_sprint = true
		await _wait(60)
		assert_array(_heard).is_empty()
		step.free()
		body.free()


## It would be louder than it seems for who hears it.
func test_to_crouch_in_the_air_does_not_make_the_landing_quiet() -> void:
	for crouched: bool in [false, true]:
		var body: PlayerBase = await _add(false)
		body.set_crouched(crouched)
		await _move(body, 0.1, 10)
		body.set_crouched(true)
		await _move(body, -0.1, 10)
		await _wait(2)
		var balance: BalanceConfig = GameConfig.balance
		assert_float(_last_radius).is_equal(
			balance.footstep_radius_crouch if crouched else balance.footstep_radius_walk
		)
		body.free()


func test_who_is_put_in_another_place_does_not_jump() -> void:
	var body: PlayerBase = await _add(false)
	body.global_position.y = 5.0
	await _wait(3)
	body.global_position.y = 0.0
	await _wait(3)
	assert_array(_heard).is_empty()
	# From the seat of a post to the floor, when it is rescued.
	body.captivity.be_placed(Vector3.UP * 0.9)
	await _wait(3)
	body.captivity.be_released(Vector3.ZERO)
	await _wait(3)
	assert_array(_heard).is_empty()


## A metre and a half ahead, and as wide as the floor.
func _add_step(height: float) -> StaticBody3D:
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(40.0, height, 20.0)
	var step: StaticBody3D = auto_free(StaticBody3D.new())
	step.collision_layer = CollisionLayers.WORLD
	step.position = Vector3(0.0, height * 0.5, -11.5)
	step.add_child(shape)
	add_child(step)
	return step


func _add(is_mine: bool, scene: PackedScene = INGREDIENT) -> PlayerBase:
	var body: PlayerBase = auto_free(scene.instantiate())
	add_child(body)
	var keys: FixedInput = null
	if is_mine:
		keys = FixedInput.new()
		body.add_child(keys)
	body.start(1, _link, keys)
	var leaps: Leaps = body.get_node("Leaps")
	leaps.child_entered_tree.connect(_on_sound)
	await _wait(5)
	return body


func _on_sound(sound: PlacedSound) -> void:
	await get_tree().process_frame
	_heard.append(sound.current())
	_last_radius = sound.radius
	_last_gain = sound.gain_db


func _move(body: PlayerBase, metres: float, steps: int) -> void:
	for _step: int in steps:
		body.global_position.y += metres
		await get_tree().physics_frame


func _wait(steps: int) -> void:
	for _step: int in steps:
		await get_tree().physics_frame
