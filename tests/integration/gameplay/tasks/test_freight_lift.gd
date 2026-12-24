class_name TestFreightLift
extends TaskTestSuite
## One player holds the lever and another one works inside (GDD §7.2).

const TASK: StringName = TaskBoard.FREIGHT_LIFT
const LEVER: StringName = &"lift_lever"
const MECHANISM: StringName = &"lift_mechanism"
const LIFT: Vector3 = Vector3(10.0, 0.0, 0.0)
const PLACES: Dictionary[StringName, Array] = {
	TaskDraw.LIFT_LEVER: [Vector3(0.0, 0.0, -1.0)], TaskDraw.LIFT: [LIFT]
}
const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
## In front of the mechanism, next to the hatch, on its line and out.
const WORKING: Vector3 = LIFT + Vector3(0.0, 0.0, 0.3)
const LEAVING: Vector3 = LIFT + Vector3(0.0, 0.0, 0.6)
## Its next message will be inside.
const JUST_IN: Vector3 = LIFT + Vector3(0.0, 0.0, 1.1)
const ON_THE_LINE: Vector3 = LIFT + Vector3(0.0, 0.0, 1.2)
## From outside, a bit into the bars: with the delay, bodies are not exact.
const PUSHING: Vector3 = LIFT + Vector3(0.0, 0.0, 1.3)
const OUTSIDE: Vector3 = LIFT + Vector3(0.0, 0.0, 1.36)


func test_the_hatch_is_open_while_the_lever_is_held() -> void:
	var sessions: Array[Node] = await _create_match(3, PLACES)
	assert_array(_hatches(sessions)).is_equal([false, false, false])
	_press(sessions[1], _object(sessions[1], LEVER))
	await _wait_for_the_host()
	assert_array(_hatches(sessions)).is_equal([true, true, true])
	_release(sessions[1])
	await _wait_for_the_host()
	assert_array(_hatches(sessions)).is_equal([false, false, false])


func test_two_players_complete_it_and_it_stays_open() -> void:
	var sessions: Array[Node] = await _create_match(3, PLACES)
	_shorten(sessions, 0.2)
	_press(sessions[1], _object(sessions[1], LEVER))
	_bodies[_id(sessions[2])].teleport(WORKING)
	await _wait_for_the_host()
	_press(sessions[2], _object(sessions[2], MECHANISM))
	assert_bool(await _until(func() -> bool: return _completed.size() == 3)).is_true()
	for completed: Array in _completed:
		assert_array(completed).is_equal([TASK, [_id(sessions[1]), _id(sessions[2])]])
	_release(sessions[1])
	_bodies[_id(sessions[2])].teleport(Vector3.ZERO)
	await _wait_for_the_host()
	assert_array(_hatches(sessions)).is_equal([true, true, true])
	assert_bool(_object(sessions[1], LEVER).is_available_to(_id(sessions[1]))).is_false()


func test_letting_go_of_the_lever_stops_the_work() -> void:
	var sessions: Array[Node] = await _create_match(3, PLACES)
	_shorten(sessions, 0.4)
	_press(sessions[1], _object(sessions[1], LEVER))
	_bodies[_id(sessions[2])].teleport(WORKING)
	await _wait_for_the_host()
	_press(sessions[2], _object(sessions[2], MECHANISM))
	await _wait_for_the_host()
	assert_array(_object(sessions[0], MECHANISM).users).is_not_empty()
	_release(sessions[1])
	await _wait_for_the_host()
	assert_array(_object(sessions[0], MECHANISM).users).is_empty()
	_press(sessions[2], _object(sessions[2], MECHANISM))
	await get_tree().create_timer(0.6).timeout
	assert_array(_completed).is_empty()


func test_it_only_works_from_inside() -> void:
	var sessions: Array[Node] = await _create_match(2, PLACES)
	var id: int = _id(sessions[1])
	_press(sessions[0], _object(sessions[0], LEVER))
	await _wait_for_the_host()
	_bodies[id].teleport(OUTSIDE)
	assert_bool(_object(sessions[0], MECHANISM).is_available_to(id)).is_false()
	_bodies[id].teleport(WORKING)
	assert_bool(_object(sessions[0], MECHANISM).is_available_to(id)).is_true()
	assert_bool(_object(sessions[0], MECHANISM).is_available_to(99)).is_false()


## The host still shows it in the doorway, but its last message was already almost inside.
func test_who_has_just_gone_in_can_work() -> void:
	var sessions: Array[Node] = await _create_match(2, PLACES)
	var id: int = _id(sessions[1])
	var mechanism: Interactable = _object(sessions[0], MECHANISM)
	_press(sessions[0], _object(sessions[0], LEVER))
	await _wait_for_the_host()
	var body: PlayerBase = _bodies[id]
	body.teleport(PUSHING)
	assert_bool(mechanism.is_available_to(id)).is_false()
	var message: MovementState = MovementState.create(1.0, JUST_IN, Vector2.ZERO, false)
	body.sync.buffer.add(message, 1.0)
	assert_bool(mechanism.is_available_to(id)).is_true()
	body.is_local = true
	assert_bool(mechanism.is_available_to(id)).is_false()


func test_from_inside_there_is_always_a_way_out() -> void:
	var sessions: Array[Node] = await _create_match(2, PLACES)
	var body: PlayerBase = _bodies[_id(sessions[1])]
	# Against the hatch, from outside, nothing happens.
	for step: Array in [
		[OUTSIDE, false],
		[PUSHING, false],
		[WORKING, false],
		[LEAVING, true],
		[ON_THE_LINE, true],
		[OUTSIDE, false],
	]:
		var place: Vector3 = step[0]
		body.teleport(place)
		await _wait_for_the_host()
		assert_array(_hatches(sessions)).override_failure_message(str(step)).is_equal(
			[step[1], step[1]]
		)


