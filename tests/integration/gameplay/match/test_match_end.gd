class_name TestMatchEnd
extends SessionTestSuite
## The match ends for everybody and they go back to the lobby, over a real connection.

const DURATION: float = 0.4

var _results: Array[Dictionary] = []
var _interruptions: Array[StringName] = []
var _back: Array[Node] = []


func before_test() -> void:
	super()
	_results.clear()
	_interruptions.clear()
	_back.clear()
	EventBus.match_finished.connect(_note_results)
	EventBus.match_aborted.connect(_note_interruption)


func after_test() -> void:
	EventBus.match_finished.disconnect(_note_results)
	EventBus.match_aborted.disconnect(_note_interruption)
	super()


func test_everybody_hears_the_same_results_and_goes_back() -> void:
	var sessions: Array[Node] = await _play(3)
	await _wait_steps(5)
	assert_array(_results).is_empty()
	_eliminate_all(sessions[0])
	assert_bool(await _until(func() -> bool: return _results.size() == 3)).is_true()
	for outcomes: Dictionary in _results:
		assert_dict(outcomes).is_equal(_results[0])
	for player_id: int in _players(sessions[0]):
		var is_chef: bool = _character(sessions[0], player_id) == GameConfig.CHEF
		assert_str(_results[0][player_id]).is_equal(
			MatchOutcome.BANQUET if is_chef else MatchOutcome.COOKED
		)
	assert_array(_back).is_empty()
	assert_bool(await _until(func() -> bool: return _back.size() == 3)).is_true()
	await _wait_steps(5)
	assert_array(_results).has_size(3)
	assert_array(_back).has_size(3)


func test_nothing_is_left_for_the_second_match() -> void:
	var sessions: Array[Node] = await _play(4)
	assert_bool(sessions[0].call("can_start_match")).is_false()
	_volumes(sessions[1]).silence(SessionLink.HOST_ID, true)
	_eliminate_all(sessions[0])
	assert_bool(await _until(func() -> bool: return _back.size() == 4)).is_true()
	for session: Node in sessions:
		assert_dict(session.call("cast")).is_empty()
		# Each one has to say again that it is ready.
		var choices: LobbyLink = session.get("choices")
		assert_bool(choices.current.are_ready(_players(session))).is_false()
	assert_bool(sessions[0].call("can_start_match")).is_false()
	# What each one has chosen for the voices lasts as long as the session.
	assert_bool(_volumes(sessions[1]).is_silenced(SessionLink.HOST_ID)).is_true()
	# The lobby is open again.
	var late: Node = _create_session()
	late.call("join", LocalTransport.new(_port))
	sessions.append(late)
	assert_bool(await _all_see(5, sessions)).is_true()
	await _say_ready(sessions)
	_results.clear()
	await _start(sessions)
	await _wait_steps(5)
	assert_array(_results).is_empty()
	for player_id: int in _players(sessions[0]):
		assert_str(_character(late, player_id)).is_equal(_character(sessions[0], player_id))
	_eliminate_all(sessions[0])
	assert_bool(await _until(func() -> bool: return _results.size() == 5)).is_true()
	assert_dict(_results[0]).has_size(5)


func test_only_the_host_decides_to_go_back_before() -> void:
	var sessions: Array[Node] = await _play(2)
	for session: Node in sessions:
		_ending(session).results_duration = 60.0
		# Not during the match.
		_ending(session).return_to_lobby()
	_eliminate_all(sessions[0])
	assert_bool(await _until(func() -> bool: return _results.size() == 2)).is_true()
	_ending(sessions[1]).return_to_lobby()
	await _wait_steps(10)
	assert_array(_back).is_empty()
	_ending(sessions[0]).return_to_lobby()
	assert_bool(await _until(func() -> bool: return _back.size() == 2)).is_true()


func test_without_the_chef_it_ends_and_nobody_wins() -> void:
	var sessions: Array[Node] = await _play(3, 1)
	sessions[1].call("leave")
	var others: Array[Node] = [sessions[0], sessions[2]]
	assert_bool(await _until(func() -> bool: return _back.size() == 2)).is_true()
	assert_array(_back).contains_exactly_in_any_order(others)
	assert_array(_interruptions).is_equal([MatchEnd.CHEF_LEFT, MatchEnd.CHEF_LEFT])
	assert_array(_results).is_empty()


