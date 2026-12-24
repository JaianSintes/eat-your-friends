class_name TestLobbySession
extends SessionTestSuite
## Versions, names and the start of the match, over a real connection.

const LOBBY_ID: int = 500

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


func test_a_code_that_is_no_port_finds_no_lobby() -> void:
	var session: Node = _create_session()
	session.call("join_lobby", "123456789012345678")
	assert_str(_reasons[session]).is_equal(LobbyData.LOBBY_NOT_FOUND)


func test_a_release_without_steam_says_that_steam_is_missing() -> void:
	var session: Node = _create_session(SessionThatCannotPlay.new())
	session.call("join_lobby", "123456789012345678")
	assert_str(_reasons[session]).is_equal(&"no_steam")


## The menu shows "Connecting…" with it, also without Steam.
func test_a_local_attempt_to_join_is_announced() -> void:
	var session: Node = _create_session()
	session.connect("attempt_started", func() -> void: _started.append(session))
	session.call("join_lobby", "123456789012345678")
	assert_array(_started).is_equal([session])


func test_nobody_joins_after_the_start() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	sessions[0].call("start_match")
	var version: String = sessions[0].get("version")
	assert_str(await _find_rejection(version)).is_equal(JoinRules.MATCH_IN_PROGRESS)


func test_everybody_knows_the_names() -> void:
	var sessions: Array[Node] = [_create_session(), _create_session(), _create_session()]
	for index: int in sessions.size():
		_start(sessions[index], index == 0, "Player\n%d " % index)
		assert_bool(await _all_see(index + 1, sessions.slice(0, index + 1))).is_true()
	for session: Node in sessions:
		var names: Array[String] = []
		for player_id: int in _players(session):
			names.append(session.call("player_name", player_id))
		assert_array(names).is_equal(["Player0", "Player1", "Player2"])


func test_the_match_starts_for_everybody() -> void:
	var sessions: Array[Node] = await _create_sessions(4)
	_watch(sessions)
	GameConfig.debug_allow_small_matches = false
	await _say_ready(sessions)
	sessions[0].call("start_match")
	assert_bool(await _until(func() -> bool: return _started.size() == 4)).is_true()


func test_the_match_starts_only_once() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	_watch(sessions)
	sessions[0].call("start_match")
	sessions[0].call("start_match")
	await get_tree().create_timer(TIMEOUT).timeout
	assert_array(_started).has_size(2)


func test_three_players_cannot_start() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	_watch(sessions)
	GameConfig.debug_allow_small_matches = false
	sessions[0].call("start_match")
	await get_tree().create_timer(TIMEOUT).timeout
	assert_array(_started).is_empty()


## The shortcut of the command line does not wait, but it is only for development.
func test_the_command_line_does_not_start_a_small_match_in_a_release() -> void:
	GameConfig.debug_allow_small_matches = false
	var options: PackedStringArray = ["--local=host", "--local-port=%d" % _port, "--local-start=1"]
	var session: Node = _create_session()
	_watch([session])
	session.call("launch", PackedStringArray(), options)
	await get_tree().process_frame
	assert_array(_players(session)).has_size(1)
	assert_array(_started).is_empty()
	session.call("leave")
	GameConfig.debug_allow_small_matches = true
	session.call("launch", PackedStringArray(), options)
	assert_bool(await _until(func() -> bool: return _started.size() == 1)).is_true()


func test_a_client_cannot_start() -> void:
	var sessions: Array[Node] = await _create_sessions(4)
	_watch(sessions)
	sessions[1].call("start_match")
	await get_tree().create_timer(TIMEOUT).timeout
	assert_array(_started).is_empty()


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


func test_the_lobby_of_steam_closes_with_the_match_and_ends_with_the_session() -> void:
	var sessions: Array[Node] = await _create_sessions(1)
	var steam: FakeSteam = auto_free(FakeSteam.new())
	var lobby: SteamLobby = SteamLobby.new(steam, "")
	sessions[0].set("_lobby", lobby)
	lobby.open()
	steam.lobby_created.emit(LOBBY_ID)
	sessions[0].call("start_match")
	assert_dict(steam.joinable).is_equal({LOBBY_ID: false})
	# After the results others can enter again.
	var ending: MatchEnd = sessions[0].get("ending")
	ending.notify_returned()
	assert_dict(steam.joinable).is_equal({LOBBY_ID: true})
	assert_array(steam.left).is_empty()
	sessions[0].call("leave")
	assert_array(steam.left).is_equal([LOBBY_ID])


func test_closing_the_game_tells_the_others_at_once() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	_reasons.erase(sessions[0])
	sessions[0].queue_free()
	assert_bool(await _until(func() -> bool: return _reasons[sessions[1]] != &"")).is_true()
	assert_str(_reasons[sessions[1]]).is_equal(SessionLink.HOST_LEFT)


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
