class_name TestRoll
extends MovingAbilityTestSuite
## Roll of the potato (GDD §4.3) between two machines.

const FAR: Vector3 = Vector3(9.0, 0.0, 9.0)
const RAMP_DEGREES: float = 15.0

var _roll: AbilityData = GameConfig.abilities[&"roll"]


## Forward if it is still, and in the direction of its keys if it moves.
func test_on_the_flat_it_goes_slowly_for_its_time() -> void:
	for direction: Vector2 in [Vector2.ZERO, Vector2.RIGHT]:
		var sessions: Array[Node] = await _create_pair(&"potato", 1, FAR)
		var keys: PlayerIntent = (_body(sessions, 1).input as FixedInput).keys
		keys.direction = direction
		_use(sessions[1])
		await _until(func() -> bool: return _state_of(sessions, 1) == &"UsingAbility")
		var start: Vector3 = _place(sessions, 1)
		keys.direction = Vector2.ZERO
		await _wait(roundi(_roll.max_duration * Engine.physics_ticks_per_second) + 10)
		var way: Vector3 = _place(sessions, 1) - start
		var forward: Vector3 = Vector3.RIGHT if direction.x > 0.0 else Vector3.FORWARD
		assert_float(way.dot(forward)).is_equal_approx(_roll.flat_speed * _roll.max_duration, 0.3)
		assert_str(_state_of(sessions, 1)).is_equal(&"Idle")
		assert_int(_corrections(sessions)).is_equal(0)
		assert_array(_ended).has_size(2)
		await _close(sessions)


## With the host and with a client. Crouched, its own limit is the lowest one.
func test_down_a_slope_it_goes_fast_and_nobody_corrects_it() -> void:
	_add_ramp()
	for user: int in 2:
		var sessions: Array[Node] = await _create_pair(&"potato", user, FAR)
		var body: PlayerBase = _body(sessions, user)
		(body.input as FixedInput).keys.wants_crouch = true
		await _wait(60)
		_use(sessions[user])
		var fastest: float = 0.0
		for _step: int in 130:
			await _wait(1)
			var velocity: Vector3 = body.get_real_velocity()
			fastest = maxf(fastest, Vector2(velocity.x, velocity.z).length())
		assert_float(fastest).is_equal_approx(_roll.max_speed, 0.5)
		assert_int(_corrections(sessions)).is_equal(0)
		await _close(sessions)


func test_a_wall_ends_it_for_everybody() -> void:
	const WALL: float = -3.0
	_add_box(Vector3(6.0, 3.0, 1.0), Vector3(0.0, 1.5, WALL - 0.5))
	var sessions: Array[Node] = await _create_pair(&"potato", 1, FAR)
	_use(sessions[1])
	await _wait(12)
	for session: Node in sessions:
		assert_bool(_lies_down(session, _id(sessions[1]))).is_true()
	await _wait(LATER)
	assert_array(_ended).has_size(2)
	for session: Node in sessions:
		assert_bool(_lies_down(session, _id(sessions[1]))).is_false()
	var radius: float = _body(sessions, 1).data.body_radius
	assert_float(_place(sessions, 1).z).is_equal_approx(WALL + radius, 0.05)
	assert_str(_state_of(sessions, 1)).is_equal(&"Idle")


func test_the_chef_stops_it_and_does_not_move() -> void:
	var place: Vector3 = Vector3(0.0, 0.0, -3.0)
	var sessions: Array[Node] = await _create_pair(&"potato", 1, place, GameConfig.CHEF)
	_use(sessions[1])
	await _wait(LATER)
	var touching: float = _body(sessions, 0).data.body_radius + _body(sessions, 1).data.body_radius
	assert_float(_place(sessions, 1).z - place.z).is_between(touching, touching + 0.3)
	assert_vector(_place(sessions, 0)).is_equal_approx(place, Vector3.ONE * 0.01)
	assert_array(_ended).has_size(2)


## Crouched, it fits: the host and a client.
func test_it_goes_through_a_gap() -> void:
	_add_gap(-1.5)
	for user: int in 2:
		var sessions: Array[Node] = await _create_pair(&"potato", user, FAR)
		var body: PlayerBase = _body(sessions, user)
		await _crouch_to(body, -1.4)
		(body.input as FixedInput).keys.wants_crouch = false
		_use(sessions[user])
		await _wait(LATER)
		assert_float(body.global_position.z).is_less(-3.0)
		assert_float(body.global_position.y).is_equal_approx(0.0, 0.01)
		assert_bool(body.is_crouched).is_false()
		# Standing up does not lift the body that rolls, as the other machine sees it.
		var shown: PlayerBase = _bodies[sessions[1 - user]][_id(sessions[user])]
		assert_bool(shown.visual.is_lying()).is_true()
		var model: Node3D = shown.visual.get_child(-1)
		var middle: Vector3 = model.transform * (Vector3.UP * body.data.body_height * 0.5)
		assert_float(middle.y).is_equal_approx(body.data.body_radius, 0.001)
		assert_int(_corrections(sessions)).is_equal(0)
		await _close(sessions)


