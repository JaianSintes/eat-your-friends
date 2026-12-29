class_name TestDashPush
extends MovingAbilityTestSuite
## Dash of the steak (GDD §4.3) between two machines: who is pushed, and who is not.

const AHEAD: Vector3 = Vector3(0.0, 0.0, -2.0)
const ASIDE: Vector3 = Vector3(5.0, 0.0, 5.0)
const RIGHT: float = -PI * 0.5

## Metres from the chef to who is against it.
var _touching: float = (
	GameConfig.characters[GameConfig.CHEF].body_radius
	+ GameConfig.characters[GameConfig.INGREDIENT].body_radius
)

var _dash: AbilityData = GameConfig.abilities[&"dash"]
## Metres of the push and of what it rolls after it.
var _all: float = _dash.push_distance + _dash.tumble_distance


func after_test() -> void:
	Engine.max_fps = 0
	super()


## The steak is the host, and then a client.
func test_it_pushes_who_it_goes_through_and_nobody_is_corrected() -> void:
	for steak: int in 2:
		var sessions: Array[Node] = await _create_pair(&"steak", steak, AHEAD)
		_use(sessions[steak])
		await _wait(UP_AGAIN)
		assert_float(_place(sessions, steak).z).is_equal_approx(-_dash.distance, 0.01)
		assert_float(_place(sessions, 1 - steak).z).is_equal_approx(AHEAD.z - _all, 0.01)
		assert_float(_place(sessions, 1 - steak).x).is_equal_approx(0.0, 0.01)
		assert_int(_corrections(sessions)).is_equal(0)
		assert_str(_state_of(sessions, 1 - steak)).is_equal(&"Idle")
		await _close(sessions)


## The host and a client, also with several physics steps in each frame.
func test_only_the_dash_pushes_and_not_who_runs_after_it() -> void:
	const CASES: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 30), Vector2i(1, 30), Vector2i(0, 45)
	]
	for case: Vector2i in CASES:
		var steak_index: int = case.x
		Engine.max_fps = case.y
		var potato: Vector3 = Vector3(4.0, 0.0, -2.0)
		var sessions: Array[Node] = await _create_pair(&"steak", steak_index, potato)
		var steak: PlayerBase = _body(sessions, steak_index)
		steak.input.yaw = RIGHT
		_use(sessions[steak_index])
		assert_bool(await _until(func() -> bool: return steak.global_position.x > 3.9)).is_true()
		steak.input.yaw = 0.0
		(steak.input as FixedInput).keys.direction = Vector2(0.0, 1.0)
		(steak.input as FixedInput).keys.wants_sprint = true
		await _wait(LATER)
		assert_float(steak.global_position.z).is_less(potato.z - 1.0)
		(
			assert_vector(_place(sessions, 1 - steak_index))
			. override_failure_message(str(case))
			. is_equal_approx(potato, Vector3.ONE * 0.01)
		)
		assert_int(_corrections(sessions)).is_equal(0)
		await _close(sessions)


## Few frames do not hide the dash either.
func test_it_pushes_with_few_frames_too() -> void:
	for steak: int in 2:
		Engine.max_fps = 30
		var sessions: Array[Node] = await _create_pair(&"steak", steak, AHEAD)
		_use(sessions[steak])
		await _wait(UP_AGAIN)
		assert_float(_place(sessions, 1 - steak).z).is_equal_approx(AHEAD.z - _all, 0.01)
		await _close(sessions)


## The dash can stop between two messages, and then the last one looks slower.
func test_it_pushes_who_is_at_its_end() -> void:
	var touching: float = GameConfig.characters[&"steak"].body_radius * 2.0
	var end: Vector3 = Vector3(0.0, 0.0, -_dash.distance - touching + 0.05)
	for steak: int in 2:
		for steps: int in 3:
			var sessions: Array[Node] = await _create_pair(&"steak", steak, end)
			await _wait(steps)
			_use(sessions[steak])
			await _wait(UP_AGAIN)
			(
				assert_float(_place(sessions, 1 - steak).z)
				. override_failure_message("steak %s, after %s steps" % [steak, steps])
				. is_equal_approx(end.z - _all, 0.01)
			)
			assert_int(_corrections(sessions)).is_equal(0)
			await _close(sessions)


## A gap that it reaches when it would be in the air if it rose, and then also one beside it.
func test_who_is_pushed_into_a_gap_goes_on_crouched() -> void:
	for gap: float in [-3.9, -2.9]:
		_add_gap(gap)
		for steak: int in 2:
			var sessions: Array[Node] = await _create_pair(&"steak", steak, AHEAD)
			(_body(sessions, 1 - steak).input as FixedInput).keys.wants_crouch = true
			await _wait(20)
			_use(sessions[steak])
			await _wait(UP_AGAIN)
			(
				assert_float(_place(sessions, 1 - steak).z)
				. override_failure_message("gap %s, steak %s" % [gap, steak])
				. is_equal_approx(AHEAD.z - _all, 0.01)
			)
			assert_int(_corrections(sessions)).is_equal(0)
			await _close(sessions)


