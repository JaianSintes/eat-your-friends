class_name TestNetSession
extends GdUnitTestSuite
## A host and several clients in this process, each one with its own multiplayer.

const Session: GDScript = preload("res://autoloads/net_session.gd")
const TIMEOUT: float = 0.5
const PATIENCE: float = 5.0

## Different in each process, because several verifications can run at the same time.
var _port: int = 46000 + OS.get_process_id() % 10000
var _reasons: Dictionary[Node, StringName] = {}


func before_test() -> void:
	_reasons.clear()


func after_test() -> void:
	for session: Node in _reasons:
		if is_instance_valid(session):
			session.call("leave")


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
	assert_str(_reasons[sixth]).is_equal(SessionLink.SESSION_FULL)
	assert_array(_players(sessions[0])).has_size(5)


func test_who_leaves_makes_room_for_another() -> void:
	var sessions: Array[Node] = await _create_sessions(5)
	sessions[2].call("leave")
	assert_bool(await _all_see(4, [sessions[0], sessions[1], sessions[3], sessions[4]])).is_true()
	var another: Node = _create_session()
	another.call("join", LocalTransport.new(_port))
	assert_bool(await _all_see(5, [sessions[0], sessions[1], another])).is_true()


func test_a_silent_client_leaves_the_session() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	_silence(sessions[1])
	assert_bool(await _all_see(2, [sessions[0], sessions[2]])).is_true()


func test_a_silent_host_ends_the_session() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	_silence(sessions[0])
	assert_bool(await _until(func() -> bool: return _reasons[sessions[1]] != &"")).is_true()
	assert_str(_reasons[sessions[1]]).is_equal(SessionLink.HOST_LOST)


func test_everybody_leaves_when_the_host_leaves() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	sessions[0].call("leave")
	for session: Node in [sessions[1], sessions[2]]:
		assert_bool(await _until(func() -> bool: return _reasons[session] != &"")).is_true()
		assert_str(_reasons[session]).is_equal(SessionLink.HOST_LEFT)
		assert_array(_players(session)).is_empty()


func test_joining_without_a_host_fails() -> void:
	var session: Node = _create_session()
	session.call("join", LocalTransport.new(_port + 1))
	assert_bool(await _until(func() -> bool: return _reasons[session] != &"")).is_true()
	assert_str(_reasons[session]).is_equal(SessionLink.CONNECTION_FAILED)


func test_who_connects_without_asking_is_disconnected() -> void:
	var sessions: Array[Node] = await _create_sessions(1)
	var peer: MultiplayerPeer = LocalTransport.new(_port).create_client()
	assert_bool(await _until(_host_has_peers.bind(sessions[0], peer, 1))).is_true()
	assert_array(_players(sessions[0])).has_size(1)
	assert_bool(await _until(_host_has_peers.bind(sessions[0], peer, 0))).is_true()
	peer.close()


func test_heartbeats_alone_do_not_keep_a_stranger_connected() -> void:
	var sessions: Array[Node] = await _create_sessions(1)
	var stranger: Node = _create_session()
	var link: Node = stranger.get_node("Link")
	# It neither asks to join nor gives up by itself: only the host can end this.
	stranger.multiplayer.connected_to_server.disconnect(Callable(link, "_on_connected_to_server"))
	stranger.call("join", LocalTransport.new(_port))
	link.set_process(false)
	var peers: Callable = func() -> int: return sessions[0].multiplayer.get_peers().size()
	assert_bool(await _until(func() -> bool: return peers.call() == 1)).is_true()
	var expelled: Callable = func() -> bool:
		if stranger.call("is_active"):
			link.rpc_id(SessionLink.HOST_ID, "sync_heartbeat")
		return peers.call() == 0
	assert_bool(await _until(expelled)).is_true()


func test_players_that_answer_stay() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	await get_tree().create_timer(TIMEOUT * 3.0).timeout
	for session: Node in sessions:
		assert_array(_players(session)).has_size(3)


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


func _create_sessions(count: int) -> Array[Node]:
	var sessions: Array[Node] = []
	for index: int in count:
		var session: Node = _create_session()
		var error: int = session.call("join" if index > 0 else "host", LocalTransport.new(_port))
		assert_int(error).is_equal(OK)
		sessions.append(session)
	assert_bool(await _all_see(count, sessions)).is_true()
	return sessions


func _create_session() -> Node:
	var branch: Node = auto_free(Node.new())
	add_child(branch)
	# Every RPC path starts here, so the instances do not mix.
	get_tree().set_multiplayer(SceneMultiplayer.new(), branch.get_path())
	var session: Node = Session.new()
	session.name = "NetSession"
	branch.add_child(session)
	session.set("disconnect_timeout", TIMEOUT)
	_reasons[session] = &""
	session.connect("session_ended", func(reason: StringName) -> void: _reasons[session] = reason)
	return session


## It stays connected, but it stops answering, like a frozen process.
func _silence(session: Node) -> void:
	session.get_node("Link").set_process(false)


## The peer has no multiplayer of its own, so it is updated by hand.
func _host_has_peers(host: Node, peer: MultiplayerPeer, count: int) -> bool:
	peer.poll()
	return host.multiplayer.get_peers().size() == count


func _players(session: Node) -> PackedInt32Array:
	return session.call("players")


func _all_see(count: int, sessions: Array) -> bool:
	return await _until(
		func() -> bool:
			return sessions.all(
				func(session: Node) -> bool: return _players(session).size() == count
			)
	)


func _until(condition: Callable) -> bool:
	var limit: int = Time.get_ticks_msec() + int(PATIENCE * 1000.0)
	while Time.get_ticks_msec() < limit:
		if condition.call():
			return true
		await get_tree().process_frame
	return false
