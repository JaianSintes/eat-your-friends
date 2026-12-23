class_name TestHeight
extends MovementTestSuite
## Jumps, landings and corrections between a host and its clients, over a real connection.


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
