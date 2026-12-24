class_name TestNetSession
extends SessionTestSuite
## Create, join and leave.


func test_five_players_see_each_other() -> void:
	var sessions: Array[Node] = await _create_sessions(5)
	for session: Node in sessions:
		assert_array(_players(session)).has_size(5)
		assert_array(_players(session)).contains_exactly_in_any_order(_players(sessions[0]))


func test_a_sixth_player_is_rejected_with_the_reason() -> void:
	var sessions: Array[Node] = await _create_sessions(5)
	var sixth: Node = _create_session()
	sixth.call("join", LocalTransport.new(_port))
	assert_bool(await _until(func() -> bool: return _reasons[sixth] != &"")).is_true()
	assert_str(_reasons[sixth]).is_equal(JoinRules.SESSION_FULL)
	assert_array(_players(sessions[0])).has_size(5)


func test_who_leaves_makes_room_for_another() -> void:
	var sessions: Array[Node] = await _create_sessions(5)
	sessions[2].call("leave")
	assert_bool(await _all_see(4, [sessions[0], sessions[1], sessions[3], sessions[4]])).is_true()
	var another: Node = _create_session()
	another.call("join", LocalTransport.new(_port))
	assert_bool(await _all_see(5, [sessions[0], sessions[1], another])).is_true()


## The new host has sent no corrections yet.
func test_a_new_session_forgets_the_corrections_of_the_last_one() -> void:
	var session: Node = _create_session()
	var movement: MovementLink = session.get("movement")
	movement.notify_corrected(3, Vector3.ZERO)
	session.call("host", LocalTransport.new(_port))
	assert_int(movement.get("_corrections")).is_equal(0)


func test_two_players_can_leave_at_once() -> void:
	var sessions: Array[Node] = await _create_sessions(5)
	sessions[1].call("leave")
	sessions[2].call("leave")
	assert_bool(await _all_see(3, [sessions[0], sessions[3], sessions[4]])).is_true()


func test_one_can_enter_while_others_leave() -> void:
	var sessions: Array[Node] = await _create_sessions(4)
	var another: Node = _create_session()
	another.call("join", LocalTransport.new(_port))
	# Its request to join reaches the host at the same time as the departures.
	another.multiplayer.connected_to_server.connect(sessions[1].call.bind("leave"))
	another.multiplayer.connected_to_server.connect(sessions[2].call.bind("leave"))
	assert_bool(await _until(func() -> bool: return not _players(another).is_empty())).is_true()
	assert_bool(await _all_see(3, [sessions[0], sessions[3], another])).is_true()


func test_the_place_is_free_as_soon_as_the_host_knows_that_somebody_left() -> void:
	# Another player can ask to join in the same frame, before anybody is told.
	var sessions: Array[Node] = await _create_sessions(5)
	var counts: Array[int] = []
	sessions[0].multiplayer.peer_disconnected.connect(
		func(_id: int) -> void: counts.append(_players(sessions[0]).size())
	)
	sessions[2].call("leave")
	assert_bool(await _until(func() -> bool: return not counts.is_empty())).is_true()
	assert_int(counts[0]).is_equal(4)
	assert_bool(await _all_see(4, [sessions[0], sessions[1], sessions[3], sessions[4]])).is_true()


func test_everybody_leaves_when_the_host_leaves() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	sessions[0].call("leave")
	for session: Node in [sessions[1], sessions[2]]:
		assert_bool(await _until(func() -> bool: return _reasons[session] != &"")).is_true()
		assert_str(_reasons[session]).is_equal(SessionLink.HOST_LEFT)
		assert_array(_players(session)).is_empty()


func test_asking_to_join_twice_changes_nothing() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	var expected: PackedInt32Array = _players(sessions[0])
	var joined: Array[int] = []
	sessions[0].get_node("Link").connect("player_joined", joined.append)
	sessions[1].get_node("Link").rpc_id(SessionLink.HOST_ID, "request_join", "", "")
	await get_tree().create_timer(TIMEOUT).timeout
	assert_array(_players(sessions[0])).is_equal(expected)
	assert_array(joined).is_empty()


func test_nobody_is_announced_after_leaving_at_the_start() -> void:
	var session: Node = _create_session()
	var joined: Array[int] = []
	session.get_node("Link").connect("player_joined", joined.append)
	session.connect("session_started", session.call.bind("leave"))
	session.call("host", LocalTransport.new(_port))
	assert_array(joined).is_empty()
	assert_array(_players(session)).is_empty()


func test_a_transport_that_is_not_available_does_not_start() -> void:
	var session: Node = _create_session()
	assert_int(session.call("host", SessionTransport.new())).is_equal(ERR_UNAVAILABLE)
	assert_bool(session.call("is_active")).is_false()


func test_the_session_can_start_again() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	sessions[1].call("leave")
	assert_bool(await _all_see(1, [sessions[0]])).is_true()
	sessions[1].call("join", LocalTransport.new(_port))
	assert_bool(await _all_see(2, sessions)).is_true()


func test_a_second_session_at_the_same_time_is_refused() -> void:
	var sessions: Array[Node] = await _create_sessions(1)
	var error: int = sessions[0].call("host", LocalTransport.new(_port + 1))
	assert_int(error).is_equal(ERR_ALREADY_IN_USE)
