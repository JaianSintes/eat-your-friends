class_name TestCaptureLink
extends SessionTestSuite
## The chef catches the ingredients over a real connection.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")

## Events heard by all the machines of this process.
var _grabs: Array[Array] = []
var _eliminations: Array[Array] = []
var _bodies: Dictionary[int, PlayerBase] = {}
var _now: float = 0.0


func before_test() -> void:
	super()
	_grabs.clear()
	_eliminations.clear()
	_bodies.clear()
	_now = 0.0
	EventBus.ingredient_grabbed.connect(_note_grab)
	EventBus.ingredient_eliminated.connect(_note_elimination)


func after_test() -> void:
	EventBus.ingredient_grabbed.disconnect(_note_grab)
	EventBus.ingredient_eliminated.disconnect(_note_elimination)
	super()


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
	var rules: CaptureRules = _service(sessions[0]).get("_rules")
	rules.place()
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _grabs.size() == 6)).is_true()
	assert_int(_grabs[-1][0]).is_equal(SessionLink.HOST_ID)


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
	var rules: CaptureRules = _service(sessions[0]).get("_rules")
	rules.place()
	rules.rescue(target_id, SessionLink.HOST_ID)
	_grabs.clear()
	_ask(sessions[1], target_id)
	assert_bool(await _until(func() -> bool: return _eliminations.size() == 3)).is_true()
	assert_array(_grabs).contains_exactly_in_any_order(_three_times([target_id, 2]))
	assert_array(_eliminations).contains_exactly_in_any_order(
		_three_times([target_id, CaptureRules.CAPTURES])
	)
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
	_ask(sessions[1], SessionLink.HOST_ID)
	assert_bool(await _until(func() -> bool: return _grabs.size() == 5)).is_true()


## The host and two clients. The chef looks at the last of the others, and the first one is a
## bit to its side.
func _create_match(chef_index: int) -> Array[Node]:
	var sessions: Array[Node] = await _create_sessions(3)
	var cast: Dictionary[int, StringName] = {}
	var places: Array[Vector3] = [Vector3(0.0, 0.0, -1.0), Vector3(0.7, 0.0, -1.0)]
	for index: int in [2, 1, 0]:
		var id: int = _id(sessions[index])
		var is_chef: bool = index == chef_index
		var body: PlayerBase = (CHEF if is_chef else PLAYER).instantiate()
		cast[id] = GameConfig.CHEF if is_chef else (&"potato" if index == 2 else &"carrot")
		sessions[0].add_child(body)
		body.set_process(false)
		# Without a link: here only its place matters.
		body.sync.set("_body", body)
		body.player_id = id
		if is_chef:
			body.input = FixedInput.new()
			body.add_child(body.input)
		else:
			body.position = places.pop_front()
		_bodies[id] = body
	for session: Node in sessions:
		var find_player: Callable = func(id: int) -> PlayerBase: return _bodies.get(id)
		_service(session).begin(find_player, cast)
		_service(session).clock = func() -> float: return _now
	for _step: int in 2:
		await get_tree().physics_frame
	return sessions


## The key: that machine chooses the target.
func _press(session: Node) -> void:
	_service(session).press(_bodies[_id(session)] as Chef)


## A request with any target, as a modified client could send.
func _ask(session: Node, target_id: int) -> void:
	_service(session).request_grab.rpc_id(SessionLink.HOST_ID, target_id, 0.0)


## Enough for a message to arrive and its answer to come back.
func _wait_for_the_host() -> void:
	for _step: int in 6:
		await get_tree().physics_frame


func _three_times(event: Array) -> Array:
	return [event, event, event]


func _service(session: Node) -> CaptureLink:
	return session.get("capture")


func _id(session: Node) -> int:
	return session.multiplayer.get_unique_id()


func _note_grab(player_id: int, captures: int) -> void:
	_grabs.append([player_id, captures])


func _note_elimination(player_id: int, reason: StringName) -> void:
	_eliminations.append([player_id, reason])
