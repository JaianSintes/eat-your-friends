class_name TestEndings
extends SessionTestSuite
## The table of endings of GDD §3.3, row by row: who wins in each one. The services of the host
## play it with their own rules, and the results are the ones that everybody would hear.

## The host is the chef. The rest only exist in the rules.
const CHEF: int = SessionLink.HOST_ID
const MUSHROOM: int = 11
const POTATO: int = 12
const STEAK: int = 13
const CARROT: int = 14
const CAST: Dictionary[int, StringName] = {
	CHEF: GameConfig.CHEF,
	MUSHROOM: &"mushroom",
	POTATO: &"potato",
	STEAK: &"steak",
	CARROT: &"carrot",
}

var _results: Array[Dictionary] = []
var _interruptions: Array[StringName] = []
var _session: Node
var _rules: CaptureRules


func before_test() -> void:
	super()
	_results.clear()
	_interruptions.clear()
	EventBus.match_finished.connect(_note_results)
	EventBus.match_aborted.connect(_note_interruption)


func after_test() -> void:
	EventBus.match_finished.disconnect(_note_results)
	EventBus.match_aborted.disconnect(_note_interruption)
	super()


func test_everybody_escapes() -> void:
	await _play()
	for player_id: int in [MUSHROOM, POTATO, STEAK, CARROT] as Array[int]:
		await _escape(player_id)
	_check_winners([MUSHROOM, POTATO, STEAK, CARROT])


func test_three_escape_and_the_fourth_is_eliminated() -> void:
	await _play()
	for player_id: int in [MUSHROOM, POTATO, CARROT] as Array[int]:
		await _escape(player_id)
	# The last one is out with its first capture, also the steak.
	_rules.grab(STEAK)
	await _step(0.1)
	_check_winners([MUSHROOM, POTATO, CARROT, CHEF])


func test_two_are_eliminated_and_two_escape() -> void:
	await _play()
	await _eliminate(STEAK)
	await _escape(MUSHROOM)
	await _eliminate(POTATO)
	await _escape(CARROT)
	_check_winners([MUSHROOM, CARROT, CHEF])


func test_three_are_eliminated_and_the_last_one_holds_out() -> void:
	await _play()
	for player_id: int in [MUSHROOM, POTATO, STEAK] as Array[int]:
		await _eliminate(player_id)
	await _step(GameConfig.balance.last_survivor_duration - 0.5)
	assert_array(_results).is_empty()
	await _step(1.0)
	_check_winners([CARROT])


## With the exit open, it does not have to wait for its time.
func test_three_are_eliminated_and_the_last_one_escapes() -> void:
	await _play()
	for player_id: int in [MUSHROOM, POTATO, STEAK] as Array[int]:
		await _eliminate(player_id)
	await _step(GameConfig.balance.last_survivor_duration * 0.5)
	assert_array(_results).is_empty()
	await _escape(CARROT)
	_check_winners([CARROT, CHEF])
	assert_str(_results[0][CARROT]).is_equal(MatchOutcome.ESCAPED)
	# Its countdown gives it nothing else.
	await _step(GameConfig.balance.last_survivor_duration)
	assert_array(_results).has_size(1)


func test_everybody_is_eliminated() -> void:
	await _play()
	for player_id: int in [MUSHROOM, POTATO, CARROT] as Array[int]:
		await _eliminate(player_id)
	_rules.grab(STEAK)
	await _step(0.1)
	_check_winners([CHEF])


## Two rows in one: nobody wins if the chef leaves, whoever is the host.
func test_nobody_wins_if_the_chef_or_the_host_leaves() -> void:
	for is_host_leaving: bool in [false, true]:
		_interruptions.clear()
		var sessions: Array[Node] = await _create_sessions(3)
		var cast: Dictionary[int, StringName] = {}
		for index: int in sessions.size():
			# The chef is the second one.
			cast[_id(sessions[index])] = GameConfig.CHARACTERS[[1, 0, 2][index]]
		_begin(sessions[0], cast)
		sessions[0 if is_host_leaving else 1].call("leave")
		if is_host_leaving:
			var has_ended: Callable = func(session: Node) -> bool:
				return not _reasons[session].is_empty()
			var clients: Array[Node] = [sessions[1], sessions[2]]
			assert_bool(await _until(func() -> bool: return clients.all(has_ended))).is_true()
			assert_array(_interruptions).is_empty()
		else:
			assert_bool(await _until(func() -> bool: return _interruptions.size() == 2)).is_true()
			assert_array(_interruptions).is_equal([MatchEnd.CHEF_LEFT, MatchEnd.CHEF_LEFT])
		assert_array(_results).is_empty()
		for session: Node in sessions:
			session.call("leave")
		await get_tree().physics_frame


## A match of five: only the machine of the host is needed.
func _play() -> void:
	_session = (await _create_sessions(1))[0]
	_begin(_session, CAST)
	_rules = _services().capture.rules


## What the scene of the match does. The time of the finale is counted by the test.
func _begin(session: Node, cast: Dictionary[int, StringName]) -> void:
	var services: MatchServices = session.get("services")
	var nobody: Callable = func(_player_id: int) -> PlayerBase: return null
	services.ending.prepare(cast, func(_player_id: int) -> String: return "Ana")
	services.capture.begin(nobody, cast)
	services.finale.begin(nobody, cast)
	services.finale.set_physics_process(false)
	services.ending.begin(services.capture.rules)


func _escape(player_id: int) -> void:
	assert_bool(_rules.escape(player_id)).is_true()
	await _step(0.1)


## The others rescue it until its last capture.
func _eliminate(player_id: int) -> void:
	while _rules.is_in_play(player_id):
		assert_bool(_rules.grab(player_id)).is_true()
		_rules.place()
		if _rules.is_in_play(player_id):
			_rules.rescue(player_id, _rules.free_players()[0])
	assert_int(_rules.status_of(player_id)).is_equal(CaptureRules.Status.ELIMINATED)
	await _step(0.1)


func _step(seconds: float) -> void:
	_services().finale._physics_process(seconds)
	# The last bite.
	_rules.advance(GameConfig.balance.eat_duration)
	for _index: int in 3:
		await get_tree().physics_frame


func _check_winners(expected: Array[int]) -> void:
	assert_array(_results).has_size(1)
	var outcomes: Dictionary[int, StringName] = _results[0]
	assert_int(outcomes.size()).is_equal(CAST.size())
	var winners: Array[int] = []
	for player_id: int in outcomes:
		if outcomes[player_id] in MatchOutcome.VICTORIES:
			winners.append(player_id)
	assert_array(winners).contains_exactly_in_any_order(expected)


func _services() -> MatchServices:
	return _session.get("services")


func _id(session: Node) -> int:
	return session.multiplayer.get_unique_id()


func _note_results(outcomes: Dictionary[int, StringName]) -> void:
	_results.append(outcomes)


func _note_interruption(reason: StringName) -> void:
	_interruptions.append(reason)
