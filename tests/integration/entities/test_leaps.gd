class_name TestLeaps
extends GdUnitTestSuite
## The jumps and the landings are heard (GDD §11.2).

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
	assert_array(_heard).not_contains([SOUNDS.find(SoundLibrary.LAND)])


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


func _add(is_mine: bool) -> PlayerBase:
	var body: PlayerBase = auto_free(INGREDIENT.instantiate())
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
