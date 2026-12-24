class_name TestLobbyChoicesLink
extends SessionTestSuite
## What the players choose in the lobby, over a real connection: everybody sees the same.


func test_everybody_sees_what_each_one_chooses() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	_choices(sessions[0]).choose_ingredient(&"carrot")
	_choices(sessions[1]).choose_ingredient(&"steak")
	_choices(sessions[1]).want_chef(true)
	_choices(sessions[2]).set_ready(true)
	assert_bool(await _all_match(sessions, _state([&"carrot", &"steak", &""], 1, [2]))).is_true()


## As the host sees it, that is not always who pressed before.
func test_two_that_want_the_same_one() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	_choices(sessions[1]).choose_ingredient(&"steak")
	assert_bool(await _all_match(sessions, _state([&"", &"steak", &""]))).is_true()
	_choices(sessions[2]).choose_ingredient(&"steak")
	_choices(sessions[2]).set_ready(true)
	assert_bool(await _all_match(sessions, _state([&"", &"steak", &""], -1, [2]))).is_true()


func test_who_joins_later_sees_it() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	_choices(sessions[1]).choose_ingredient(&"steak")
	_choices(sessions[1]).set_ready(true)
	var late: Node = _create_session()
	late.call("join", LocalTransport.new(_port))
	sessions.append(late)
	assert_bool(await _all_match(sessions, _state([&"", &"steak", &""], -1, [1]))).is_true()


func test_who_leaves_frees_its_ingredient() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	_choices(sessions[1]).choose_ingredient(&"steak")
	assert_bool(await _all_match(sessions, _state([&"", &"steak", &""]))).is_true()
	sessions[1].call("leave")
	assert_int(_choices(sessions[1]).current.owner_of(&"steak")).is_equal(0)
	sessions.remove_at(1)
	assert_bool(await _all_see(2, sessions)).is_true()
	_choices(sessions[1]).choose_ingredient(&"steak")
	assert_bool(await _all_match(sessions, _state([&"", &"steak"]))).is_true()


func test_four_players_start_when_all_are_ready() -> void:
	var sessions: Array[Node] = await _create_sessions(4)
	for index: int in [1, 2]:
		_choices(sessions[index]).set_ready(true)
	assert_bool(await _all_match(sessions, _state([&"", &"", &"", &""], -1, [1, 2]))).is_true()
	assert_bool(sessions[0].call("can_start_match")).is_false()
	_choices(sessions[3]).set_ready(true)
	var is_possible: Callable = func() -> bool: return sessions[0].call("can_start_match")
	assert_bool(await _until(is_possible)).is_true()
	assert_bool(sessions[3].call("can_start_match")).is_false()


## And they play with what they had chosen.
func test_in_a_match_nothing_changes() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	_choices(sessions[0]).want_chef(true)
	_choices(sessions[1]).choose_ingredient(&"steak")
	_choices(sessions[2]).choose_ingredient(&"carrot")
	_choices(sessions[2]).set_ready(true)
	var chosen: Array = _state([&"", &"steak", &"carrot"], 0, [2])
	assert_bool(await _all_match(sessions, chosen)).is_true()
	sessions[0].call("start_match")
	_choices(sessions[1]).choose_ingredient(&"potato")
	_choices(sessions[1]).want_chef(true)
	_choices(sessions[1]).set_ready(true)
	await get_tree().create_timer(TIMEOUT * 0.4).timeout
	assert_array(_seen(sessions[0], sessions)).is_equal(chosen)
	var cast: Dictionary[int, StringName] = sessions[2].call("cast")
	assert_array(cast.values()).is_equal([GameConfig.CHEF, &"steak", &"carrot"])


## Nobody can say what another one has.
func test_only_the_host_says_it() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	var client_id: int = sessions[1].multiplayer.get_unique_id()
	_choices(sessions[0]).request_chef.rpc_id(client_id, true)
	await get_tree().create_timer(TIMEOUT * 0.4).timeout
	var ids: PackedInt32Array = _players(sessions[1])
	var nothing: Array[StringName] = [&""]
	var values: Array[bool] = [true, true]
	_choices(sessions[1]).notify_choices(ids, nothing, values, values)
	assert_array(_seen(sessions[1], sessions)).is_equal(_state([&"", &""]))


func _choices(session: Node) -> LobbyLink:
	return session.get("choices")


## In the order of the sessions: the ingredients, who wants to be the chef and who is ready.
func _state(ingredients: Array[StringName], chef: int = -1, are_ready: Array[int] = []) -> Array:
	var state: Array = []
	for index: int in ingredients.size():
		state.append([ingredients[index], index == chef, index == 0 or index in are_ready])
	return state


func _seen(session: Node, sessions: Array[Node]) -> Array:
	var state: Array = []
	var current: LobbyChoices = _choices(session).current
	for other: Node in sessions:
		var id: int = other.multiplayer.get_unique_id()
		state.append([current.ingredient_of(id), current.wants_chef(id), current.is_ready(id)])
	return state


func _all_match(sessions: Array[Node], state: Array) -> bool:
	return await _until(
		func() -> bool:
			return sessions.all(
				func(session: Node) -> bool: return _seen(session, sessions) == state
			)
	)
