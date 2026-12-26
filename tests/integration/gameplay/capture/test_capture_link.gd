class_name TestCaptureLink
extends CaptureTestSuite
## The chef catches the ingredients over a real connection.


func test_everybody_knows_who_is_grabbed() -> void:
	var sessions: Array[Node] = await _create_match(1)
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()
	assert_array(_grabs).contains_exactly_in_any_order(_three_times([_id(sessions[2]), 1]))
	assert_array(_eliminations).is_empty()


## Who is in the centre of the view is already captured: the machine of the chef knows it. And
## trying while carrying somebody was not a miss.
func test_with_the_hands_free_again_it_chooses_somebody_else() -> void:
	var sessions: Array[Node] = await _create_match(1)
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()
	_ask(sessions[1], CaptureLink.NOBODY)
	await _wait_for_the_host()
	_bodies[_id(sessions[1])].position = _in_front_of(&"potato")
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _marinades.size() == 3)).is_true()
	_bodies[_id(sessions[1])].position = Vector3.ZERO
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _grabs.size() == 6)).is_true()
	assert_int(_grabs[-1][0]).is_equal(SessionLink.HOST_ID)


func test_what_the_host_ignores_goes_to_the_log() -> void:
	var sessions: Array[Node] = await _create_match(1)
	var lines: Lines = Lines.new()
	OS.add_logger(lines)
	_ask(sessions[2], SessionLink.HOST_ID)
	_ask(sessions[1], CaptureLink.NOBODY)
	_ask(sessions[1], _id(sessions[2]))
	_ask_to_place(sessions[1])
	await _wait_for_the_host()
	assert_str(lines.text).contains("cannot place anybody: %s" % CaptureLink.NOT_CARRYING)
	_ask_to_place(sessions[2])
	await _wait_for_the_host()
	assert_str(lines.text).contains("cannot place anybody: %s" % CaptureLink.NOT_THE_CHEF)
	OS.remove_logger(lines)
	for reason: StringName in [
		CaptureLink.NOT_THE_CHEF, GrabRules.NOBODY_THERE, CaptureLink.WAITING
	]:
		assert_str(lines.text).contains(reason)


func test_only_the_ingredients_have_a_state() -> void:
	var sessions: Array[Node] = await _create_match(1)
	var link: CaptureLink = _service(sessions[2])
	for id: int in [999, _id(sessions[1])]:
		link.notify_ingredient_grabbed(id, 1)
		link.notify_ingredient_placed(id, 0, 30.0)
		link.notify_ingredient_eliminated(id, &"hunger")
	assert_array(_grabs + _marinades + _eliminations).is_empty()


func test_the_host_is_a_chef_like_any_other() -> void:
	var sessions: Array[Node] = await _create_match(0)
	_press(sessions[0])
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()


## What the chef sees is the range of the table. Only the host gives a margin for the delay.
func test_only_the_host_gives_a_margin() -> void:
	var sessions: Array[Node] = await _create_match(1)
	var target_id: int = _id(sessions[2])
	var reach: float = GameConfig.balance.grab_range
	_bodies[SessionLink.HOST_ID].position.z = 20.0
	_bodies[target_id].position = Vector3.FORWARD * (reach + 0.2)
	_press(sessions[1])
	await _wait_for_the_host()
	assert_array(_grabs).is_empty()
	_now += GameConfig.balance.grab_miss_cooldown
	_bodies[target_id].position = Vector3.FORWARD * (reach + 0.6)
	_ask(sessions[1], target_id)
	await _wait_for_the_host()
	assert_array(_grabs).is_empty()
	_now += GameConfig.balance.grab_miss_cooldown
	_bodies[target_id].position = Vector3.FORWARD * (reach + 0.4)
	_ask(sessions[1], target_id)
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()


## The host shows the chef 0.1 s late, but it already knows where it is.
func test_the_last_known_place_of_the_chef_counts() -> void:
	var sessions: Array[Node] = await _create_match(1)
	var chef: PlayerBase = _bodies[_id(sessions[1])]
	chef.position.z = 10.0
	chef.sync.buffer.add(MovementState.create(1.0, Vector3.ZERO, Vector2.ZERO, false), 0.0)
	_ask(sessions[1], _id(sessions[2]))
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()


func test_a_miss_makes_the_chef_wait() -> void:
	var sessions: Array[Node] = await _create_match(1)
	var target_id: int = _id(sessions[2])
	var wait: float = GameConfig.balance.grab_miss_cooldown
	# Nobody, somebody out of reach, and who cannot be grabbed: all of them are misses.
	for miss_id: int in [CaptureLink.NOBODY, target_id, _id(sessions[1]), 12345]:
		_bodies[target_id].position.z = 5.0
		_ask(sessions[1], miss_id)
		await _wait_for_the_host()
		_bodies[target_id].position.z = -1.0
		# Asking again before time does not make the wait longer.
		_now += wait - 0.01
		_ask(sessions[1], target_id)
		await _wait_for_the_host()
		assert_array(_grabs).is_empty()
		_now += 0.02
	_ask(sessions[1], target_id)
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()


## In every machine, also in the one of the chef.
func test_everybody_sees_a_miss() -> void:
	var sessions: Array[Node] = await _create_match(1)
	var chef: PlayerBase = _bodies[_id(sessions[1])]
	for session: Node in sessions:
		chef.visual.moves.do_once(&"", 0.0)
		_service(session).notify_grab_missed()
		chef.visual.moves.advance(0.01, 0.0, 0.0)
		assert_str(chef.visual.moves.animation).is_equal(LookMoves.MISS)
	chef.visual.moves.do_once(&"", 0.0)
	_ask(sessions[1], CaptureLink.NOBODY)
	await _wait_for_the_host()
	chef.visual.moves.advance(0.01, 0.0, 0.0)
	assert_str(chef.visual.moves.animation).is_equal(LookMoves.MISS)
	# Out of a match there is no chef.
	_service(sessions[2]).finish()
	_service(sessions[2]).notify_grab_missed()


func test_the_host_ignores_who_cannot_grab() -> void:
	var sessions: Array[Node] = await _create_match(1)
	var chef: PlayerBase = _bodies[_id(sessions[1])]
	# An ingredient, and the chef before everybody has loaded.
	_ask(sessions[2], SessionLink.HOST_ID)
	await _wait_for_the_host()
	chef.can_move = false
	_ask(sessions[1], SessionLink.HOST_ID)
	await _wait_for_the_host()
	assert_array(_grabs).is_empty()
	# None of them was a miss: the chef does not have to wait.
	chef.can_move = true
	_ask(sessions[1], SessionLink.HOST_ID)
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()
	# It already carries one.
	_ask(sessions[1], _id(sessions[2]))
	await _wait_for_the_host()
	assert_array(_grabs).has_size(3)


func test_out_of_the_match_nobody_is_grabbed() -> void:
	var sessions: Array[Node] = await _create_match(1)
	_service(sessions[0]).finish()
	_ask(sessions[1], _id(sessions[2]))
	await _wait_for_the_host()
	assert_array(_grabs).is_empty()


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
