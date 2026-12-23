class_name TestMovement
extends SessionTestSuite
## Movement between a host and its clients, over a real connection.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")

var _seen: Array[MovementState] = []
var _places: Array[Vector3] = []


func before_test() -> void:
	super()
	_seen.clear()
	_places.clear()
	_add_floor()
	await get_tree().physics_frame


func test_the_host_passes_on_a_valid_movement() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	_add_copy(sessions[0], _id(sessions[1]))
	_link(sessions[2]).received.connect(_on_seen.bind(_id(sessions[1])))
	_link(sessions[1]).send(_state(1.0, Vector3(0.1, 0.0, 0.0)))
	assert_bool(await _until(func() -> bool: return _seen.size() == 1)).is_true()
	assert_vector(_seen[0].position).is_equal_approx(Vector3(0.1, 0.0, 0.0), Vector3.ONE * 0.001)


func test_the_flashlight_reaches_the_others_through_the_host() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	_add_copy(sessions[0], _id(sessions[1]))
	_link(sessions[2]).received.connect(_on_seen.bind(_id(sessions[1])))
	for is_lit: bool in [true, false]:
		_seen.clear()
		var time: float = 1.0 if is_lit else 2.0
		var state: MovementState = MovementState.create(
			time, Vector3.ZERO, Vector2.ZERO, false, is_lit
		)
		_link(sessions[1]).send(state)
		assert_bool(await _until(func() -> bool: return _seen.size() == 1)).is_true()
		assert_bool(_seen[0].is_lit).is_equal(is_lit)


func test_a_movement_over_the_limit_is_corrected_and_nobody_sees_it() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	var copy: PlayerBase = _add_copy(sessions[0], _id(sessions[1]))
	_link(sessions[1]).corrected.connect(func(place: Vector3) -> void: _places.append(place))
	_link(sessions[2]).received.connect(_on_seen.bind(_id(sessions[1])))
	_link(sessions[1]).send(_state(1.0, Vector3(50.0, 0.0, 0.0)))
	assert_bool(await _until(func() -> bool: return _places.size() == 1)).is_true()
	assert_vector(_places[0]).is_equal(Vector3.ZERO)
	assert_int(copy.sync.corrections).is_equal(1)
	assert_bool(await _until(func() -> bool: return _seen.size() == 1)).is_true()
	assert_vector(_seen[0].position).is_equal(Vector3.ZERO)
	# From the right place, the movement is accepted again.
	_link(sessions[1]).send(_state(2.0, Vector3(0.1, 0.0, 0.0)))
	assert_bool(await _until(func() -> bool: return _seen.size() == 2)).is_true()
	assert_float(_seen[1].position.x).is_equal_approx(0.1, 0.001)


func test_who_crosses_the_floor_or_flies_goes_back_to_it() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	var copy: PlayerBase = _add_copy(sessions[0], _id(sessions[1]))
	_link(sessions[1]).corrected.connect(func(place: Vector3) -> void: _places.append(place))
	var wrong: Array[Vector3] = [Vector3(0.0, -2.0, 0.0), Vector3(0.0, 2.0, 0.0)]
	for index: int in wrong.size():
		_link(sessions[1]).send(_state(1.0 + index, wrong[index]))
		var has_answer: Callable = func() -> bool: return _places.size() == index + 1
		assert_bool(await _until(has_answer)).is_true()
		assert_vector(_places[index]).is_equal(Vector3.ZERO)
		assert_int(copy.sync.corrections).is_equal(index + 1)


