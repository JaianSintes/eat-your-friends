class_name TestFinale
extends SessionTestSuite
## The last survivor and the positions for the chef, between several players (GDD §3.3).

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")

## As [player, seconds], in all the machines.
var _survivors: Array[Array] = []
var _revealed: Array[PackedVector3Array] = []
## Players whose machine has heard the pulse.
var _pulses: Array[int] = []
var _bodies: Dictionary[int, PlayerBase] = {}


func before_test() -> void:
	super()
	_survivors.clear()
	_revealed.clear()
	_pulses.clear()
	_bodies.clear()
	EventBus.ingredients_revealed.connect(_note_revealed)


func after_test() -> void:
	EventBus.ingredients_revealed.disconnect(_note_revealed)
	super()


func test_only_the_chef_gets_the_place_of_the_last_one() -> void:
	var sessions: Array[Node] = await _create_finale(3)
	var rules: CaptureRules = _services(sessions[0]).capture.rules
	rules.forget(_id(sessions[2]))
	await _step(sessions, 0.1)
	var last: Array = [_id(sessions[1]), GameConfig.balance.last_survivor_duration]
	assert_array(_survivors).is_equal([last, last, last])
	await _step(sessions, GameConfig.balance.last_survivor_reveal_interval + 0.1)
	# One machine, with one place.
	assert_array(_revealed).has_size(1)
	assert_vector(_revealed[0][0]).is_equal(_bodies[_id(sessions[1])].global_position)
	assert_int(_revealed[0].size()).is_equal(1)
	assert_array(_pulses).is_equal([_id(sessions[1])])


## The host knows where everybody is, but whoever plays there must not see it.
func test_a_host_that_is_not_the_chef_gets_no_places() -> void:
	var sessions: Array[Node] = await _create_finale(3, 1)
	_services(sessions[0]).capture.rules.forget(_id(sessions[2]))
	await _step(sessions, 0.1)
	await _step(sessions, GameConfig.balance.last_survivor_reveal_interval + 0.1)
	assert_array(_revealed).has_size(1)
	assert_array(_pulses).is_equal([SessionLink.HOST_ID])
	# It was the machine of the chef: without it, nobody shows the next ones.
	_services(sessions[1]).finale.finish()
	await _step(sessions, GameConfig.balance.last_survivor_reveal_interval)
	assert_array(_revealed).has_size(1)
	assert_int(_pulses.size()).is_equal(2)


func test_the_last_one_wins_when_its_time_ends() -> void:
	var sessions: Array[Node] = await _create_finale(2)
	await _step(sessions, 0.1)
	await _step(sessions, GameConfig.balance.last_survivor_duration + 0.1)
	var rules: CaptureRules = _services(sessions[0]).capture.rules
	assert_bool(rules.is_anybody_in_play()).is_false()
	var outcomes: Dictionary[int, StringName] = MatchOutcome.find_all(_cast(sessions), rules)
	assert_str(outcomes[_id(sessions[1])]).is_equal(MatchOutcome.SURVIVED)
	assert_str(outcomes[SessionLink.HOST_ID]).is_equal(MatchOutcome.HUNGRY)


func test_after_the_exit_the_chef_gets_the_places_of_all() -> void:
	var sessions: Array[Node] = await _create_finale(3)
	var exit_rules: ExitRules = ExitRules.new()
	exit_rules.open(1.0)
	_services(sessions[0]).exit.set("_rules", exit_rules)
	await _step(sessions, GameConfig.balance.exit_closed_reveal_interval)
	await _step(sessions, GameConfig.balance.exit_closed_reveal_interval)
	assert_array(_revealed).is_empty()
	exit_rules.advance(2.0)
	await _step(sessions, 0.1)
	await _step(sessions, GameConfig.balance.exit_closed_reveal_interval)
	assert_array(_revealed).has_size(1)
	assert_int(_revealed[0].size()).is_equal(2)
	assert_array(_survivors).is_empty()
	assert_array(_pulses).is_empty()


func test_wrong_messages_change_nothing() -> void:
	var sessions: Array[Node] = await _create_finale(2)
	var finale: FinaleLink = _services(sessions[1]).finale
	var lines: CaptureTestSuite.Lines = CaptureTestSuite.Lines.new()
	OS.add_logger(lines)
	for id: int in [77, SessionLink.HOST_ID]:
		finale.notify_last_survivor(id, 90.0)
		assert_str(lines.text).contains("ignored the last survivor %d" % id)
	finale.notify_last_survivor(_id(sessions[1]), NAN)
	assert_str(lines.text).contains("ignored the last survivor %d" % _id(sessions[1]))
	for places: PackedVector3Array in [
		PackedVector3Array([Vector3(NAN, 0.0, 0.0)]),
		PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]),
	]:
		lines.text = ""
		finale.notify_places(places)
		assert_str(lines.text).contains("ignored the positions")
	OS.remove_logger(lines)
	finale.finish()
	finale.notify_last_survivor(_id(sessions[1]), 90.0)
	finale.notify_places([Vector3.ZERO])
	finale.notify_pulse()
	assert_array(_survivors).is_empty()
	assert_array(_revealed).is_empty()
	assert_array(_pulses).is_empty()


## The host is the chef, if nothing else is said.
func _create_finale(count: int, chef: int = 0) -> Array[Node]:
	var sessions: Array[Node] = await _create_sessions(count)
	for index: int in count:
		var body: PlayerBase = PLAYER.instantiate()
		sessions[0].add_child(body)
		body.set_physics_process(false)
		body.position = Vector3(index, 0.0, 2.0)
		_bodies[_id(sessions[index])] = body
	var find_player: Callable = func(id: int) -> PlayerBase: return _bodies.get(id)
	for session: Node in sessions:
		var services: MatchServices = _services(session)
		services.capture.begin(find_player, _cast(sessions, chef))
		services.finale.begin(find_player, _cast(sessions, chef))
		services.finale.set_physics_process(false)
		services.finale.survivor_started.connect(
			func(id: int, seconds: float) -> void: _survivors.append([id, seconds])
		)
		services.finale.pulsed.connect(_pulses.append.bind(_id(session)))
	return sessions


func _cast(sessions: Array[Node], chef: int = 0) -> Dictionary[int, StringName]:
	var cast: Dictionary[int, StringName] = {}
	for index: int in sessions.size():
		cast[_id(sessions[index])] = GameConfig.CHARACTERS[posmod(index - chef, sessions.size())]
	return cast


## That time passes for the host, and the messages arrive.
func _step(sessions: Array[Node], seconds: float) -> void:
	_services(sessions[0]).finale._physics_process(seconds)
	for _index: int in 6:
		await get_tree().physics_frame
		# After a slow frame several steps go together, and no message is read between them.
		await get_tree().process_frame


func _services(session: Node) -> MatchServices:
	return session.get("services")


func _id(session: Node) -> int:
	return session.multiplayer.get_unique_id()


func _note_revealed(places: PackedVector3Array) -> void:
	_revealed.append(places)