## The camera turns as much as the body, only for who rolls. Its head does not: it is where it looks
## and speaks from.
func test_the_camera_turns_with_the_body_and_ends_straight() -> void:
	for does_turn: bool in [true, false]:
		GameConfig.settings.does_view_roll = does_turn
		var sessions: Array[Node] = await _create_pair(&"potato", 1, FAR)
		var id: int = _id(sessions[1])
		var body: PlayerBase = _body(sessions, 1)
		var camera: Camera3D = body.head().get_node("Camera")
		_use(sessions[1])
		await _wait(30)
		for session: Node in sessions:
			var shown: PlayerBase = _bodies[session][id]
			assert_float(shown.head().rotation.z).is_equal(0.0)
			assert_float(shown.head().position.y).is_equal_approx(shown.data.camera_height, 0.001)
			var other: Camera3D = shown.head().get_node("Camera")
			var is_straight: bool = other.basis.is_equal_approx(Basis.IDENTITY)
			assert_bool(is_straight).is_equal(session == sessions[0] or not does_turn)
		assert_bool(await _until(func() -> bool: return _ended.size() == 2)).is_true()
		await _wait(60)
		assert_float(camera.basis.get_rotation_quaternion().get_angle()).is_less(0.1)
		await _close(sessions)
	GameConfig.settings.does_view_roll = true


## The answer of the host takes a while with a real connection.
func test_its_body_does_not_wait_for_the_host_to_get_up() -> void:
	for is_pushed: bool in [false, true]:
		var sessions: Array[Node] = await _create_pair(&"potato", 1, FAR)
		var body: PlayerBase = _body(sessions, 1)
		_use(sessions[1])
		await _wait(20)
		assert_bool(body.visual.is_lying()).is_true()
		if is_pushed:
			_services(sessions[1]).abilities.notify_pushed(body.player_id, Vector3.RIGHT, 5.0)
		else:
			body.enter_state(&"Idle")
		# The host has not said anything yet. Who has been knocked down goes on lying.
		assert_bool(body.ability.is_active).is_true()
		assert_bool(body.visual.is_lying()).is_equal(is_pushed)
		await _close(sessions)


## It has crashed before its time: the host stops allowing its speed.
func test_who_crashes_cannot_go_on_at_its_speed() -> void:
	_add_box(Vector3(6.0, 3.0, 1.0), Vector3(0.0, 1.5, -3.5))
	var sessions: Array[Node] = await _create_pair(&"potato", 1, FAR)
	var copy: PlayerBase = _bodies[sessions[0]][_id(sessions[1])]
	_use(sessions[1])
	assert_bool(await _until(func() -> bool: return _ended.size() == 2)).is_true()
	var end: float = copy.sync.clock.call()
	assert_float(copy.sync.get("_fast_until")).is_between(end, end + MovementSync.LONGEST_TRIP)


func test_a_capture_ends_it() -> void:
	var sessions: Array[Node] = await _create_pair(&"potato", 1, FAR, GameConfig.CHEF)
	_use(sessions[1])
	await _wait(12)
	assert_array(_ended).is_empty()
	for session: Node in sessions:
		_services(session).capture.notify_ingredient_grabbed(_id(sessions[1]), 1)
	await _wait(LATER)
	assert_array(_ended).has_size(2)


func test_a_push_ends_it() -> void:
	var sessions: Array[Node] = await _create_pair(&"potato", 1, FAR)
	_use(sessions[1])
	await _wait(12)
	_services(sessions[0]).abilities.push(_id(sessions[1]), Vector3.RIGHT, 5.0)
	await _wait(LATER)
	assert_array(_ended).has_size(2)
	# The end of the Roll does not raise it.
	for session: Node in sessions:
		assert_bool(_lies_down(session, _id(sessions[1]))).is_true()
	await _wait(UP_AGAIN)
	for session: Node in sessions:
		assert_bool(_lies_down(session, _id(sessions[1]))).is_false()
	assert_str(_state_of(sessions, 1)).is_equal(&"Idle")


## Without the ability, an end means nothing.
func test_wrong_messages_change_nothing() -> void:
	var sessions: Array[Node] = await _create_pair(&"potato", 1, FAR)
	for session: Node in sessions:
		_services(session).abilities.stop()
	_services(sessions[1]).abilities.notify_ability_ended(12345)
	await _wait(12)
	assert_array(_ended).is_empty()


func _lies_down(session: Node, player_id: int) -> bool:
	var body: PlayerBase = _bodies[session][player_id]
	return body.visual.is_lying()


## It goes down from the origin, forward. The floor would cover it.
func _add_ramp() -> void:
	(find_children("*", "LevelBlock", false, false)[0] as LevelBlock).position.y = -20.0
	var ramp: LevelBlock = auto_free(LevelBlock.new())
	ramp.size = Vector3(6.0, 1.0, 40.0)
	add_child(ramp)
	ramp.rotation.x = -deg_to_rad(RAMP_DEGREES)
	ramp.position = -ramp.basis.y - ramp.basis.z * 15.0
