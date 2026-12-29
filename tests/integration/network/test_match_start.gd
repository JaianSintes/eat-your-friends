class_name TestMatchStart
extends SessionTestSuite
## The match starts when everybody has loaded it, over a real connection.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")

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


## tools/instances.py --tasks needs always the same draw, in every machine.
func test_the_seed_of_the_command_line_is_the_one_of_everybody() -> void:
	var seeds: Array[int] = []
	var host: Node = _create_session()
	var options: PackedStringArray = ["--local=host", "--local-seed=105", "--local-port=%d" % _port]
	host.call("launch", PackedStringArray(), options)
	var client: Node = _create_session()
	assert_int(client.call("join", LocalTransport.new(_port))).is_equal(OK)
	assert_bool(await _all_see(2, [host, client])).is_true()
	for session: Node in [host, client]:
		var link: MatchLink = session.get("_match")
		link.started.connect(
			func(_who: Dictionary[int, StringName], number: int) -> void: seeds.append(number)
		)
	host.call("start_match")
	assert_bool(await _until(func() -> bool: return seeds.size() == 2)).is_true()
	assert_array(seeds).is_equal([105, 105])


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


## The host has the last word, whatever each machine had chosen.
func test_everybody_uses_the_size_of_the_host() -> void:
	var sizes: Array[int] = []
	for wanted: int in [50, 75]:
		var sessions: Array[Node] = await _create_sessions(2)
		for session: Node in sessions:
			(session.get_node("Match") as MatchLink).started.connect(
				func(_characters: Dictionary[int, StringName], _seed: int) -> void:
					sizes.append(GameConfig.ingredient_size.percent)
					# One process has both machines: the next one has to put it again.
					GameConfig.use_ingredient_size(65)
			)
		GameConfig.debug_ingredient_size = wanted
		sessions[0].call("start_match")
		assert_bool(await _until(func() -> bool: return sizes.size() == 2)).is_true()
		assert_array(sizes).is_equal([wanted, wanted])
		sizes.clear()
		sessions[0].call("leave")


func test_a_start_with_wrong_characters_is_ignored() -> void:
	var session: Node = (await _create_sessions(1))[0]
	var link: MatchLink = session.get_node("Match")
	var starts: Array[Array] = []
	link.started.connect(
		func(characters: Dictionary[int, StringName], random_seed: int) -> void:
			starts.append([characters, random_seed])
	)
	link.notify_match_started([1, 2], [&"chef"], 5, 65)
	link.notify_match_started([1, 2], [&"chef", &"banana"], 5, 65)
	link.notify_match_started([1, 2], [&"chef", &"potato"], 5, 66)
	assert_array(starts).is_empty()
	link.notify_match_started([1, 2], [&"chef", &"potato"], 5, 65)
	assert_array(starts).is_equal([[{1: &"chef", 2: &"potato"}, 5]])


## The scene of who loads later must not put it in the kitchen.
func test_who_leaves_while_the_others_load_is_not_in_the_cast() -> void:
	var sessions: Array[Node] = await _start_match(3)
	var gone_id: int = sessions[2].multiplayer.get_unique_id()
	var others: Array[Node] = [sessions[0], sessions[1]]
	for session: Node in others:
		assert_bool(_cast(session).has(gone_id)).is_true()
	# Changing what it returns changes nothing in the session.
	_cast(sessions[0]).clear()
	sessions[2].call("leave")
	assert_bool(await _all_see(2, others)).is_true()
	for session: Node in others:
		assert_int(_cast(session).size()).is_equal(2)
		assert_bool(_cast(session).has(gone_id)).is_false()


func test_nobody_has_a_role_out_of_the_match() -> void:
	var session: Node = (await _create_sessions(1))[0]
	var player_id: int = _players(session)[0]
	assert_str(session.call("character_of", player_id)).is_empty()
	await _begin([session])
	assert_str(session.call("character_of", player_id)).is_not_empty()
	session.call("leave")
	assert_str(session.call("character_of", player_id)).is_empty()


## The client is already pressing the keys while the host loads.
func test_a_host_that_loads_later_corrects_nothing() -> void:
	const STEPS_OF_DELAY: int = 90
	const STEPS_AFTER: int = 60
	var sessions: Array[Node] = await _start_match(2)
	var client_id: int = sessions[1].multiplayer.get_unique_id()
	_add_floor()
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


func _cast(session: Node) -> Dictionary[int, StringName]:
	return session.call("cast")


func _link(session: Node) -> MovementLink:
	return session.get("movement")


func _report(session: Node) -> void:
	session.call("report_loaded")


func _all_are_ready(sessions: Array[Node]) -> bool:
	return await _until(func() -> bool: return _ready_sessions.size() == sessions.size())
