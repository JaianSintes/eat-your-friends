class_name TestStation
extends CaptureTestSuite
## The chef carries an ingredient to its post, over a real connection.


func test_everybody_sees_it_in_the_arms_and_then_in_its_post() -> void:
	var sessions: Array[Node] = await _create_match(1)
	var target_id: int = _id(sessions[2])
	var target: PlayerBase = _bodies[target_id]
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()
	assert_bool(target.captivity.is_active()).is_true()
	var chef: PlayerBase = _bodies[_id(sessions[1])]
	chef.position = _in_front_of(&"potato")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(target.position.distance_to(chef.position)).is_less(1.2)
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _marinades.size() == 3)).is_true()
	var duration: float = GameConfig.balance.marinate_duration
	assert_array(_marinades).contains_exactly_in_any_order(_three_times([target_id, 1, duration]))
	assert_vector(target.position).is_equal_approx(_posts[1].seat_place(), Vector3.ONE * 0.001)


## The post of another one, between two but looking at the other, and out of the station.
func test_it_is_placed_only_in_its_post() -> void:
	var sessions: Array[Node] = await _create_match(1)
	var chef: PlayerBase = _bodies[_id(sessions[1])]
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()
	var between: Vector3 = (_in_front_of(&"mushroom") + _in_front_of(&"potato")) * 0.5
	var attempts: Dictionary[Vector3, float] = {
		_in_front_of(&"mushroom"): 0.0,
		between: 0.5,
		Vector3.ZERO: 0.0,
		_in_front_of(&"potato") + Vector3.BACK: 0.0,
	}
	var rules: CaptureRules = _service(sessions[0]).get("_rules")
	var lines: Lines = Lines.new()
	OS.add_logger(lines)
	for place: Vector3 in attempts:
		chef.position = place
		chef.input.yaw = attempts[place]
		_press(sessions[1])
		await _wait_for_the_host()
		assert_array(_marinades).is_empty()
	OS.remove_logger(lines)
	# Its machine did not even ask.
	assert_str(lines.text).not_contains("cannot place")
	assert_int(rules.carried()).is_equal(_id(sessions[2]))
	chef.position = between
	chef.input.yaw = -0.5
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _marinades.size() == 3)).is_true()


## What a modified client could ask for.
func test_the_host_checks_who_places_and_where() -> void:
	var sessions: Array[Node] = await _create_match(1)
	var chef: PlayerBase = _bodies[_id(sessions[1])]
	# Carrying nobody.
	chef.position = _in_front_of(&"potato")
	_ask_to_place(sessions[1])
	await _wait_for_the_host()
	chef.position = Vector3.ZERO
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()
	# Too far, and looking away.
	_ask_to_place(sessions[1])
	await _wait_for_the_host()
	chef.position = _in_front_of(&"potato")
	_ask_to_place(sessions[1], PI)
	_ask_to_place(sessions[1], NAN)
	# Who is carried places itself, and another ingredient does it.
	_ask_to_place(sessions[2])
	_ask_to_place(sessions[0])
	await _wait_for_the_host()
	assert_array(_marinades).is_empty()
	_ask_to_place(sessions[1])
	assert_bool(await _until(func() -> bool: return _marinades.size() == 3)).is_true()