## With 150 ms, the host shows the body where it was some messages ago: its own hatch is still
## closed when the one of the client has already opened.
func test_the_host_accepts_who_comes_out_with_the_lever_released() -> void:
	var sessions: Array[Node] = await _create_checked_match()
	var id: int = _id(sessions[1])
	for speed: float in [0.05, 0.1, 0.2]:
		(
			assert_array(await _walk(id, Vector3.BACK * 0.3, Vector3.BACK * 2.0, speed))
			. override_failure_message(str(speed))
			. is_empty()
		)


func test_the_host_accepts_who_goes_in_while_the_lever_is_released() -> void:
	var sessions: Array[Node] = await _create_checked_match()
	var id: int = _id(sessions[1])
	_press(sessions[0], _object(sessions[0], LEVER))
	await _wait_for_the_host()
	_release(sessions[0])
	await _wait_for_the_host()
	assert_array(_hatches(sessions)).is_equal([false, false])
	assert_array(await _walk(id, Vector3.BACK * 1.5, Vector3.BACK * 0.3, 0.1)).is_empty()


func test_the_host_lets_nobody_in_through_the_closed_hatch() -> void:
	var sessions: Array[Node] = await _create_checked_match()
	var id: int = _id(sessions[1])
	assert_array(await _walk(id, Vector3.BACK * 1.5, Vector3.BACK * 0.3, 0.1)).contains(
		[&"inside something solid"]
	)
	# Nor from the side, along the wall.
	var side: Vector3 = Vector3(1.4, 0.0, 1.1)
	assert_array(await _walk(id, side, Vector3.BACK * 1.1, 0.1)).is_not_empty()
	# Nor some time after closing.
	_press(sessions[0], _object(sessions[0], LEVER))
	await _wait_for_the_host()
	_release(sessions[0])
	await get_tree().create_timer(Gate.LATE + 0.2).timeout
	assert_array(await _walk(id, Vector3.BACK * 1.5, Vector3.BACK * 0.3, 0.1)).contains(
		[&"inside something solid"]
	)


func test_the_chef_does_not_open_it_from_outside() -> void:
	var sessions: Array[Node] = await _create_match(2, PLACES)
	var chef: PlayerBase = auto_free(CHEF.instantiate())
	sessions[0].add_child(chef)
	chef.set_physics_process(false)
	var radius: float = chef.data.body_radius
	for depth: float in [0.0, 0.05]:
		chef.teleport(LIFT + Vector3(0.0, 0.0, FreightLift.OUTER_SIDE + radius - depth))
		await _wait_for_the_host()
		assert_array(_hatches(sessions)).is_equal([false, false])


func test_the_fuse_does_not_stay_inside() -> void:
	var places: Dictionary[StringName, Array] = PLACES.duplicate()
	places[TaskDraw.FUSE_ITEM] = [Vector3(1.0, 0.0, -1.0)]
	_add_floor()
	var sessions: Array[Node] = await _create_match(1, places)
	var fuse: Fuse = _object(sessions[0], &"fuse").get_parent()
	for place: Vector3 in [WORKING, OUTSIDE] as Array[Vector3]:
		_tasks(sessions[0]).notify_item_dropped(TaskBoard.FUSE, 1, place)
		fuse._physics_process(GameConfig.balance.item_respawn_delay + 0.1)
		var is_back: bool = fuse.global_position.is_equal_approx(Vector3(1.0, 0.0, -1.0))
		assert_bool(is_back).is_equal(place == WORKING)


## The host checks the movement of the client, as in the game.
func _create_checked_match() -> Array[Node]:
	_add_floor()
	return await _create_match(2, PLACES)


## What the host says of each message of who walks between two places of the lift, with those
## metres between two of them. The body goes some messages behind.
func _walk(player_id: int, from: Vector3, to: Vector3, step: float) -> Array[StringName]:
	const BEHIND: int = 4
	var body: PlayerBase = _bodies[player_id]
	var now: Array[float] = [0.0]
	var places: Array[Vector3] = []
	var problems: Array[StringName] = []
	body.sync.clock = func() -> float: return now[0]
	body.sync.buffer.clear()
	body.teleport(LIFT + from)
	body.sync.start_checking(body.global_position)
	await _wait_for_the_host()
	var way: Vector3 = from
	while not way.is_equal_approx(to):
		way = way.move_toward(to, step)
		now[0] += 1.0 / MovementSync.SENDS_PER_SECOND
		places.append(LIFT + way)
		var state: MovementState = MovementState.create(now[0], places[-1], Vector2.ZERO, false)
		var problem: StringName = body.sync.find_problem(state)
		if not problem.is_empty():
			problems.append(problem)
			break
		body.sync.buffer.add(state, now[0])
		body.global_position = places[maxi(places.size() - BEHIND, 0)]
		await get_tree().physics_frame
		await get_tree().physics_frame
	return problems


func _shorten(sessions: Array[Node], seconds: float) -> void:
	for session: Node in sessions:
		_object(session, MECHANISM).hold_time = seconds


## Whether each machine has it open, for the bodies and not only for the eyes.
func _hatches(sessions: Array[Node]) -> Array[bool]:
	var open: Array[bool] = []
	for session: Node in sessions:
		var lift: FreightLift = _object(session, MECHANISM).get_parent()
		var hatch: StaticBody3D = lift.get_node("Hatch")
		assert_bool(hatch.collision_layer == 0).is_equal(lift.is_open)
		open.append(lift.is_open)
	return open
