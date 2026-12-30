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


func test_everybody_leaves_when_the_host_leaves() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	sessions[0].call("leave")
	for session: Node in [sessions[1], sessions[2]]:
		assert_bool(await _until(func() -> bool: return _reasons[session] != &"")).is_true()
		assert_str(_reasons[session]).is_equal(SessionLink.HOST_LEFT)
		assert_array(_players(session)).is_empty()


func test_the_session_can_start_again() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	sessions[1].call("leave")
	assert_bool(await _all_see(1, [sessions[0]])).is_true()
	sessions[1].call("join", LocalTransport.new(_port))
	assert_bool(await _all_see(2, sessions)).is_true()
