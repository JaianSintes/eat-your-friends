class_name TestLobbySession
extends SessionTestSuite
## Versions, names and the start of the match, over a real connection.

var _started: Array[Node] = []


func before_test() -> void:
	super()
	_started.clear()


func after_test() -> void:
	super()
	GameConfig.debug_allow_small_matches = true


func test_another_version_is_rejected_with_the_reason() -> void:
	var sessions: Array[Node] = await _create_sessions(1)
	assert_str(await _find_rejection("9.9.9")).is_equal(JoinRules.VERSION_MISMATCH)
	assert_array(_players(sessions[0])).has_size(1)


func test_the_match_starts_for_everybody() -> void:
	var sessions: Array[Node] = await _create_sessions(4)
	_watch(sessions)
	GameConfig.debug_allow_small_matches = false
	await _say_ready(sessions)
	sessions[0].call("start_match")
	assert_bool(await _until(func() -> bool: return _started.size() == 4)).is_true()


func test_a_new_session_after_a_match_is_open_again() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	var voice: VoiceLink = sessions[0].get("voice")
	voice.volumes.silence(SessionLink.HOST_ID, true)
	sessions[0].call("start_match")
	sessions[0].call("leave")
	assert_bool(await _until(func() -> bool: return _reasons[sessions[1]] != &"")).is_true()
	assert_int(sessions[0].call("host", LocalTransport.new(_port))).is_equal(OK)
	assert_bool(voice.volumes.is_silenced(SessionLink.HOST_ID)).is_false()
	assert_int(sessions[1].call("join", LocalTransport.new(_port))).is_equal(OK)
	assert_bool(await _all_see(2, sessions)).is_true()


func _watch(sessions: Array[Node]) -> void:
	for session: Node in sessions:
		session.connect("match_started", func() -> void: _started.append(session))


func _start(session: Node, is_host: bool, player_name: String) -> void:
	var transport: LocalTransport = LocalTransport.new(_port)
	var peer: MultiplayerPeer = transport.create_host() if is_host else transport.create_client()
	var link: SessionLink = session.get_node("Link")
	link.start(peer, TIMEOUT, "", player_name)


## Tries to join with that version and returns the answer.
func _find_rejection(version: String) -> StringName:
	var session: Node = _create_session()
	session.set("version", version)
	session.call("join", LocalTransport.new(_port))
	assert_bool(await _until(func() -> bool: return _reasons[session] != &"")).is_true()
	return _reasons[session]