func test_from_the_air_it_goes_back_to_the_last_support() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	var copy: PlayerBase = _add_copy(sessions[0], _id(sessions[1]))
	_link(sessions[0]).received.connect(_on_seen.bind(_id(sessions[1])))
	_link(sessions[1]).corrected.connect(func(place: Vector3) -> void: _places.append(place))
	_link(sessions[1]).send(_state(1.0, Vector3(3.0, 1.0, 0.0)))
	assert_bool(await _until(func() -> bool: return _seen.size() == 1)).is_true()
	_link(sessions[1]).send(_state(2.0, Vector3(3.0, 3.0, 0.0)))
	assert_bool(await _until(func() -> bool: return _places.size() == 1)).is_true()
	assert_vector(_places[0]).is_equal(Vector3.ZERO)
	# The distance counts from there: from the air, this would be too far.
	_link(sessions[1]).send(_state(3.0, Vector3(-4.0, 0.0, 0.0)))
	assert_bool(await _until(func() -> bool: return _seen.size() == 3)).is_true()
	assert_int(copy.sync.corrections).is_equal(1)


## A modified client that repeats the same place in the air after each correction.
func test_who_ignores_the_corrections_is_seen_on_the_floor() -> void:
	const HEIGHT: float = 1.2
	const SECONDS: int = 10
	const LONGEST: float = 1.5
	var sessions: Array[Node] = await _create_sessions(3)
	var copy: PlayerBase = PLAYER.instantiate()
	var now: Array[float] = [0.0]
	sessions[0].add_child(copy)
	copy.sync.clock = func() -> float: return now[0]
	copy.start(_id(sessions[1]), _link(sessions[0]), null)
	_link(sessions[2]).received.connect(_on_seen.bind(_id(sessions[1])))
	_link(sessions[1]).corrected.connect(func(place: Vector3) -> void: _places.append(place))
	for step: int in SECONDS * MovementSync.SENDS_PER_SECOND:
		now[0] += 1.0 / MovementSync.SENDS_PER_SECOND
		_link(sessions[1]).send(_state(now[0], Vector3.UP * HEIGHT))
		var is_answered: Callable = func() -> bool:
			return _seen.size() == step + 1 and _places.size() == copy.sync.corrections
		if not await _until(is_answered):
			fail("Nobody knows where the player is after %.1f s" % now[0])
			return
	for state: MovementState in _seen:
		if state.time > LONGEST:
			assert_vector(state.position).is_equal(Vector3.ZERO)


## The message of a landing can be lost: the next one tells it.
func test_a_landing_is_known_with_the_next_message() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	var copy: PlayerBase = _add_copy(sessions[0], _id(sessions[1]))
	_link(sessions[2]).received.connect(_on_seen.bind(_id(sessions[1])))
	var landing: MovementState = _state(2.0, Vector3(0.2, 0.0, 0.0))
	_link(sessions[1]).send(_state(1.0, Vector3(0.1, 0.5, 0.0)))
	_link(sessions[1]).send(_state(3.0, Vector3(0.3, 0.5, 0.0)), landing)
	# The second time, everybody knows it.
	_link(sessions[1]).send(_state(4.0, Vector3(0.4, 0.6, 0.0)), landing)
	assert_bool(await _until(func() -> bool: return _seen.size() == 4)).is_true()
	var times: Array = _seen.map(func(state: MovementState) -> float: return state.time)
	assert_array(times).is_equal([1.0, 2.0, 3.0, 4.0])
	assert_float(_seen[1].position.y).is_equal(0.0)
	assert_int(copy.sync.corrections).is_equal(0)


func test_a_false_landing_is_one_correction_and_not_two() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	var copy: PlayerBase = _add_copy(sessions[0], _id(sessions[1]))
	_link(sessions[1]).corrected.connect(func(place: Vector3) -> void: _places.append(place))
	var far: Vector3 = Vector3(50.0, 0.0, 0.0)
	_link(sessions[1]).send(_state(2.0, far), _state(1.0, far))
	assert_bool(await _until(func() -> bool: return _places.size() == 1)).is_true()
	await get_tree().create_timer(TIMEOUT * 0.2).timeout
	assert_int(copy.sync.corrections).is_equal(1)


