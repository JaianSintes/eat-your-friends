class_name TestMatchStart
extends SessionTestSuite
## The match starts when everybody has loaded it, over a real connection.

var _ready_sessions: Array[Node] = []


func before_test() -> void:
	super()
	_ready_sessions.clear()


func after_test() -> void:
	super()
	GameConfig.debug_ingredient_size = 0
	GameConfig.use_ingredient_size(GameConfig.balance.ingredient_size)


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


func test_everybody_knows_the_same_roles_before_loading() -> void:
	var events: Array[Array] = []
	var note: Callable = func(id: int, role: StringName, ingredient: StringName) -> void:
		events.append([id, role, ingredient])
	EventBus.role_assigned.connect(note)
	var sessions: Array[Node] = await _start_match(3)
	EventBus.role_assigned.disconnect(note)
	var chefs: int = 0
	for player_id: int in _players(sessions[0]):
		var character: StringName = sessions[0].call("character_of", player_id)
		var is_chef: bool = character == GameConfig.CHEF
		chefs += int(is_chef)
		for session: Node in sessions:
			assert_str(session.call("character_of", player_id)).is_equal(character)
		var expected: Array = (
			[player_id, &"chef", &""] if is_chef else [player_id, &"ingredient", character]
		)
		# This process has the three machines, and each one tells its own bus.
		assert_int(events.count(expected)).is_equal(sessions.size())
	assert_int(chefs).is_equal(1)
	assert_array(events).has_size(9)


## With the same number, every machine puts the tasks in the same places.
func test_everybody_draws_the_tasks_with_the_number_of_the_host() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	var heard: Array[int] = []
	for session: Node in sessions:
		(session.get_node("Match") as MatchLink).started.connect(
			func(_characters: Dictionary[int, StringName], random_seed: int) -> void:
				heard.append(random_seed)
		)
	await _begin(sessions)
	assert_array(heard).is_equal([heard[0], heard[0], heard[0]])
	for session: Node in sessions:
		var services: MatchServices = session.get("services")
		var own_seed: int = services.tasks.get("_seed")
		assert_int(own_seed).is_equal(heard[0])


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
