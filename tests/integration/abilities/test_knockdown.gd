class_name TestKnockdown
extends MovingAbilityTestSuite
## Who is pushed by a Dash falls down, and for a while it can do nothing (GDD §4.3).

const AHEAD: Vector3 = Vector3(0.0, 0.0, -2.0)

var _dash: AbilityData = GameConfig.abilities[&"dash"]


## Everybody sees it on the floor for that time, and its keys do nothing.
func test_who_is_pushed_lies_there_and_cannot_move() -> void:
	for steak: int in 2:
		var sessions: Array[Node] = await _create_pair(&"steak", steak, AHEAD)
		var pushed: PlayerBase = _body(sessions, 1 - steak)
		var id: int = _id(sessions[1 - steak])
		var keys: PlayerIntent = (pushed.input as FixedInput).keys
		_use(sessions[steak])
		assert_bool(await _until(func() -> bool: return pushed.knockdown.is_active())).is_true()
		var start: int = Engine.get_physics_frames()
		keys.direction = Vector2(1.0, 0.0)
		keys.wants_jump = true
		await _wait(LATER)
		for session: Node in sessions:
			var body: PlayerBase = _bodies[session][id]
			assert_bool(body.visual.is_lying()).is_true()
			assert_bool(body.visual.is_limp()).is_true()
			assert_bool(body.is_crouched).is_true()
		# It has been pushed all the way, and it still rolls.
		var gone: float = AHEAD.z - pushed.global_position.z
		assert_float(gone).is_greater(_dash.push_distance)
		assert_float(gone).is_less(_dash.push_distance + _dash.tumble_distance - 0.05)
		assert_float(pushed.global_position.x).is_equal_approx(0.0, 0.01)
		assert_bool(pushed.interactor.is_active).is_false()
		assert_bool(await _until(func() -> bool: return pushed.global_position.x > 0.1)).is_true()
		var seconds: float = (
			(Engine.get_physics_frames() - start) / float(Engine.physics_ticks_per_second)
		)
		assert_float(seconds).is_between(
			_dash.knockdown_duration - 0.1, _dash.knockdown_duration + 0.2
		)
		await _wait(LATER)
		for session: Node in sessions:
			var body: PlayerBase = _bodies[session][id]
			assert_bool(body.visual.is_lying()).is_false()
			assert_bool(body.visual.is_limp()).is_false()
			assert_bool(body.is_crouched).is_false()
		assert_int(_corrections(sessions)).is_equal(0)
		await _close(sessions)


## But who was crouched only slides, also with room above.
func test_it_flies_a_bit() -> void:
	for is_crouched: bool in [false, true]:
		for steak: int in 2:
			var sessions: Array[Node] = await _create_pair(&"steak", steak, AHEAD)
			(_body(sessions, 1 - steak).input as FixedInput).keys.wants_crouch = is_crouched
			await _wait(20)
			var highest: float = 0.0
			_use(sessions[steak])
			for _step: int in LATER:
				await get_tree().physics_frame
				highest = maxf(highest, _place(sessions, 1 - steak).y)
			var expected: float = 0.0 if is_crouched else _dash.push_height
			assert_float(highest).is_equal_approx(expected, 0.05)
			assert_float(_place(sessions, 1 - steak).y).is_equal_approx(0.0, 0.01)
			await _close(sessions)


## The fuse falls with this event: `test_fuse.gd` has the rest.
func test_every_machine_says_that_it_is_knocked_down() -> void:
	var fallen: Array[int] = []
	var note: Callable = func(id: int) -> void: fallen.append(id)
	EventBus.ingredient_knocked_down.connect(note)
	for steak: int in 2:
		var sessions: Array[Node] = await _create_pair(&"steak", steak, AHEAD)
		var id: int = _id(sessions[1 - steak])
		_use(sessions[steak])
		await _wait(LATER)
		assert_array(fallen).is_equal([id, id])
		fallen.clear()
		await _close(sessions)
	EventBus.ingredient_knocked_down.disconnect(note)


func test_its_flashlight_goes_off() -> void:
	for steak: int in 2:
		var sessions: Array[Node] = await _create_pair(&"steak", steak, AHEAD)
		var id: int = _id(sessions[1 - steak])
		_body(sessions, 1 - steak).set_lit(true)
		await _wait(20)
		for session: Node in sessions:
			var body: PlayerBase = _bodies[session][id]
			assert_bool(body.is_lit()).is_true()
		_use(sessions[steak])
		await _wait(LATER)
		for session: Node in sessions:
			var body: PlayerBase = _bodies[session][id]
			assert_bool(body.is_lit()).is_false()
		await _close(sessions)


## Not even a modified client: the host knows it.
func test_who_is_down_uses_neither_objects_nor_its_ability() -> void:
	var sessions: Array[Node] = await _create_pair(&"steak", 0, AHEAD)
	_use(sessions[0])
	var shown: PlayerBase = _bodies[sessions[0]][_id(sessions[1])]
	assert_bool(await _until(func() -> bool: return shown.knockdown.is_active())).is_true()
	assert_str(InteractionRules.find_rejection(shown, null, Vector3.ZERO)).is_equal(
		InteractionRules.KNOCKED_DOWN
	)
	_use(sessions[1])
	await _wait(LATER)
	assert_bool(shown.is_disguised).is_false()
	await _wait(UP_AGAIN)
	_use(sessions[1])
	assert_bool(await _until(func() -> bool: return shown.is_disguised)).is_true()


## The chef can grab who is down, and in its arms it does not lie any more.
func test_who_is_down_can_be_grabbed() -> void:
	var characters: Array[StringName] = [GameConfig.CHEF, &"mushroom", &"steak"]
	var places: Array[Vector3] = [Vector3(1.0, 0.0, -5.5), AHEAD, Vector3.ZERO]
	var sessions: Array[Node] = await _create_cast(characters, places)
	var prey: PlayerBase = _body(sessions, 1)
	_use(sessions[2])
	assert_bool(await _until(func() -> bool: return prey.knockdown.is_active())).is_true()
	await _wait(LATER)
	var shown: PlayerBase = _bodies[sessions[0]][_id(sessions[1])]
	assert_str(GrabRules.find_problem(places[0], PI * 0.5, shown)).is_empty()
	for session: Node in sessions:
		_services(session).capture.notify_ingredient_grabbed(_id(sessions[1]), 1)
	await _wait(2)
	for session: Node in sessions:
		var body: PlayerBase = _bodies[session][_id(sessions[1])]
		assert_bool(body.captivity.is_active()).is_true()
		assert_bool(body.visual.is_lying()).is_false()
		assert_bool(body.visual.is_limp()).is_false()
	assert_str(_state_of(sessions, 1)).is_equal(Captivity.CARRIED)
