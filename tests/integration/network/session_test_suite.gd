class_name SessionTestSuite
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


func _create_sessions(count: int) -> Array[Node]:
	var sessions: Array[Node] = []
	for index: int in count:
		var session: Node = _create_session()
		var error: int = session.call("join" if index > 0 else "host", LocalTransport.new(_port))
		assert_int(error).is_equal(OK)
		sessions.append(session)
	assert_bool(await _all_see(count, sessions)).is_true()
	return sessions


## With four or more, the match does not start before.
func _say_ready(sessions: Array[Node]) -> void:
	for session: Node in sessions:
		var choices: LobbyLink = session.get("choices")
		choices.set_ready(true)
	var can_start: Callable = func() -> bool: return sessions[0].call("can_start_match")
	assert_bool(await _until(can_start)).is_true()


## The host needs to know where the players can stand.
func _add_floor() -> void:
	var ground: LevelBlock = auto_free(LevelBlock.new())
	ground.size = Vector3(200.0, 1.0, 200.0)
	ground.position.y = -1.0
	add_child(ground)


func _create_session(session: Node = Session.new()) -> Node:
	var branch: Node = auto_free(Node.new())
	add_child(branch)
	# Every RPC path starts here, so the instances do not mix.
	get_tree().set_multiplayer(SceneMultiplayer.new(), branch.get_path())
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
	if peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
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
