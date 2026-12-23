class_name TestInteraction
extends SessionTestSuite
## Using the objects of the level between a host and its clients, over a real connection.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const PLACE: Vector3 = Vector3(0.0, 0.85, -1.5)
const POINT: Vector3 = Vector3(0.0, 0.85, -1.25)
const HOLD: float = 0.3

## Uses heard in each session, as [session, player].
var _uses: Array[Array] = []
var _objects: Dictionary[Node, Interactable] = {}
var _bodies: Dictionary[int, PlayerBase] = {}


func before_test() -> void:
	super()
	_uses.clear()
	_objects.clear()
	_bodies.clear()


func test_everybody_knows_who_used_it() -> void:
	var sessions: Array[Node] = await _create_match(3)
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _uses.size() == 3)).is_true()
	for session: Node in sessions:
		assert_array(_uses).contains([[session, _id(sessions[1])]])


func test_the_host_uses_them_too() -> void:
	var sessions: Array[Node] = await _create_match(2)
	_press(sessions[0])
	assert_bool(await _until(func() -> bool: return _uses.size() == 2)).is_true()
	assert_array(_uses[0]).is_equal([sessions[0], SessionLink.HOST_ID])


func test_holding_takes_its_time_and_everybody_sees_who_does_it() -> void:
	var sessions: Array[Node] = await _create_match(3, HOLD)
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _all_have_users(1))).is_true()
	assert_array(_uses).is_empty()
	assert_bool(await _until(func() -> bool: return _uses.size() == 3)).is_true()
	assert_bool(await _until(func() -> bool: return _all_have_users(0))).is_true()


func test_letting_go_before_the_end_uses_nothing() -> void:
	var sessions: Array[Node] = await _create_match(2, HOLD)
	for _attempt: int in 3:
		_press(sessions[1])
		assert_bool(await _until(func() -> bool: return _all_have_users(1))).is_true()
		await get_tree().create_timer(HOLD * 0.5).timeout
		_service(sessions[1]).release()
		assert_bool(await _until(func() -> bool: return _all_have_users(0))).is_true()
	assert_array(_uses).is_empty()


func test_only_one_can_hold_it() -> void:
	var sessions: Array[Node] = await _create_match(3, HOLD)
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _all_have_users(1))).is_true()
	_press(sessions[2])
	assert_bool(await _until(func() -> bool: return _uses.size() == 3)).is_true()
	await get_tree().create_timer(HOLD).timeout
	assert_int(_uses.size()).is_equal(3)
	assert_array(_uses).not_contains([[sessions[0], _id(sessions[2])]])


func test_who_leaves_while_holding_frees_it() -> void:
	var sessions: Array[Node] = await _create_match(3, HOLD * 100.0)
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _all_have_users(1))).is_true()
	sessions[1].call("leave")
	_objects.erase(sessions[1])
	assert_bool(await _until(func() -> bool: return _all_have_users(0))).is_true()
	_press(sessions[2])
	assert_bool(await _until(func() -> bool: return _all_have_users(1))).is_true()


func test_who_goes_away_while_holding_stops() -> void:
	var sessions: Array[Node] = await _create_match(2, HOLD * 100.0)
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _all_have_users(1))).is_true()
	_bodies[_id(sessions[1])].position.z = 10.0
	assert_bool(await _until(func() -> bool: return _all_have_users(0))).is_true()


func test_the_host_ignores_what_cannot_be() -> void:
	var sessions: Array[Node] = await _create_match(2)
	var client: InteractionLink = _service(sessions[1])
	var body: PlayerBase = _bodies[_id(sessions[1])]
	var host_id: int = SessionLink.HOST_ID
	# It does not exist, the point is not on it, and the point is not a number.
	client.request_interact.rpc_id(host_id, &"nothing", POINT)
	client.request_interact.rpc_id(host_id, &"bell", POINT + Vector3.UP)
	client.request_interact.rpc_id(host_id, &"bell", Vector3(NAN, 0.0, 0.0))
	await _wait_for_the_host(sessions)
	# Too far.
	body.position.z = 5.0
	_press(sessions[1])
	await _wait_for_the_host(sessions)
	body.position.z = 0.0
	# Through a wall.
	var wall: GreyBlock = GreyBlock.new()
	wall.size = Vector3(2.0, 2.0, 0.1)
	wall.position.z = -0.8
	add_child(wall)
	await _wait_for_the_host(sessions)
	_press(sessions[1])
	await _wait_for_the_host(sessions)
	wall.free()
	# Not allowed for that player.
	_objects[sessions[0]].can_use = func(_player_id: int) -> bool: return false
	_press(sessions[1])
	await _wait_for_the_host(sessions)
	_objects[sessions[0]].can_use = func(_player_id: int) -> bool: return true
	# Without a character in the match.
	_bodies.erase(_id(sessions[1]))
	_press(sessions[1])
	await _wait_for_the_host(sessions)
	assert_array(_uses).is_empty()
	_bodies[_id(sessions[1])] = body
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _uses.size() == 2)).is_true()


func test_out_of_the_match_nothing_can_be_used() -> void:
	var sessions: Array[Node] = await _create_match(2)
	_service(sessions[0]).finish()
	_press(sessions[1])
	await _wait_for_the_host(sessions)
	assert_array(_uses).is_empty()


## What a player runs while the host sees it late is not punished, and not more than that.
func test_the_margin_is_what_a_player_runs_in_the_delay() -> void:
	var sessions: Array[Node] = await _create_match(2)
	var reach: float = GameConfig.balance.interact_ray_length
	assert_float(InteractionRules.highest_distance(_bodies[_id(sessions[1])])).is_between(
		reach + 0.5, reach + 1.0
	)


## Each session has its own bell. The host also has the characters.
func _create_match(count: int, hold_time: float = 0.0) -> Array[Node]:
	var sessions: Array[Node] = await _create_sessions(count)
	for session: Node in sessions:
		var level: Node3D = Node3D.new()
		session.add_child(level)
		var object: Interactable = _create_object(hold_time)
		level.add_child(object)
		object.used.connect(func(player_id: int) -> void: _uses.append([session, player_id]))
		_objects[session] = object
		_service(session).begin(level, func(id: int) -> PlayerBase: return _bodies.get(id))
		var body: PlayerBase = PLAYER.instantiate()
		sessions[0].add_child(body)
		body.set_process(false)
		body.player_id = _id(session)
		_bodies[_id(session)] = body
	await _steps(2)
	return sessions


func _create_object(hold_time: float) -> Interactable:
	var object: Interactable = Interactable.new()
	var collision: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3.ONE * 0.5
	collision.shape = box
	object.add_child(collision)
	object.id = &"bell"
	object.hold_time = hold_time
	object.position = PLACE
	return object


func _press(session: Node) -> void:
	_service(session).press(_objects[session], POINT)


## Enough for a message to arrive and its answer to come back.
func _wait_for_the_host(_sessions: Array[Node]) -> void:
	await _steps(6)


func _steps(count: int) -> void:
	for _step: int in count:
		await get_tree().physics_frame


func _all_have_users(count: int) -> bool:
	return _objects.values().all(
		func(object: Interactable) -> bool: return object.users.size() == count
	)


func _service(session: Node) -> InteractionLink:
	return session.get("interaction")


func _id(session: Node) -> int:
	return session.multiplayer.get_unique_id()
