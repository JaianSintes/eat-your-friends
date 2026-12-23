class_name TestMatchStart
extends SessionTestSuite
## The match starts when everybody has loaded it, over a real connection.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")

var _ready_sessions: Array[Node] = []


func before_test() -> void:
	super()
	_ready_sessions.clear()


func test_nobody_starts_until_the_last_one_has_loaded() -> void:
	var sessions: Array[Node] = await _start_match(3)
	_report(sessions[1])
	_report(sessions[0])
	await get_tree().create_timer(TIMEOUT * 0.4).timeout
	assert_array(_ready_sessions).is_empty()
	_report(sessions[2])
	assert_bool(await _all_are_ready(sessions)).is_true()


func test_who_takes_too_long_counts_as_disconnected() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	sessions[0].set("load_timeout", TIMEOUT)
	await _begin(sessions)
	_report(sessions[0])
	_report(sessions[1])
	assert_bool(await _all_are_ready([sessions[0], sessions[1]])).is_true()
	assert_bool(await _all_see(2, [sessions[0], sessions[1]])).is_true()
	assert_bool(await _until(func() -> bool: return _reasons[sessions[2]] != &"")).is_true()
	assert_array(_ready_sessions).not_contains([sessions[2]])


func test_the_others_start_if_the_last_one_leaves() -> void:
	var sessions: Array[Node] = await _start_match(3)
	_report(sessions[0])
	_report(sessions[1])
	sessions[2].call("leave")
	assert_bool(await _all_are_ready([sessions[0], sessions[1]])).is_true()


func test_loading_twice_does_not_replace_somebody_else() -> void:
	var sessions: Array[Node] = await _start_match(3)
	_report(sessions[0])
	_report(sessions[1])
	_report(sessions[1])
	await get_tree().create_timer(TIMEOUT * 0.4).timeout
	assert_array(_ready_sessions).is_empty()


## The client is already pressing the keys while the host loads.
func test_a_host_that_loads_later_corrects_nothing() -> void:
	const STEPS_OF_DELAY: int = 90
	const STEPS_AFTER: int = 60
	var sessions: Array[Node] = await _start_match(2)
	var client_id: int = sessions[1].multiplayer.get_unique_id()
	var ground: GreyBlock = auto_free(GreyBlock.new())
	ground.size = Vector3(100.0, 1.0, 100.0)
	ground.position.y = -1.0
	add_child(ground)
	var keys: FixedInput = FixedInput.new()
	keys.keys.direction = Vector2(0.0, 1.0)
	keys.keys.wants_sprint = true
	var player: PlayerBase = PLAYER.instantiate()
	player.add_child(keys)
	player.can_move = false
	sessions[1].add_child(player)
	player.start(client_id, _link(sessions[1]), keys)
	sessions[1].connect("everybody_loaded", func() -> void: player.can_move = true)
	_report(sessions[1])
	await _wait_steps(STEPS_OF_DELAY)
	var copy: PlayerBase = PLAYER.instantiate()
	sessions[0].add_child(copy)
	copy.start(client_id, _link(sessions[0]), null)
	_report(sessions[0])
	assert_bool(await _all_are_ready(sessions)).is_true()
	await _wait_steps(STEPS_AFTER)
	assert_int(copy.sync.corrections).is_equal(0)
	assert_float(copy.global_position.length()).is_greater(1.0)


func _wait_steps(count: int) -> void:
	for _step: int in count:
		await get_tree().physics_frame


func _start_match(count: int) -> Array[Node]:
	var sessions: Array[Node] = await _create_sessions(count)
	await _begin(sessions)
	return sessions


## Everybody knows that it has started, but nobody has loaded it.
func _begin(sessions: Array[Node]) -> void:
	var started: Array[Node] = []
	for session: Node in sessions:
		session.connect("match_started", func() -> void: started.append(session))
		session.connect("everybody_loaded", func() -> void: _ready_sessions.append(session))
	sessions[0].call("start_match")
	assert_bool(await _until(func() -> bool: return started.size() == sessions.size())).is_true()


func _link(session: Node) -> MovementLink:
	return session.get("movement")


func _report(session: Node) -> void:
	session.call("report_loaded")


func _all_are_ready(sessions: Array[Node]) -> bool:
	return await _until(func() -> bool: return _ready_sessions.size() == sessions.size())
