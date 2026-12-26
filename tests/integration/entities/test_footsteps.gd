class_name TestFootsteps
extends GdUnitTestSuite
## The steps that everybody hears (GDD §9).

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const INGREDIENT: PackedScene = preload("res://entities/player_base/player_base.tscn")
const AHEAD: Vector2 = Vector2(0.0, 1.0)
## Metres per second, of who walks.
const DATA_SPEED: float = 4.0

var _link: MovementLink


func before_test() -> void:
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


func test_they_are_heard_as_far_as_the_rules_say() -> void:
	# Scene, crouched, sprinting and metres.
	var cases: Array[Array] = [
		[INGREDIENT, true, false, 2.0],
		[INGREDIENT, false, false, 6.0],
		[INGREDIENT, false, true, 12.0],
		[CHEF, false, false, 12.0],
		[CHEF, true, false, 2.0],
	]
	for case: Array in cases:
		var scene: PackedScene = case[0]
		var body: PlayerBase = _add(scene, Vector3.ZERO)
		_keys(body).direction = AHEAD
		_keys(body).wants_crouch = case[1]
		_keys(body).wants_sprint = case[2]
		await _wait(50)
		var steps: Footsteps = _steps(body)
		assert_float(steps.radius).is_equal(case[3])
		var factor: float = GameConfig.balance.sfx_wall_radius_factor
		assert_float(steps.wall_radius).is_equal_approx(steps.radius * factor, 0.001)


## The one of another player moves as the network says.
func test_another_player_has_steps_too() -> void:
	var body: PlayerBase = _add(INGREDIENT, Vector3.ZERO, false)
	for _step: int in 40:
		body.global_position.z -= DATA_SPEED / 60.0
		await get_tree().physics_frame
	assert_float(_steps(body).radius).is_equal(GameConfig.balance.footstep_radius_walk)
	assert_float(_steps(body).gain_db).is_equal(0.0)


func test_who_does_not_walk_makes_no_steps() -> void:
	var still: PlayerBase = _add(INGREDIENT, Vector3.ZERO)
	var lying: PlayerBase = _add(INGREDIENT, Vector3(5.0, 0.0, 0.0), false)
	lying.visual.set_lying(true)
	var flying: PlayerBase = _add(INGREDIENT, Vector3(10.0, 5.0, 0.0), false)
	var chef: PlayerBase = _add(CHEF, Vector3(15.0, 0.0, 0.0), false)
	var carried: PlayerBase = _add(INGREDIENT, Vector3(15.0, 0.0, 1.0), false)
	carried.captivity.be_carried(chef)
	for _step: int in 40:
		for body: PlayerBase in [lying, flying, chef]:
			body.global_position.z -= DATA_SPEED / 60.0
		await get_tree().physics_frame
	for body: PlayerBase in [still, lying, flying, carried]:
		assert_float(_steps(body).radius).is_equal(0.0)
	assert_float(_steps(chef).radius).is_greater(0.0)


func test_to_be_put_in_another_place_is_not_a_step() -> void:
	var body: PlayerBase = _add(INGREDIENT, Vector3.ZERO)
	await _wait(3)
	for side: float in [20.0, -20.0, 20.0]:
		body.teleport(Vector3(side, 0.0, 0.0))
		await _wait(3)
	assert_float(_steps(body).radius).is_equal(0.0)


## The day that the author chooses one, it is enough to write it in the data.
func test_a_chosen_sound_replaces_the_provisional_one() -> void:
	var library: SoundLibrary = SoundLibrary.new()
	for id: StringName in SoundLibrary.SKETCHES:
		assert_float(library.find(id).get_length()).is_greater(0.0)
	var chosen: AudioStream = Tone.create([440.0], 0.05)
	library.streams[SoundLibrary.STEP] = chosen
	assert_object(library.find(SoundLibrary.STEP)).is_same(chosen)
	assert_object(library.find(SoundLibrary.CHEF_STEP)).is_not_same(chosen)


func _add(scene: PackedScene, place: Vector3, is_local: bool = true) -> PlayerBase:
	var body: PlayerBase = auto_free(scene.instantiate())
	add_child(body)
	body.teleport(place)
	var source: FixedInput = null
	if is_local:
		source = FixedInput.new()
		body.add_child(source)
	body.start(1 if scene == CHEF else 2, _link, source)
	return body


func _keys(body: PlayerBase) -> PlayerIntent:
	return (body.input as FixedInput).keys


func _steps(body: PlayerBase) -> Footsteps:
	return body.get_node("Footsteps")


func _wait(frames: int) -> void:
	for _frame: int in frames:
		await get_tree().physics_frame
	await get_tree().process_frame
