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


## By the ears of each one, standing or crouched: the radius is along the floor.
func test_the_crouched_ones_reach_every_ear() -> void:
	var body: PlayerBase = _add(INGREDIENT, Vector3.ZERO)
	_keys(body).direction = AHEAD
	_keys(body).wants_crouch = true
	await _wait(50)
	_keys(body).direction = Vector2.ZERO
	var steps: Footsteps = _steps(body)
	var radius: float = GameConfig.balance.footstep_radius_crouch
	for id: StringName in GameConfig.characters:
		var data: CharacterData = GameConfig.characters[id]
		assert_float(data.camera_height).is_less_equal(PlacedSound.BODY_HEIGHT)
		for height: float in [data.camera_height, data.camera_height_crouched]:
			var feet: Vector3 = body.global_position
			var near: Vector3 = feet + Vector3(radius - 0.1, height, 0.0)
			var far: Vector3 = feet + Vector3(radius + 0.1, height, 0.0)
			assert_float(steps.volume_from(near)).is_greater(Attenuation.SILENCE_DB)
			assert_float(steps.volume_from(far)).is_equal(Attenuation.SILENCE_DB)


## To let go of the key again and again is not a way to be silent.
func test_short_stretches_make_steps_too() -> void:
	# Scene, sprinting, frames with the key and without it, and metres.
	var cases: Array[Array] = [
		[INGREDIENT, false, 20, 18, 6.0],
		# So short that most of it is not faster than walking.
		[INGREDIENT, true, 13, 18, 6.0],
		[CHEF, false, 13, 18, 12.0],
	]
	for case: Array in cases:
		var scene: PackedScene = case[0]
		var body: PlayerBase = _add(scene, Vector3.ZERO)
		_keys(body).wants_sprint = case[1]
		var pressed: int = case[2]
		var released: int = case[3]
		var frames: int = 0
		var steps: Footsteps = _steps(body)
		while frames < 150 and is_zero_approx(steps.radius):
			var is_pressed: bool = frames % (pressed + released) < pressed
			_keys(body).direction = AHEAD if is_pressed else Vector2.ZERO
			await get_tree().physics_frame
			frames += 1
		assert_float(steps.radius).is_equal(case[4])
		# The first stretch is shorter than a step.
		assert_int(frames).is_greater(pressed)


## A step that was walked standing is heard as such.
func test_to_crouch_at_the_last_moment_does_not_make_it_quiet() -> void:
	for metres: float in [Footsteps.STRIDE * 0.9, Footsteps.STRIDE * 0.2]:
		var body: PlayerBase = _add(INGREDIENT, Vector3.ZERO, false)
		var walked: float = 0.0
		while is_zero_approx(_steps(body).radius):
			body.set_crouched(walked > metres)
			body.global_position.z -= DATA_SPEED / 60.0
			walked += DATA_SPEED / 60.0
			await get_tree().physics_frame
		var balance: BalanceConfig = GameConfig.balance
		assert_float(_steps(body).radius).is_equal(
			balance.footstep_radius_walk if metres > 1.0 else balance.footstep_radius_crouch
		)


func test_to_slow_down_at_the_last_moment_does_not_make_it_quiet() -> void:
	var body: PlayerBase = _add(INGREDIENT, Vector3.ZERO, false)
	var speed: float = body.data.sprint_speed
	var walked: float = 0.0
	# The second step, already at full speed.
	while walked < Footsteps.STRIDE * 2.5:
		if walked > Footsteps.STRIDE * 1.8:
			speed = body.data.walk_speed
		if walked < Footsteps.STRIDE * 1.5:
			_steps(body).radius = 0.0
		body.global_position.z -= speed / 60.0
		walked += speed / 60.0
		await get_tree().physics_frame
	assert_float(_steps(body).radius).is_equal(GameConfig.balance.footstep_radius_sprint)


## The air uses up no steps: the next one waits for the floor.
func test_a_step_is_taken_when_it_lands() -> void:
	var body: PlayerBase = _add(INGREDIENT, Vector3(0.0, 2.0, 0.0), false)
	for _step: int in 60:
		body.global_position.z -= DATA_SPEED / 60.0
		await get_tree().physics_frame
	assert_float(_steps(body).radius).is_equal(0.0)
	body.global_position.y = 0.0
	for _step: int in 3:
		body.global_position.z -= DATA_SPEED / 60.0
		await get_tree().physics_frame
	assert_float(_steps(body).radius).is_equal(GameConfig.balance.footstep_radius_walk)


## Neither the network nor a slow machine shows the instant when it touches the floor.
func test_who_goes_up_after_falling_has_landed() -> void:
	var body: PlayerBase = _add(INGREDIENT, Vector3(0.0, 1.0, 0.0), false)
	for frame: int in 80:
		body.global_position.z -= DATA_SPEED / 60.0
		# It goes down 0.6 m, and up again at the end.
		body.global_position.y += -0.01 if frame < 60 else 0.02
		assert_bool(body.probe.is_held_at(body.global_position)).is_false()
		await get_tree().physics_frame
		if frame == 59:
			assert_float(_steps(body).radius).is_equal(0.0)
	assert_float(_steps(body).radius).is_equal(GameConfig.balance.footstep_radius_walk)


## A kerb between two that see each other is not a wall: the sound does not start at the feet.
func test_a_kerb_does_not_muffle_them() -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(0.4, 0.6, 4.0)
	var kerb: StaticBody3D = auto_free(StaticBody3D.new())
	kerb.collision_layer = CollisionLayers.WORLD_WALLS
	kerb.position.x = 1.0
	kerb.add_child(shape)
	add_child(kerb)
	var steps: Footsteps = _steps(_add(INGREDIENT, Vector3.ZERO))
	await _wait(2)
	var ear: Vector3 = Vector3(4.0, 0.85, 0.0)
	var world: World3D = steps.get_world_3d()
	assert_bool(Occlusion.is_behind_a_wall(world, steps.global_position, ear)).is_false()
	assert_bool(Occlusion.is_behind_a_wall(world, Vector3.UP * 0.05, ear)).is_true()


## Who watches hears it as its own.
func test_the_ones_of_who_is_watched_are_lower() -> void:
	var watched: PlayerBase = _add(INGREDIENT, Vector3.ZERO, false)
	var other: PlayerBase = _add(INGREDIENT, Vector3(5.0, 0.0, 0.0), false)
	watched.set_watched(true)
	for _step: int in 40:
		for body: PlayerBase in [watched, other]:
			body.global_position.z -= DATA_SPEED / 60.0
		await get_tree().physics_frame
	assert_float(_steps(watched).gain_db).is_equal(Footsteps.OWN_DB)
	assert_float(_steps(other).gain_db).is_equal(0.0)


## The one of another player moves as the network says.
func test_another_player_has_steps_too() -> void:
	_add(CHEF, Vector3(5.0, 0.0, 0.0))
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
	var marinating: PlayerBase = _add(INGREDIENT, Vector3(20.0, 0.0, 0.0), false)
	marinating.captivity.be_placed(Vector3(20.0, 0.0, 0.0))
	for _step: int in 40:
		# The chef carries it in its arms, so on its own it would never touch the floor.
		carried.captivity.set_process(false)
		carried.global_position.y = 0.0
		for body: PlayerBase in [lying, flying, chef, carried, marinating]:
			body.global_position.z -= DATA_SPEED / 60.0
		await get_tree().physics_frame
	for body: PlayerBase in [still, lying, flying, carried, marinating]:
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
