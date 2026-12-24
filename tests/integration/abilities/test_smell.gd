class_name TestSmell
extends SmellTestSuite
## Smell of the chef (GDD §5.3) between two machines: when it starts, when it ends and who sees
## what it finds.

## Without a machine: while it is free, the captured ones stay in play.
const POTATO: int = 99


## The host and a client as the chef. The mushroom sees nothing.
func test_only_the_chef_sees_who_is_near() -> void:
	for user: int in 2:
		_started = 0
		_revealed.clear()
		var sessions: Array[Node] = await _create_pair(GameConfig.CHEF, user, NEAR)
		_smell(sessions, user)
		await _wait(SOON)
		assert_int(_started).is_equal(2)
		assert_array(_smelling(sessions)).is_equal([true, true])
		assert_str(_state_of(sessions, user)).is_equal("Smelling")
		assert_array(_revealed).is_empty()
		await _finish_smelling(sessions)
		assert_array(_smelling(sessions)).is_equal([false, false])
		assert_array(_revealed).is_equal([[_id(sessions[1 - user])]])
		assert_vector(_silhouettes(sessions, user, user)[0]).is_equal_approx(
			NEAR + Vector3.UP * 0.6, Vector3(0.05, 0.3, 0.05)
		)
		assert_array(_silhouettes(sessions, 1 - user, user)).is_empty()
		assert_str(_state_of(sessions, user)).is_equal("Idle")
		assert_int(_corrections(sessions)).is_equal(0)
		await _close(sessions)


## With its real time, and nothing before.
func test_it_takes_two_seconds() -> void:
	var sessions: Array[Node] = await _create_pair(GameConfig.CHEF, 1, NEAR)
	_smell(sessions, 1)
	await _wait(110)
	assert_array(_revealed).is_empty()
	await _wait(30)
	assert_array(_revealed).has_size(1)


func test_the_silhouettes_last_their_time() -> void:
	var sessions: Array[Node] = await _create_pair(GameConfig.CHEF, 1, NEAR)
	_smell(sessions, 1)
	await _wait(SOON)
	await _finish_smelling(sessions)
	var chef: Chef = _body(sessions, 1)
	# The frames of the test count too.
	chef.silhouettes._process(GameConfig.balance.smell_reveal_duration - 1.0)
	assert_array(_silhouettes(sessions, 1, 1)).has_size(1)
	chef.silhouettes._process(1.0)
	assert_array(_silhouettes(sessions, 1, 1)).is_empty()


func test_moving_cancels_it_and_costs_nothing() -> void:
	var sessions: Array[Node] = await _create_pair(GameConfig.CHEF, 1, NEAR)
	_smell(sessions, 1)
	await _wait(SOON)
	_keys(sessions, 1).direction = Vector2.UP
	await _wait(SOON)
	assert_array(_smelling(sessions)).is_equal([false, false])
	assert_float(_place(sessions, 1).z).is_greater(0.1)
	_keys(sessions, 1).direction = Vector2.ZERO
	_services(sessions[0]).smell._physics_process(2.0)
	await _wait(SOON)
	assert_array(_revealed).is_empty()
	_smell(sessions, 1)
	await _wait(SOON)
	assert_array(_smelling(sessions)).is_equal([true, true])


## Nobody is crouched in the air, also with the key held.
func test_who_smells_crouched_stands_up_if_it_falls() -> void:
	var sessions: Array[Node] = await _create_pair(GameConfig.CHEF, 1, NEAR)
	_keys(sessions, 1).wants_crouch = true
	await _wait(SOON)
	_smell(sessions, 1)
	await _wait(SOON)
	assert_str(_state_of(sessions, 1)).is_equal("Smelling")
	assert_bool(_body(sessions, 1).is_crouched).is_true()
	for body: StaticBody3D in find_children("*", "StaticBody3D", true, false):
		body.collision_layer = 0
	await _wait(3)
	_keys(sessions, 1).direction = Vector2.UP
	await _wait(3)
	assert_str(_state_of(sessions, 1)).is_equal("Air")
	assert_bool(_body(sessions, 1).is_crouched).is_false()


## A modified client that does not say that it moves.
func test_the_host_cancels_it_if_the_chef_moves_without_saying_it() -> void:
	var sessions: Array[Node] = await _create_pair(GameConfig.CHEF, 1, NEAR)
	_smell(sessions, 1)
	await _wait(75)
	for _step: int in 25:
		_body(sessions, 1).global_position.z += 0.05
		await _wait(1)
	assert_array(_smelling(sessions)).is_equal([false, false])
	assert_array(_revealed).is_empty()


