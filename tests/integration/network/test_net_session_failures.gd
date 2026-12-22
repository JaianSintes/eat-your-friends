class_name TestNetSessionFailures
extends SessionTestSuite
## Who stops answering, and who should not be there.


func test_a_silent_client_leaves_the_session() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	_silence(sessions[1])
	assert_bool(await _all_see(2, [sessions[0], sessions[2]])).is_true()


func test_a_silent_host_ends_the_session() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	_silence(sessions[0])
	assert_bool(await _until(func() -> bool: return _reasons[sessions[1]] != &"")).is_true()
	assert_str(_reasons[sessions[1]]).is_equal(SessionLink.HOST_LOST)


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


func test_the_host_can_leave_when_two_players_are_lost_at_once() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	var host: Node = sessions[0]
	var left: Array[int] = []
	host.get_node("Link").connect("player_left", left.append)
	host.get_node("Link").connect("player_left", host.call.bind("leave").unbind(1))
	for session: Node in [sessions[1], sessions[2]]:
		_silence(session)
	assert_bool(await _until(func() -> bool: return _reasons[host] != &"")).is_true()
	assert_array(left).has_size(1)


func test_it_keeps_answering_with_the_game_paused() -> void:
	var session: Node = _create_session()
	get_tree().paused = true
	var is_running: bool = session.get_node("Link").can_process()
	get_tree().paused = false
	assert_bool(is_running).is_true()


## ENet discards unreliable packets when the answers get slower, and the heartbeats with them:
## who is only slow would be expelled. It takes more than a minute, so this checks the cause.
func test_a_slow_connection_does_not_discard_the_heartbeats() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	for session: Node in sessions:
		assert_bool(await _until(_never_discards.bind(session))).is_true()


func _never_discards(session: Node) -> bool:
	var peer: ENetMultiplayerPeer = session.multiplayer.multiplayer_peer
	for player_id: int in session.multiplayer.get_peers():
		var statistic: int = ENetPacketPeer.PEER_PACKET_THROTTLE_DECELERATION
		if peer.get_peer(player_id).get_statistic(statistic) != 0.0:
			return false
	return true
