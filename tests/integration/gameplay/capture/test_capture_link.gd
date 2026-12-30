class_name TestCaptureLink
extends CaptureTestSuite
## The chef catches the ingredients over a real connection.


func test_everybody_knows_who_is_grabbed() -> void:
	var sessions: Array[Node] = await _create_match(1)
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()
	assert_array(_grabs).contains_exactly_in_any_order(_three_times([_id(sessions[2]), 1]))
	assert_array(_eliminations).is_empty()


## Its last capture: first it is grabbed and then it is out, and the hands are free again.
func test_the_last_capture_eliminates() -> void:
	var sessions: Array[Node] = await _create_match(1)
	var target_id: int = _id(sessions[2])
	assert_int(GameConfig.characters[&"potato"].captures_to_eliminate).is_equal(2)
	_ask(sessions[1], target_id)
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()
	assert_array(_eliminations).is_empty()
	var rules: CaptureRules = _service(sessions[0]).rules
	rules.place()
	rules.rescue(target_id, SessionLink.HOST_ID)
	_grabs.clear()
	_ask(sessions[1], target_id)
	assert_bool(await _until(func() -> bool: return _eliminations.size() == 3)).is_true()
	assert_array(_grabs).contains_exactly_in_any_order(_three_times([target_id, 2]))
	assert_array(_eliminations).contains_exactly_in_any_order(
		_three_times([target_id, CaptureRules.CAPTURES])
	)
	assert_bool(_bodies[target_id].visible).is_false()
	rules.advance(GameConfig.balance.eat_duration)
	# The machine of the chef no longer chooses it.
	_bodies[target_id].position = Vector3(0.0, 0.0, -1.0)
	_bodies[SessionLink.HOST_ID].position = Vector3(0.5, 0.0, -1.0)
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _grabs.size() == 6)).is_true()
	assert_int(_grabs[-1][0]).is_equal(SessionLink.HOST_ID)


func test_who_leaves_frees_the_hands_of_the_chef() -> void:
	var sessions: Array[Node] = await _create_match(1)
	var target_id: int = _id(sessions[2])
	_ask(sessions[1], target_id)
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()
	sessions[2].call("leave")
	assert_bool(await _until(func() -> bool: return _eliminations.size() == 2)).is_true()
	assert_array(_eliminations[0]).is_equal([target_id, CaptureRules.DISCONNECTED])
	_bodies[SessionLink.HOST_ID].position = Vector3.FORWARD
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _grabs.size() == 5)).is_true()
