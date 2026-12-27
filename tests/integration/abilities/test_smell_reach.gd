class_name TestSmellReach
extends SmellTestSuite
## How far the smell of the chef finds and is heard in each phase (GDD §5.3 and §5.4).


## The radius of each phase, and the cooldown of the phase in which it ends.
func test_each_phase_has_its_radius_and_its_cooldown() -> void:
	const CASES: Array[Array] = [
		[0, 9.5, 1], [0, 10.5, 0], [1, 12.5, 1], [1, 13.5, 0], [2, 12.5, 1]
	]
	var cooldowns: Array[float] = [30.0, 20.0, 12.0]
	for case: Array in CASES:
		_revealed.clear()
		var distance: float = case[1]
		var phase: int = case[0]
		var found: int = case[2]
		var sessions: Array[Node] = await _create_pair(GameConfig.CHEF, 1, Vector3.RIGHT * distance)
		_set_phase(sessions, phase)
		_smell(sessions, 1)
		await _wait(SOON)
		await _finish_smelling(sessions)
		assert_array(_revealed[0]).override_failure_message(str(case)).has_size(found)
		# Also when it finds nobody. Here the other machine is the host.
		for session: Node in sessions:
			assert_float(_services(session).smell.cooldown_left).is_between(
				cooldowns[phase] - 1.0, cooldowns[phase]
			)
		_smell(sessions, 1)
		await _wait(SOON)
		assert_array(_smelling(sessions)).is_equal([false, false])
		await _close(sessions)


func test_furniture_does_not_stop_it_and_walls_do_until_the_last_phase() -> void:
	# Layer, phase, distance, and how many it finds.
	const CASES: Array[Array] = [
		[CollisionLayers.WORLD_PROPS, 0, 8.0, 1],
		[CollisionLayers.WORLD_WALLS, 0, 3.0, 0],
		[CollisionLayers.WORLD_WALLS, 1, 3.0, 0],
		[CollisionLayers.WORLD_WALLS, 2, 5.5, 1],
		[CollisionLayers.WORLD_WALLS, 2, 6.5, 0],
	]
	for case: Array in CASES:
		_revealed.clear()
		var distance: float = case[2]
		var phase: int = case[1]
		var found: int = case[3]
		var wall: LevelBlock = LevelBlock.new()
		wall.size = Vector3(0.2, 3.0, 4.0)
		wall.position = Vector3.RIGHT * 1.5
		wall.collision_layer = case[0]
		add_child(wall)
		var sessions: Array[Node] = await _create_pair(GameConfig.CHEF, 1, Vector3.RIGHT * distance)
		_set_phase(sessions, phase)
		_smell(sessions, 1)
		await _wait(SOON)
		await _finish_smelling(sessions)
		assert_array(_revealed[0]).override_failure_message(str(case)).has_size(found)
		await _close(sessions)
		wall.free()


## Who passed by the chef and is far now: the trail says where it went, but not where it is.
func test_who_has_gone_away_leaves_its_trail() -> void:
	for wall_at: float in [0.0, 5.0]:
		_revealed.clear()
		var sessions: Array[Node] = await _create_pair(GameConfig.CHEF, 1, NEAR)
		if wall_at > 0.0:
			_add_wall(Vector3.RIGHT * wall_at)
			await _wait(2)
		var link: SmellLink = _services(sessions[0]).smell
		var trail: ScentTrail = ScentTrail.new()
		var now: float = link.get("_now")
		for step: int in 12:
			trail.add(Vector3.RIGHT * (2.0 + step * 2.0), now + step * ScentTrail.STEP)
		link.set("_now", now + 12.0 * ScentTrail.STEP + GameConfig.balance.smell_channel_time)
		link.get("_trails")[_id(sessions[0])] = trail
		_body(sessions, 0).teleport(Vector3.RIGHT * 24.0)
		link._reveal()
		await _wait(SOON)
		assert_array(_revealed).is_equal([[_id(sessions[0])]])
		var farthest: float = 0.0
		for place: Vector3 in (_body(sessions, 1) as Chef).scents.places:
			farthest = maxf(farthest, place.x)
		# The clouds are out of the way, and the way is not the exact one.
		var expected: float = 4.0 if wall_at > 0.0 else 8.0
		assert_float(farthest).is_between(expected - 1.5, expected + 2.5)
		await _close(sessions)


func test_a_disguise_does_not_hide_it() -> void:
	var sessions: Array[Node] = await _create_pair(GameConfig.CHEF, 1, NEAR)
	_use(sessions[0])
	await _wait(SOON)
	assert_bool(_body(sessions, 0).is_disguised).is_true()
	_smell(sessions, 1)
	await _wait(SOON)
	await _finish_smelling(sessions)
	assert_array(_revealed).is_equal([[_id(sessions[0])]])


## Who can be found hears it. In the first two phases a wall leaves less of it, and in the last
## one it is heard as far as it finds.
func test_it_is_heard_as_far_as_it_finds() -> void:
	var sessions: Array[Node] = await _create_pair(GameConfig.CHEF, 1, NEAR)
	_set_phase(sessions, 0)
	assert_bool(await _is_heard(sessions, 9.5)).is_true()
	assert_bool(await _is_heard(sessions, 10.5)).is_false()
	_set_phase(sessions, 1)
	assert_bool(await _is_heard(sessions, 12.5)).is_true()
	_add_wall(Vector3.RIGHT * 1.5)
	await _wait(2)
	_set_phase(sessions, 0)
	assert_bool(await _is_heard(sessions, 3.5)).is_true()
	assert_bool(await _is_heard(sessions, 4.5)).is_false()
	_set_phase(sessions, 2)
	assert_bool(await _is_heard(sessions, 5.5)).is_true()
	assert_bool(await _is_heard(sessions, 6.5)).is_false()


func _is_heard(sessions: Array[Node], distance: float) -> bool:
	var chef: Chef = _body(sessions, 1)
	var ear: Vector3 = chef.head().global_position + Vector3.RIGHT * distance
	var listener: Camera3D = auto_free(Camera3D.new())
	add_child(listener)
	listener.global_position = ear
	listener.make_current()
	chef.smell.start()
	await _wait(2)
	var sound: PlacedSound = chef.head().find_children("*", "PlacedSound", false, false)[0]
	assert_bool(sound.is_sounding()).is_true()
	var is_heard: bool = sound.volume_from(ear) > Attenuation.SILENCE_DB
	chef.smell.finish()
	assert_bool(sound.is_sounding()).is_false()
	return is_heard


func _add_wall(place: Vector3) -> void:
	_add_box(Vector3(0.2, 3.0, 4.0), place + Vector3.UP * 1.5)
