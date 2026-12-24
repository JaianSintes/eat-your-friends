class_name TestRescue
extends CaptureTestSuite
## Who marinates is rescued or runs out of time, over a real connection. The chef is the first
## client, who marinates is the second one, and the host is free.

const HOLD: float = 0.2

var _rescues: Array[Array] = []


func before_test() -> void:
	super()
	_rescues.clear()
	EventBus.ingredient_rescued.connect(_note_rescue)


func after_test() -> void:
	EventBus.ingredient_rescued.disconnect(_note_rescue)
	super()


func test_everybody_sees_the_rescued_one_free_in_front_of_its_post() -> void:
	var sessions: Array[Node] = await _create_marinade()
	var target_id: int = _id(sessions[2])
	_hold(sessions[0], &"potato")
	assert_bool(await _until(func() -> bool: return _rescues.size() == 3)).is_true()
	assert_array(_rescues).contains_exactly_in_any_order(
		_three_times([target_id, SessionLink.HOST_ID])
	)
	var target: PlayerBase = _bodies[target_id]
	assert_bool(target.captivity.is_active()).is_false()
	assert_vector(target.position).is_equal(_in_front_of(&"potato"))
	# Its time no longer passes, and the chef can choose it again.
	var rules: CaptureRules = _service(sessions[0]).get("_rules")
	rules.advance(GameConfig.balance.marinate_duration + 1.0)
	assert_array(_eliminations).is_empty()
	_bodies[_id(sessions[1])].position = target.position + Vector3.BACK
	_grabs.clear()
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()
	assert_array(_grabs[0]).is_equal([target_id, 2])


func test_letting_go_starts_from_zero() -> void:
	var sessions: Array[Node] = await _create_marinade()
	for _attempt: int in 3:
		_hold(sessions[0], &"potato")
		await get_tree().create_timer(HOLD * 0.5).timeout
		_interaction(sessions[0]).release()
	await _wait_for_the_host()
	assert_array(_rescues).is_empty()


func test_who_is_not_rescued_in_time_is_eliminated() -> void:
	var sessions: Array[Node] = await _create_marinade()
	var target_id: int = _id(sessions[2])
	var rules: CaptureRules = _service(sessions[0]).get("_rules")
	var left: float = rules.remaining_of(target_id)
	assert_float(left).is_between(
		GameConfig.balance.marinate_duration - 1.0, GameConfig.balance.marinate_duration
	)
	rules.advance(left - 0.1)
	assert_array(_eliminations).is_empty()
	assert_bool(await _until(func() -> bool: return _eliminations.size() == 3)).is_true()
	assert_array(_eliminations).contains_exactly_in_any_order(
		_three_times([target_id, CaptureRules.MARINATED])
	)
	# It is too late.
	_hold(sessions[0], &"potato")
	await get_tree().create_timer(HOLD * 2.0).timeout
	assert_array(_rescues).is_empty()


func test_only_a_free_ingredient_rescues_and_only_in_that_post() -> void:
	var sessions: Array[Node] = await _create_marinade()
	_hold(sessions[1], &"potato")
	_hold(sessions[2], &"potato")
	_hold(sessions[0], &"mushroom")
	await get_tree().create_timer(HOLD * 2.0).timeout
	assert_array(_rescues).is_empty()
	_hold(sessions[0], &"potato")
	assert_bool(await _until(func() -> bool: return _rescues.size() == 3)).is_true()


## In its own machine too: the screen does not offer what cannot be done.
func test_the_rescue_is_only_offered_while_somebody_marinates() -> void:
	var sessions: Array[Node] = await _create_match(1)
	var rescue: Interactable = _posts[1].rescue
	assert_float(rescue.hold_time).is_equal(GameConfig.balance.rescue_hold_time)
	assert_bool(rescue.is_available_to(SessionLink.HOST_ID)).is_false()
	await _marinate(sessions)
	assert_bool(rescue.is_available_to(SessionLink.HOST_ID)).is_true()
	assert_bool(rescue.is_available_to(_id(sessions[1]))).is_false()
	assert_bool(rescue.is_available_to(_id(sessions[2]))).is_false()
	assert_bool(_posts[0].rescue.is_available_to(SessionLink.HOST_ID)).is_false()


## They can arrive before loading the match or after leaving it, or be wrong.
func test_a_message_that_makes_no_sense_is_ignored() -> void:
	var sessions: Array[Node] = await _create_match(1)
	var link: CaptureLink = _service(sessions[2])
	for post_index: int in [-1, 4]:
		link.notify_ingredient_placed(_id(sessions[2]), post_index, 1.0)
	assert_bool(_bodies[_id(sessions[2])].captivity.is_active()).is_false()
	link.finish()
	link.notify_ingredient_grabbed(_id(sessions[2]), 1)
	link.notify_ingredient_placed(_id(sessions[2]), 1, 1.0)
	link.notify_ingredient_rescued(_id(sessions[2]), SessionLink.HOST_ID)
	link.notify_ingredient_eliminated(_id(sessions[2]), CaptureRules.CAPTURES)
	assert_array(_grabs + _marinades + _rescues + _eliminations).is_empty()


func _create_marinade() -> Array[Node]:
	var sessions: Array[Node] = await _create_match(1)
	await _marinate(sessions)
	return sessions


## Everybody has the same station, and the host goes to rescue.
func _marinate(sessions: Array[Node]) -> void:
	for session: Node in sessions:
		_interaction(session).begin(self, func(id: int) -> PlayerBase: return _bodies.get(id))
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()
	var chef: PlayerBase = _bodies[_id(sessions[1])]
	chef.position = _in_front_of(&"potato")
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _marinades.size() == 3)).is_true()
	_bodies[SessionLink.HOST_ID].position = _in_front_of(&"potato")
	for post: StationPost in _posts:
		post.rescue.hold_time = minf(post.rescue.hold_time, HOLD)


func _hold(session: Node, ingredient: StringName) -> void:
	var post: StationPost = _posts[GameConfig.CHARACTERS.find(ingredient) - 1]
	_interaction(session).press(post.rescue, post.seat_place() + Vector3.UP * 0.3, 1)


func _interaction(session: Node) -> InteractionLink:
	return session.get("interaction")


func _note_rescue(player_id: int, rescuer_id: int) -> void:
	_rescues.append([player_id, rescuer_id])
