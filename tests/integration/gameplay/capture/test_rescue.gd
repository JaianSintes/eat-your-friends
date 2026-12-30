class_name TestRescue
extends CaptureTestSuite
## Who is in a post is dressed, marinates and is rescued, over a real connection. The chef is the
## first client, who marinates is the second one, and the host is free.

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
	var rules: CaptureRules = _service(sessions[0]).rules
	rules.advance(GameConfig.balance.marinate_duration + 1.0)
	assert_array(_eliminations).is_empty()
	_bodies[_id(sessions[1])].position = target.position + Vector3.BACK
	_grabs.clear()
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()
	assert_array(_grabs[0]).is_equal([target_id, 2])


func test_everybody_sees_the_dressing_and_the_dish_that_can_still_be_rescued() -> void:
	var sessions: Array[Node] = await _create_match(1)
	for session: Node in sessions:
		_dressing(session).begin(_cast)
	await _place(sessions)
	var target_id: int = _id(sessions[2])
	assert_bool(await _until(_all_show.bind(sessions, CaptureRules.Status.PLACED))).is_true()
	var chef: PlayerBase = _bodies[_id(sessions[1])]
	var host: DressingLink = _dressing(sessions[0])
	assert_bool(host.dress(chef, &"tomato", Vector3.FORWARD)).is_false()
	for condiment: StringName in host.dressings.recipe_of(target_id):
		assert_array(_marinades).is_empty()
		assert_bool(host.dress(chef, condiment, Vector3.FORWARD)).is_true()
	assert_bool(await _until(func() -> bool: return _marinades.size() == 3)).is_true()
	assert_array(_dressing(sessions[2]).dressings.missing_of(target_id)).is_empty()
	_service(sessions[0]).rules.advance(GameConfig.balance.marinate_duration)
	assert_bool(await _until(_all_show.bind(sessions, CaptureRules.Status.READY))).is_true()
	assert_array(_eliminations).is_empty()
	_hold(sessions[0], &"potato")
	assert_bool(await _until(func() -> bool: return _rescues.size() == 3)).is_true()


func _create_marinade() -> Array[Node]:
	var sessions: Array[Node] = await _create_match(1)
	await _marinate(sessions)
	return sessions


func _marinate(sessions: Array[Node]) -> void:
	await _place(sessions)
	assert_bool(await _until(func() -> bool: return _marinades.size() == 3)).is_true()


## Everybody has the same station, and the host goes to rescue.
func _place(sessions: Array[Node]) -> void:
	for session: Node in sessions:
		_interaction(session).begin(self, func(id: int) -> PlayerBase: return _bodies.get(id))
	_press(sessions[1])
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()
	var chef: PlayerBase = _bodies[_id(sessions[1])]
	chef.position = _in_front_of(&"potato")
	_press(sessions[1])
	_bodies[SessionLink.HOST_ID].position = _in_front_of(&"potato")
	for post: StationPost in _posts:
		post.rescue.hold_time = minf(post.rescue.hold_time, HOLD)


func _all_show(sessions: Array[Node], status: CaptureRules.Status) -> bool:
	var target_id: int = _id(sessions[2])
	return sessions.all(
		func(session: Node) -> bool: return _service(session).status_of(target_id) == status
	)


func _dressing(session: Node) -> DressingLink:
	var services: MatchServices = session.get("services")
	return services.dressing


func _hold(session: Node, ingredient: StringName) -> void:
	var post: StationPost = _posts[GameConfig.CHARACTERS.find(ingredient) - 1]
	_interaction(session).press(post.rescue, post.seat_place() + Vector3.UP * 0.3, 1)


func _interaction(session: Node) -> InteractionLink:
	return session.get("interaction")


func _note_rescue(player_id: int, rescuer_id: int) -> void:
	_rescues.append([player_id, rescuer_id])