## Its landings last one physics step, and the messages go every two.
func test_jumping_all_the_time_is_valid() -> void:
	const STEPS: int = 240
	var sessions: Array[Node] = await _create_sessions(2)
	var copy: PlayerBase = _add_copy(sessions[0], _id(sessions[1]))
	var player: PlayerBase = PLAYER.instantiate()
	var source: FixedInput = FixedInput.new()
	sessions[1].add_child(player)
	player.add_child(source)
	player.start(_id(sessions[1]), _link(sessions[1]), source)
	for _step: int in STEPS:
		source.keys.wants_jump = true
		await get_tree().physics_frame
	assert_int(copy.sync.corrections).is_equal(0)


## It leaves the floor before the host has seen it there.
func test_jumping_right_after_a_correction_is_valid() -> void:
	const STEPS_BEFORE: int = 10
	const STEPS_AFTER: int = 30
	var sessions: Array[Node] = await _create_sessions(2)
	var copy: PlayerBase = _add_copy(sessions[0], _id(sessions[1]))
	var player: PlayerBase = PLAYER.instantiate()
	var source: FixedInput = FixedInput.new()
	sessions[1].add_child(player)
	player.add_child(source)
	player.start(_id(sessions[1]), _link(sessions[1]), source)
	for _step: int in STEPS_BEFORE:
		await get_tree().physics_frame
	assert_bool(player.is_on_floor()).is_true()
	_link(sessions[1]).corrected.connect(
		func(_place: Vector3) -> void: source.keys.wants_jump = true
	)
	player.global_position = Vector3(50.0, 0.0, 0.0)
	var highest: float = 0.0
	for _step: int in STEPS_AFTER:
		await get_tree().physics_frame
		highest = maxf(highest, player.global_position.y)
	assert_int(copy.sync.corrections).is_equal(1)
	assert_float(highest).is_greater(1.0)


func test_moving_forward_from_each_correction_is_not_faster() -> void:
	const SECONDS: float = 5.0
	const STEPS: int = 30
	var sessions: Array[Node] = await _create_sessions(2)
	var copy: PlayerBase = PLAYER.instantiate()
	var now: Array[float] = [0.0]
	sessions[0].add_child(copy)
	copy.sync.clock = func() -> float: return now[0]
	copy.start(_id(sessions[1]), _link(sessions[0]), null)
	_link(sessions[0]).received.connect(_on_seen.bind(_id(sessions[1])))
	_link(sessions[1]).corrected.connect(func(place: Vector3) -> void: _places.append(place))
	_places.append(Vector3.ZERO)
	for step: int in STEPS:
		now[0] = SECONDS * (step + 1) / STEPS
		_seen.clear()
		var corrections: int = copy.sync.corrections
		# Before sending: the answer can arrive in the same frame.
		var known: int = _places.size()
		_link(sessions[1]).send(_state(now[0], _places[-1] + Vector3.RIGHT * 7.0))
		assert_bool(await _until(func() -> bool: return _seen.size() == 1)).is_true()
		if copy.sync.corrections == corrections:
			_places.append(_seen[0].position)
		else:
			assert_bool(await _until(func() -> bool: return _places.size() > known)).is_true()
	assert_int(copy.sync.corrections).is_greater(1)
	var limit: float = copy.allowed_speed(false) * GameConfig.balance.speed_tolerance
	assert_float(_places[-1].x).is_greater(0.0)
	assert_float(_places[-1].x).is_less(limit * (SECONDS + 1.0))


func test_who_is_not_accepted_sees_nothing() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	var stranger: Node = _create_session()
	var link: Node = stranger.get_node("Link")
	stranger.multiplayer.connected_to_server.disconnect(Callable(link, "_on_connected_to_server"))
	stranger.call("join", LocalTransport.new(_port))
	var peers: Callable = func() -> int: return sessions[0].multiplayer.get_peers().size()
	assert_bool(await _until(func() -> bool: return peers.call() == 2)).is_true()
	_link(stranger).received.connect(_on_seen_by_stranger)
	_link(sessions[1]).received.connect(_on_seen.bind(SessionLink.HOST_ID))
	_link(sessions[0]).send(_state(1.0, Vector3.ZERO))
	assert_bool(await _until(func() -> bool: return _seen.size() == 1)).is_true()
	await get_tree().create_timer(TIMEOUT * 0.2).timeout
	assert_array(_places).is_empty()