## The last ingredient leaves: the chef wins, and the row of who left keeps its name.
func test_an_ingredient_that_disconnects_counts_as_eliminated() -> void:
	var sessions: Array[Node] = await _play(2, 0)
	var gone_id: int = sessions[1].multiplayer.get_unique_id()
	var link: SessionLink = sessions[0].get_node("Link")
	var name_before: String = link.name_of(gone_id)
	sessions[1].call("leave")
	assert_bool(await _until(func() -> bool: return _results.size() == 1)).is_true()
	assert_dict(_results[0]).is_equal(
		{SessionLink.HOST_ID: MatchOutcome.BANQUET, gone_id: MatchOutcome.DISCONNECTED}
	)
	assert_bool(_ending(sessions[0]).names.has(gone_id)).is_true()
	assert_str(_ending(sessions[0]).names[gone_id]).is_equal(name_before)
	assert_str(_ending(sessions[0]).characters[gone_id]).is_not_empty()


func test_results_that_make_no_sense_are_ignored() -> void:
	var session: Node = (await _create_sessions(1))[0]
	_ending(session).notify_match_finished([1, 2], [MatchOutcome.COOKED])
	_ending(session).notify_match_finished([1], [&"banana"])
	assert_array(_results).is_empty()
	_ending(session).notify_match_finished([1], [MatchOutcome.COOKED])
	assert_array(_results).is_equal([{1: MatchOutcome.COOKED}])
	_ending(session).notify_match_aborted(&"banana")
	assert_array(_interruptions).is_empty()


## Everybody has loaded. `chef_index` is the session of the chef, or -1 for any of them.
func _play(count: int, chef_index: int = -1) -> Array[Node]:
	var sessions: Array[Node] = await _create_sessions(count)
	for session: Node in sessions:
		_ending(session).results_duration = DURATION
	await _start(sessions, chef_index)
	return sessions


func _start(sessions: Array[Node], chef_index: int = -1) -> void:
	var ready_count: Array[int] = [0]
	_back.clear()
	for session: Node in sessions:
		if not session.is_connected("returned_to_lobby", _back.append.bind(session)):
			session.connect("returned_to_lobby", _back.append.bind(session))
	if chef_index < 0:
		await _say_ready(sessions)
		sessions[0].call("start_match")
	else:
		_start_with_chef(sessions, chef_index)
	assert_bool(await _until(func() -> bool: return sessions.all(_has_cast))).is_true()
	for session: Node in sessions:
		session.connect("everybody_loaded", _begin.bind(session, ready_count), CONNECT_ONE_SHOT)
		session.call("report_loaded")
	assert_bool(await _until(func() -> bool: return ready_count[0] == sessions.size())).is_true()


## The draw is random: here the test chooses.
func _start_with_chef(sessions: Array[Node], chef_index: int) -> void:
	var cast: Dictionary[int, StringName] = {}
	for index: int in sessions.size():
		var player_id: int = sessions[index].multiplayer.get_unique_id()
		cast[player_id] = (
			GameConfig.CHEF if index == chef_index else GameConfig.CHARACTERS[index + 1]
		)
	(sessions[0].get_node("Match") as MatchLink).start(cast, 10.0)


## What the scene of the match does.
func _begin(session: Node, ready_count: Array[int]) -> void:
	var capture: CaptureLink = session.get("capture")
	var cast: Dictionary[int, StringName] = session.call("cast")
	capture.begin(func(_id: int) -> PlayerBase: return null, cast)
	_ending(session).begin(capture.rules)
	ready_count[0] += 1


func _eliminate_all(host: Node) -> void:
	var capture: CaptureLink = host.get("capture")
	var rules: CaptureRules = capture.rules
	for player_id: int in _players(host):
		while rules.is_in_play(player_id):
			rules.grab(player_id)
			rules.place()
			rules.advance(GameConfig.balance.marinate_duration)


func _has_cast(session: Node) -> bool:
	var cast: Dictionary[int, StringName] = session.call("cast")
	return not cast.is_empty()


func _character(session: Node, player_id: int) -> StringName:
	return session.call("character_of", player_id)


func _ending(session: Node) -> MatchEnd:
	return session.get("ending")


func _volumes(session: Node) -> PlayerVolumes:
	var voice: VoiceLink = session.get("voice")
	return voice.volumes


func _wait_steps(count: int) -> void:
	for _step: int in count:
		await get_tree().physics_frame


func _note_results(outcomes: Dictionary[int, StringName]) -> void:
	_results.append(outcomes)


func _note_interruption(reason: StringName) -> void:
	_interruptions.append(reason)
