class_name TestMovement
extends MovementTestSuite
## Movement between a host and its clients, over a real connection.


func test_the_host_passes_on_a_valid_movement() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	_add_copy(sessions[0], _id(sessions[1]))
	_link(sessions[2]).received.connect(_on_seen.bind(_id(sessions[1])))
	_link(sessions[1]).send(_state(1.0, Vector3(0.1, 0.0, 0.0)))
	assert_bool(await _until(func() -> bool: return _seen.size() == 1)).is_true()
	assert_vector(_seen[0].position).is_equal_approx(Vector3(0.1, 0.0, 0.0), Vector3.ONE * 0.001)