func test_what_was_sent_before_knowing_the_correction_is_ignored() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	var copy: PlayerBase = _add_copy(sessions[0], _id(sessions[1]))
	_link(sessions[1]).corrected.connect(func(place: Vector3) -> void: _places.append(place))
	for index: int in 5:
		_link(sessions[1]).send(_state(1.0 + index, Vector3(50.0, 0.0, 0.0)))
	assert_bool(await _until(func() -> bool: return _places.size() == 1)).is_true()
	await get_tree().create_timer(TIMEOUT * 0.4).timeout
	assert_int(copy.sync.corrections).is_equal(1)


func test_who_is_corrected_goes_back() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	_add_copy(sessions[0], _id(sessions[1]))
	var player: PlayerBase = PLAYER.instantiate()
	sessions[1].add_child(player)
	var source: PlayerInput = PlayerInput.new()
	player.add_child(source)
	player.start(_id(sessions[1]), _link(sessions[1]), source)
	player.teleport(Vector3(50.0, 0.0, 0.0))
	assert_bool(await _until(func() -> bool: return player.global_position.x < 1.0)).is_true()


func test_it_is_sent_as_often_as_the_specification_says() -> void:
	const STEPS: int = 60
	var sessions: Array[Node] = await _create_sessions(2)
	_link(sessions[0]).received.connect(_on_seen.bind(_id(sessions[1])))
	var player: PlayerBase = PLAYER.instantiate()
	sessions[1].add_child(player)
	var source: PlayerInput = PlayerInput.new()
	player.add_child(source)
	player.start(_id(sessions[1]), _link(sessions[1]), source)
	for _step: int in STEPS:
		await get_tree().physics_frame
	await get_tree().create_timer(TIMEOUT * 0.2).timeout
	# One second of physics, and what was sent while waiting for the last ones.
	assert_int(_seen.size()).is_between(27, 38)


func test_impossible_numbers_are_ignored() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	_link(sessions[0]).received.connect(_on_seen.bind(_id(sessions[1])))
	_link(sessions[1]).send(_state(1.0, Vector3(NAN, 0.0, 0.0)))
	_link(sessions[1]).send(_state(1.5, Vector3(0.0, 3e38, 0.0)))
	_link(sessions[1]).send(_state(2.0, Vector3.ZERO))
	assert_bool(await _until(func() -> bool: return _seen.size() == 1)).is_true()
	assert_float(_seen[0].time).is_equal(2.0)


func test_a_late_message_is_ignored() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	_link(sessions[0]).received.connect(_on_seen.bind(_id(sessions[1])))
	for time: float in [2.0, 1.0, 3.0]:
		_link(sessions[1]).send(_state(time, Vector3.ZERO))
	assert_bool(await _until(func() -> bool: return _seen.size() == 2)).is_true()
	assert_float(_seen[0].time).is_equal(2.0)
	assert_float(_seen[1].time).is_equal(3.0)


func _on_seen(player_id: int, state: MovementState, expected_id: int) -> void:
	assert_int(player_id).is_equal(expected_id)
	_seen.append(state)


func _on_seen_by_stranger(_player_id: int, state: MovementState) -> void:
	_places.append(state.position)


func _state(time: float, place: Vector3) -> MovementState:
	return MovementState.create(time, place, Vector2.ZERO, false)


func _link(session: Node) -> MovementLink:
	return session.get("movement")


func _id(session: Node) -> int:
	return session.multiplayer.get_unique_id()


## The character of a client in the machine of the host, which is the one that checks it.
func _add_copy(host: Node, player_id: int) -> PlayerBase:
	var player: PlayerBase = PLAYER.instantiate()
	host.add_child(player)
	player.start(player_id, _link(host), null)
	return player