## The host has finished the match, and a client is still dashing.
func test_the_end_of_the_match_stops_the_pushes() -> void:
	var sessions: Array[Node] = await _create_pair(&"steak", 1, AHEAD)
	_use(sessions[1])
	await _until(func() -> bool: return _state_of(sessions, 1) == &"UsingAbility")
	_services(sessions[0]).capture.finish()
	await _wait(LATER)
	assert_float(_place(sessions, 1).z).is_equal_approx(-_dash.distance, 0.01)
	assert_vector(_place(sessions, 0)).is_equal_approx(AHEAD, Vector3.ONE * 0.01)
	var shown: PlayerBase = _bodies[sessions[0]][_id(sessions[1])]
	assert_bool(shown.ability.is_physics_processing()).is_false()


## Crouched, the limit of the host is much lower than the push.
func test_who_goes_crouched_is_not_corrected_either() -> void:
	var sessions: Array[Node] = await _create_pair(&"steak", 0, AHEAD)
	var keys: PlayerIntent = (_body(sessions, 1).input as FixedInput).keys
	keys.wants_crouch = true
	keys.direction = Vector2(0.0, 1.0)
	await _wait(60)
	_body(sessions, 0).teleport(_place(sessions, 1) + Vector3.BACK)
	var start: float = _place(sessions, 1).z
	_use(sessions[0])
	await _wait(LATER + UP_AGAIN)
	assert_float(_place(sessions, 1).z).is_less(start - _all - 0.5)
	assert_int(_corrections(sessions)).is_equal(0)


func test_who_is_higher_is_not_pushed() -> void:
	var above: Vector3 = Vector3(0.0, 1.5, -2.0)
	_add_box(Vector3(2.0, 0.1, 2.0), above + Vector3.DOWN * 0.05)
	var sessions: Array[Node] = await _create_pair(&"steak", 1, above)
	_use(sessions[1])
	await _wait(LATER)
	assert_float(_place(sessions, 1).z).is_equal_approx(-_dash.distance, 0.01)
	assert_vector(_place(sessions, 0)).is_equal_approx(above, Vector3.ONE * 0.02)


## Crouched, beside a table with somebody on its edge.
func test_who_dashes_crouched_passes_below() -> void:
	for steak: int in 2:
		_add_box(Vector3(2.0, 0.9, 2.0), Vector3(1.35, 0.45, -2.0))
		var above: Vector3 = Vector3(0.45, 0.9, -2.0)
		var sessions: Array[Node] = await _create_pair(&"steak", steak, above)
		(_body(sessions, steak).input as FixedInput).keys.wants_crouch = true
		await _wait(10)
		_use(sessions[steak])
		await _wait(LATER)
		assert_float(_place(sessions, steak).z).is_equal_approx(-_dash.distance, 0.01)
		assert_vector(_place(sessions, 1 - steak)).is_equal_approx(above, Vector3.ONE * 0.02)
		await _close(sessions)


func test_a_captured_one_is_not_pushed() -> void:
	var sessions: Array[Node] = await _create_pair(&"steak", 1, AHEAD)
	var statuses: Dictionary = _services(sessions[0]).capture.rules.get("_statuses")
	statuses[_id(sessions[0])] = CaptureRules.Status.MARINATING
	_use(sessions[1])
	await _wait(LATER)
	assert_float(_place(sessions, 1).z).is_equal_approx(-_dash.distance, 0.01)
	assert_vector(_place(sessions, 0)).is_equal_approx(AHEAD, Vector3.ONE * 0.01)


func test_the_chef_stops_it_and_does_not_move() -> void:
	var place: Vector3 = Vector3(0.2, 0.0, -2.5)
	for steak: int in 2:
		var sessions: Array[Node] = await _create_pair(&"steak", steak, place, GameConfig.CHEF)
		_use(sessions[steak])
		await _wait(LATER)
		assert_float(_place(sessions, steak).distance_to(place)).is_between(
			_touching, _touching + 0.3
		)
		assert_vector(_place(sessions, 1 - steak)).is_equal_approx(place, Vector3.ONE * 0.01)
		assert_int(_corrections(sessions)).is_equal(0)
		await _close(sessions)


func test_the_chef_stops_who_is_pushed() -> void:
	var chef: Chef = auto_free(CHEF.instantiate())
	add_child(chef)
	chef.set_physics_process(false)
	chef.position = Vector3(0.0, 0.0, -4.0)
	var sessions: Array[Node] = await _create_pair(&"steak", 1, AHEAD)
	_use(sessions[1])
	await _wait(LATER)
	var distance: float = _place(sessions, 0).distance_to(chef.position)
	assert_float(distance).is_between(_touching - 0.02, _touching + 0.3)
	assert_float(_place(sessions, 0).x).is_equal_approx(0.0, 0.01)