## With somebody in its arms, in the air, or if it is not the chef.
func test_who_cannot_smell_is_ignored() -> void:
	var sessions: Array[Node] = await _create_pair(GameConfig.CHEF, 1, NEAR)
	_services(sessions[0]).smell.press()
	await _wait(SOON)
	assert_array(_smelling(sessions)).is_equal([false, false])
	# In the air: there is no floor any more.
	var floors: Array[Node] = find_children("*", "StaticBody3D", true, false)
	for body: StaticBody3D in floors:
		body.collision_layer = 0
	await _wait(8)
	_smell(sessions, 1)
	await _wait(SOON)
	assert_array(_smelling(sessions)).is_equal([false, false])
	for body: StaticBody3D in floors:
		body.collision_layer = CollisionLayers.WORLD_WALLS
	_body(sessions, 1).teleport(Vector3.ZERO)
	await _wait(LATER)
	var rules: CaptureRules = _services(sessions[0]).capture.rules
	rules.get("_statuses")[POTATO] = CaptureRules.Status.FREE
	rules.grab(_id(sessions[0]))
	await _wait(2)
	_smell(sessions, 1)
	await _wait(SOON)
	assert_array(_smelling(sessions)).is_equal([false, false])
	assert_int(_started).is_equal(0)


func test_a_grab_cancels_it_and_so_does_the_end_of_the_match() -> void:
	var sessions: Array[Node] = await _create_pair(GameConfig.CHEF, 1, NEAR)
	_smell(sessions, 1)
	await _wait(SOON)
	EventBus.ingredient_grabbed.emit(_id(sessions[0]), 1)
	assert_array(_smelling(sessions)).is_equal([false, false])
	assert_float(_services(sessions[1]).smell.cooldown_left).is_equal(0.0)
	await _wait(SOON)
	_smell(sessions, 1)
	await _wait(SOON)
	assert_array(_smelling(sessions)).is_equal([true, true])
	var chef: Chef = _body(sessions, 1)
	for session: Node in sessions:
		_services(session).smell.finish()
	assert_bool(chef.smell.is_active).is_false()


## Who is out does not smell. Who marinates does.
func test_it_finds_who_marinates_and_not_who_is_out() -> void:
	const CASES: Dictionary[CaptureRules.Status, int] = {
		CaptureRules.Status.MARINATING: 1,
		CaptureRules.Status.ELIMINATED: 0,
		CaptureRules.Status.ESCAPED: 0,
	}
	for status: CaptureRules.Status in CASES:
		_revealed.clear()
		var sessions: Array[Node] = await _create_pair(GameConfig.CHEF, 1, NEAR)
		var statuses: Dictionary = _services(sessions[0]).capture.rules.get("_statuses")
		statuses[POTATO] = CaptureRules.Status.FREE
		statuses[_id(sessions[0])] = status
		if status == CaptureRules.Status.MARINATING:
			_services(sessions[0]).capture.rules.get("_remaining")[_id(sessions[0])] = 60.0
		_smell(sessions, 1)
		await _wait(SOON)
		await _finish_smelling(sessions)
		assert_array(_revealed[0]).has_size(CASES[status])
		await _close(sessions)


func test_wrong_positions_are_ignored() -> void:
	var sessions: Array[Node] = await _create_pair(GameConfig.CHEF, 1, NEAR)
	var link: SmellLink = _services(sessions[1]).smell
	link.notify_smell_revealed([1], [])
	link.notify_smell_revealed([1], [Vector3(NAN, 0.0, 0.0)])
	link.notify_smell_revealed([1, 2, 3], [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	assert_array(_revealed).is_empty()
	assert_float(link.cooldown_left).is_equal(0.0)


func _keys(sessions: Array[Node], user: int) -> PlayerIntent:
	return (_body(sessions, user).input as FixedInput).keys


## Where that machine shows the silhouettes of that chef.
func _silhouettes(sessions: Array[Node], machine: int, chef: int) -> Array[Vector3]:
	var places: Array[Vector3] = []
	var body: Chef = _bodies[sessions[machine]][_id(sessions[chef])]
	for shape: Node3D in body.silhouettes.get_children():
		places.append(shape.global_position)
	return places
