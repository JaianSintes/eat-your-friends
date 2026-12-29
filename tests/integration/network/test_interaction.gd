class_name TestInteraction
extends SessionTestSuite
## Using the objects of the level between a host and its clients, over a real connection.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
## In front of the eyes of an ingredient.
const PLACE: Vector3 = Vector3(0.0, 0.55, -1.5)
const POINT: Vector3 = Vector3(0.0, 0.55, -1.25)
const HOLD: float = 0.3
## Of the requests, in seconds: more than between two quick presses.
const DELAY: float = 0.2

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
	assert_bool(_bodies[_id(sessions[1])].interactor.is_using).is_true()
	assert_array(_uses).is_empty()
	assert_bool(await _until(func() -> bool: return _uses.size() == 3)).is_true()
	assert_bool(await _until(func() -> bool: return _all_have_users(0))).is_true()
	assert_bool(_bodies[_id(sessions[1])].interactor.is_using).is_false()


func test_letting_go_before_the_end_uses_nothing() -> void:
	var sessions: Array[Node] = await _create_match(2, HOLD)
	for _attempt: int in 3:
		_press(sessions[1])
		assert_bool(await _until(func() -> bool: return _all_have_users(1))).is_true()
		await get_tree().create_timer(HOLD * 0.5).timeout
		_service(sessions[1]).release()
		assert_bool(await _until(func() -> bool: return _all_have_users(0))).is_true()
	assert_array(_uses).is_empty()


## The answers to the first press arrive during the second one.
func test_letting_go_after_two_quick_presses_uses_nothing_with_delay() -> void:
	var sessions: Array[Node] = await _create_match(2, 1.0)
	var keys: FixedInput = _create_delayed_player(sessions[1])
	var interactor: Interactor = (keys.get_parent() as PlayerBase).interactor
	await _steps(3)
	for is_pressed: bool in [true, false, true]:
		keys.keys.wants_interact = is_pressed
		await get_tree().create_timer(DELAY * 0.25).timeout
	await get_tree().create_timer(DELAY * 2.0).timeout
	assert_float(interactor.progress()).is_greater(0.0)
	keys.keys.wants_interact = false
	assert_bool(await _until(func() -> bool: return _all_have_users(0))).is_true()
	# What was left of the hold, if somebody still counted it.
	await get_tree().create_timer(0.9).timeout
	assert_array(_uses).is_empty()


func test_an_empty_or_repeated_id_is_found() -> void:
	var level: Node3D = auto_free(Node3D.new())
	var ids: Array[StringName] = [&"bell", &"lever", &"bell", &""]
	for id: StringName in ids:
		var object: Interactable = _create_object(0.0)
		object.id = id
		level.add_child(object)
	var wrong: Array[Interactable] = InteractionRules.find_wrong_ids(level)
	assert_array(wrong).contains_exactly([level.get_child(2), level.get_child(3)])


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


func test_who_is_no_longer_allowed_stops() -> void:
	var sessions: Array[Node] = await _create_match(2, HOLD * 100.0)
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _all_have_users(1))).is_true()
	_objects[sessions[0]].can_use = func(_player_id: int) -> bool: return false
	assert_bool(await _until(func() -> bool: return _all_have_users(0))).is_true()


func test_the_host_ignores_what_cannot_be() -> void:
	var sessions: Array[Node] = await _create_match(2)
	var client: InteractionLink = _service(sessions[1])
	var body: PlayerBase = _bodies[_id(sessions[1])]
	var host_id: int = SessionLink.HOST_ID
	# It does not exist, the point is not on it, and the point is not a number.
	client.request_interact.rpc_id(host_id, &"nothing", POINT, 1)
	client.request_interact.rpc_id(host_id, &"bell", POINT + Vector3.UP, 1)
	client.request_interact.rpc_id(host_id, &"bell", Vector3(NAN, 0.0, 0.0), 1)
	await _wait_for_the_host(sessions)
	# Too far.
	body.position.z = 5.0
	_press(sessions[1])
	await _wait_for_the_host(sessions)
	body.position.z = 0.0
	# Through a wall.
	var wall: LevelBlock = LevelBlock.new()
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
	# Before everybody has loaded.
	body.can_move = false
	_press(sessions[1])
	await _wait_for_the_host(sessions)
	body.can_move = true
	# Without a character in the match.
	_bodies.erase(_id(sessions[1]))
	_press(sessions[1])
	await _wait_for_the_host(sessions)
	assert_array(_uses).is_empty()
	_bodies[_id(sessions[1])] = body
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _uses.size() == 2)).is_true()


func test_who_is_captured_stops_using_the_objects() -> void:
	var sessions: Array[Node] = await _create_match(2, HOLD * 100.0)
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _all_have_users(1))).is_true()
	_bodies[_id(sessions[1])].captivity.be_placed(Vector3.ZERO)
	assert_bool(await _until(func() -> bool: return _all_have_users(0))).is_true()


func test_the_chef_cannot_use_the_objects() -> void:
	var sessions: Array[Node] = await _create_match(2)
	var chef: PlayerBase = CHEF.instantiate()
	sessions[0].add_child(chef)
	chef.player_id = _id(sessions[1])
	var ingredient: PlayerBase = _bodies[chef.player_id]
	_bodies[chef.player_id] = chef
	await _steps(2)
	_press(sessions[1])
	await _wait_for_the_host(sessions)
	assert_array(_uses).is_empty()
	_bodies[chef.player_id] = ingredient
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _uses.size() == 2)).is_true()


func test_out_of_the_match_nothing_can_be_used() -> void:
	var sessions: Array[Node] = await _create_match(2, HOLD * 100.0)
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _all_have_users(1))).is_true()
	for session: Node in sessions:
		_service(session).finish()
	assert_bool(_bodies[_id(sessions[1])].interactor.is_using).is_false()
	_press(sessions[1])
	await _wait_for_the_host(sessions)
	assert_bool(_all_have_users(0)).is_true()
	assert_array(_uses).is_empty()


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
		body.sync.set("_body", body)
		body.player_id = _id(session)
		_bodies[_id(session)] = body
	await _steps(2)
	return sessions


## A real player of that client. Its requests take DELAY to leave, in the same order.
func _create_delayed_player(session: Node) -> FixedInput:
	var ground: LevelBlock = auto_free(LevelBlock.new())
	ground.size = Vector3(20.0, 1.0, 20.0)
	ground.position.y = -1.0
	add_child(ground)
	# All the sessions share the space: its own bell is the first one that it sees.
	_objects[session].position.z += 0.02
	var player: PlayerBase = auto_free(PLAYER.instantiate())
	var keys: FixedInput = FixedInput.new()
	player.add_child(keys)
	add_child(player)
	var movement: MovementLink = auto_free(MovementLink.new())
	add_child(movement)
	player.start(_id(session), movement, keys)
	var service: InteractionLink = _service(session)
	player.interactor.pressed.connect(
		func(object: Interactable, point: Vector3, press: int) -> void:
			await get_tree().create_timer(DELAY).timeout
			service.press(object, point, press)
	)
	player.interactor.released.connect(
		func() -> void:
			await get_tree().create_timer(DELAY).timeout
			service.release()
	)
	return keys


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
	_service(session).press(_objects[session], POINT, 1)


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