## Near and far, with the host in each one of the three.
func test_who_is_pushed_against_the_chef_does_not_move_it() -> void:
	var cast: Array[StringName] = [&"steak", &"mushroom", GameConfig.CHEF]
	for first: int in cast.size():
		for gap: float in [_touching + 0.05, 2.0]:
			var pushed: Vector3 = Vector3(0.0, 0.0, -1.5)
			var chef: Vector3 = pushed + Vector3.FORWARD * gap
			var characters: Array[StringName] = []
			var places: Array[Vector3] = []
			for index: int in cast.size():
				var turn: int = (first + index) % cast.size()
				characters.append(cast[turn])
				places.append([Vector3.ZERO, pushed, chef][turn])
			var sessions: Array[Node] = await _create_cast(characters, places)
			_use(sessions[characters.find(&"steak")])
			await _wait(LATER)
			var message: String = "%s, %s m" % [characters, gap]
			(
				assert_vector(_place(sessions, characters.find(GameConfig.CHEF)))
				. override_failure_message(message)
				. is_equal_approx(chef, Vector3.ONE * 0.01)
			)
			var place: Vector3 = _place(sessions, characters.find(&"mushroom"))
			assert_float(place.distance_to(chef)).is_between(
				_touching - 0.02, maxf(gap, _touching + 0.25) + 0.01
			)
			assert_int(_corrections(sessions)).is_equal(0)
			await _close(sessions)


## Its jump to the arms of the chef is as fast as a dash. The host is the steak, and then not.
func test_a_grab_after_the_dash_pushes_nobody() -> void:
	var near: Vector3 = Vector3(0.52, 0.0, -4.5)
	var chef: Vector3 = Vector3(0.0, 0.0, -5.7)
	for steak: int in 2:
		var characters: Array[StringName] = [&"steak", &"mushroom", GameConfig.CHEF]
		var places: Array[Vector3] = [Vector3.ZERO, near, chef]
		if steak == 1:
			characters = [&"mushroom", &"steak", GameConfig.CHEF]
			places = [near, Vector3.ZERO, chef]
		var sessions: Array[Node] = await _create_cast(characters, places)
		_use(sessions[steak])
		await _wait(30)
		assert_vector(_place(sessions, 1 - steak)).is_equal_approx(near, Vector3.ONE * 0.01)
		_services(sessions[0]).capture.rules.grab(_id(sessions[steak]))
		await _wait(LATER)
		assert_float(_place(sessions, steak).distance_to(chef)).is_less(1.5)
		assert_vector(_place(sessions, 1 - steak)).is_equal_approx(near, Vector3.ONE * 0.01)
		await _close(sessions)


func test_wrong_pushes_change_nothing() -> void:
	var sessions: Array[Node] = await _create_pair(&"steak", 1, AHEAD)
	var link: AbilityLink = _services(sessions[0]).abilities
	var id: int = _id(sessions[0])
	link.notify_pushed(id, Vector3(NAN, 0.0, 0.0), 5.0)
	link.notify_pushed(12345, Vector3.RIGHT, 5.0)
	link.notify_pushed(id, Vector3.ZERO, 5.0)
	for speed: float in [0.0, -1.0, NAN, INF]:
		link.notify_pushed(id, Vector3.RIGHT, speed)
	link.finish()
	link.notify_pushed(id, Vector3.RIGHT, 5.0)
	await _wait(5)
	assert_vector(_place(sessions, 0)).is_equal_approx(AHEAD, Vector3.ONE * 0.01)


## Pushed while it jumps, with the key to crouch, that it lets go before landing.
func test_who_is_pushed_in_the_air_stands_up() -> void:
	for steak: int in 2:
		var sessions: Array[Node] = await _create_pair(&"steak", steak, AHEAD)
		var pushed: PlayerBase = _body(sessions, 1 - steak)
		_use(sessions[steak])
		# If it jumped before, it would already be over who dashes.
		await _wait(4)
		(pushed.input as FixedInput).keys.wants_jump = true
		(pushed.input as FixedInput).keys.wants_crouch = true
		assert_bool(await _until(func() -> bool: return pushed.knockdown.is_active())).is_true()
		assert_bool(pushed.is_on_floor()).is_false()
		(pushed.input as FixedInput).keys = PlayerIntent.new()
		await _wait(LATER)
		assert_float(pushed.global_position.y).is_equal_approx(0.0, 0.01)
		await _wait(UP_AGAIN)
		assert_bool(pushed.is_crouched).is_false()
		assert_str(_state_of(sessions, 1 - steak)).is_equal(&"Idle")
		assert_int(_corrections(sessions)).is_equal(0)
		await _close(sessions)
