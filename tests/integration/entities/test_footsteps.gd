class_name TestFootsteps
extends FootstepTestSuite
## The steps that everybody hears: how far, and by whom (GDD §9).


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


## The day that the author chooses one, it is enough to write it in the data.
func test_a_chosen_sound_replaces_the_provisional_one() -> void:
	var library: SoundLibrary = SoundLibrary.new()
	for id: StringName in SoundLibrary.SKETCHES:
		assert_float(library.find(id).get_length()).is_greater(0.0)
	var chosen: AudioStream = Tone.create([440.0], 0.05)
	library.streams[SoundLibrary.STEP] = chosen
	assert_object(library.find(SoundLibrary.STEP)).is_same(chosen)
	assert_object(library.find(SoundLibrary.CHEF_STEP)).is_not_same(chosen)
