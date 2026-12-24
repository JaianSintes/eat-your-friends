class_name TestExpel
extends SessionTestSuite
## The host takes somebody out of the lobby, over a real connection.


## Knows the players again, like Steam: everybody that connects has the same account.
class Accounts:
	extends LocalTransport

	var account: int = 1

	func account_of(_peer: MultiplayerPeer, _player_id: int) -> int:
		return account


func test_who_is_taken_out_knows_why_and_the_others_see_it() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	_expel(sessions[0], sessions[1])
	assert_bool(await _until(func() -> bool: return _reasons[sessions[1]] != &"")).is_true()
	assert_str(_reasons[sessions[1]]).is_equal(SessionLink.EXPELLED)
	assert_bool(await _all_see(2, [sessions[0], sessions[2]])).is_true()


func test_it_cannot_come_back() -> void:
	var host: Node = _create_session()
	host.call("host", Accounts.new(_port))
	var client: Node = _create_session()
	client.call("join", LocalTransport.new(_port))
	assert_bool(await _all_see(2, [host, client])).is_true()
	_expel(host, client)
	assert_bool(await _until(func() -> bool: return _reasons[client] != &"")).is_true()
	_reasons[client] = &""
	client.call("join", LocalTransport.new(_port))
	assert_bool(await _until(func() -> bool: return _reasons[client] != &"")).is_true()
	assert_str(_reasons[client]).is_equal(SessionLink.EXPELLED)
	assert_int(_players(host).size()).is_equal(1)


## Steam did not know who it was: the next one that it does not know is somebody else.
func test_an_unknown_account_does_not_close_the_lobby_to_the_others() -> void:
	var host: Node = _create_session()
	var accounts: Accounts = Accounts.new(_port)
	accounts.account = 0
	host.call("host", accounts)
	var client: Node = _create_session()
	client.call("join", LocalTransport.new(_port))
	assert_bool(await _all_see(2, [host, client])).is_true()
	_expel(host, client)
	assert_bool(await _until(func() -> bool: return _reasons[client] != &"")).is_true()
	var other: Node = _create_session()
	other.call("join", LocalTransport.new(_port))
	assert_bool(await _all_see(2, [host, other])).is_true()


## Another lobby of the same host is another one.
func test_it_can_join_the_next_lobby() -> void:
	var host: Node = _create_session()
	host.call("host", Accounts.new(_port))
	var client: Node = _create_session()
	client.call("join", LocalTransport.new(_port))
	assert_bool(await _all_see(2, [host, client])).is_true()
	_expel(host, client)
	assert_bool(await _until(func() -> bool: return _reasons[client] != &"")).is_true()
	host.call("leave")
	host.call("host", Accounts.new(_port))
	client.call("join", LocalTransport.new(_port))
	assert_bool(await _all_see(2, [host, client])).is_true()


## A game that has been changed could ignore the message and say that it is still there.
func test_who_does_not_go_is_disconnected() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	var link: SessionLink = sessions[1].get_node("Link")
	var gone: Array[int] = []
	sessions[0].multiplayer.peer_disconnected.connect(gone.append)
	_silence(sessions[1])
	link.set("_roster", null)
	_expel(sessions[0], sessions[1])
	var insist: Callable = func() -> bool:
		var peer: MultiplayerPeer = sessions[1].multiplayer.multiplayer_peer
		if peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			link.sync_heartbeat.rpc_id(SessionLink.HOST_ID)
		return not gone.is_empty()
	assert_bool(await _until(insist)).is_true()


func test_only_the_host_takes_out_and_never_itself() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	_expel(sessions[1], sessions[2])
	_expel(sessions[1], sessions[0])
	_expel(sessions[0], sessions[0])
	await get_tree().create_timer(TIMEOUT * 0.4).timeout
	assert_bool(await _all_see(3, sessions)).is_true()


func test_nobody_is_taken_out_of_a_match() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	sessions[0].call("start_match")
	_expel(sessions[0], sessions[1])
	await get_tree().create_timer(TIMEOUT * 0.4).timeout
	assert_bool(await _all_see(2, sessions)).is_true()


func _expel(from: Node, who: Node) -> void:
	var choices: LobbyLink = from.get("choices")
	choices.expel(who.multiplayer.get_unique_id())
