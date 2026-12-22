class_name TestVoice
extends SessionTestSuite
## Voices between a host and its clients, over a real connection.

var _heard: Array[Vector2i] = []


func before_test() -> void:
	super()
	_heard.clear()


func test_the_host_passes_a_voice_on_only_to_who_is_near() -> void:
	var sessions: Array[Node] = await _create_sessions(4)
	var places: Dictionary[int, Vector3] = {
		_id(sessions[0]): Vector3.RIGHT * 20.0,
		_id(sessions[1]): Vector3.ZERO,
		_id(sessions[2]): Vector3.RIGHT * 4.0,
		_id(sessions[3]): Vector3.RIGHT * 16.0,
	}
	_voice(sessions[0]).places = func() -> Dictionary[int, Vector3]: return places
	_listen(sessions)
	_voice(sessions[1]).send([1])
	assert_bool(await _until(func() -> bool: return not _heard.is_empty())).is_true()
	# The next one reaches everybody: if the first had too, it would be before.
	_voice(sessions[0]).places = Callable()
	_voice(sessions[1]).send([2])
	assert_bool(await _until(func() -> bool: return _heard.size() == 4)).is_true()
	(
		assert_array(_heard.filter(func(item: Vector2i) -> bool: return item.y == 1))
		. is_equal([Vector2i(2, 1)])
	)


func test_the_host_also_speaks() -> void:
	var sessions: Array[Node] = await _create_sessions(3)
	_listen(sessions)
	_voice(sessions[0]).send([5])
	assert_bool(await _until(func() -> bool: return _heard.size() == 2)).is_true()
	_heard.sort()
	assert_array(_heard).is_equal([Vector2i(1, 5), Vector2i(2, 5)])


func test_a_late_packet_is_ignored() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	_listen(sessions)
	for number: int in [2, 1, 3]:
		_voice(sessions[1]).sync_voice.rpc_id(1, number, PackedByteArray([number]))
	assert_bool(await _until(func() -> bool: return _heard.size() == 2)).is_true()
	assert_array(_heard).is_equal([Vector2i(0, 2), Vector2i(0, 3)])


func test_another_host_is_heard_from_its_first_packet() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	_listen(sessions)
	for _packet: int in 3:
		_voice(sessions[0]).send([1])
	assert_bool(await _until(func() -> bool: return _heard.size() == 3)).is_true()
	sessions[0].call("leave")
	assert_bool(await _until(func() -> bool: return _reasons[sessions[1]] != &"")).is_true()
	var other: Node = _create_session()
	assert_int(other.call("host", LocalTransport.new(_port + 1))).is_equal(OK)
	assert_int(sessions[1].call("join", LocalTransport.new(_port + 1))).is_equal(OK)
	assert_bool(await _all_see(2, [other, sessions[1]])).is_true()
	_voice(other).send([2])
	assert_bool(await _until(func() -> bool: return _heard.size() == 4)).is_true()


func test_a_packet_too_big_is_ignored() -> void:
	var sessions: Array[Node] = await _create_sessions(2)
	_listen(sessions)
	var packet: PackedByteArray = []
	packet.resize(VoiceLink.MAX_PACKET + 1)
	_voice(sessions[1]).sync_voice.rpc_id(1, 1, packet)
	_voice(sessions[1]).sync_voice.rpc_id(1, 2, PackedByteArray([9]))
	assert_bool(await _until(func() -> bool: return not _heard.is_empty())).is_true()
	assert_array(_heard).is_equal([Vector2i(0, 9)])


## Notes who hears what, as (number of the session, first byte).
func _listen(sessions: Array[Node]) -> void:
	for index: int in sessions.size():
		_voice(sessions[index]).received.connect(
			func(_player_id: int, packet: PackedByteArray) -> void:
				_heard.append(Vector2i(index, packet[0]))
		)


func _voice(session: Node) -> VoiceLink:
	return session.get("voice")


func _id(session: Node) -> int:
	return session.multiplayer.get_unique_id()
