class_name TestDash
extends MovingAbilityTestSuite
## Dash of the steak (GDD §4.3) between two machines: how it moves.

const AHEAD: Vector3 = Vector3(0.0, 0.0, -2.0)
const ASIDE: Vector3 = Vector3(5.0, 0.0, 5.0)

var _dash: AbilityData = GameConfig.abilities[&"dash"]


func test_it_goes_its_distance_in_its_time() -> void:
	var sessions: Array[Node] = await _create_pair(&"steak", 0, ASIDE)
	_use(sessions[0])
	await _wait(1)
	var steps: int = 0
	while _state_of(sessions, 0) == &"UsingAbility":
		steps += 1
		await _wait(1)
	assert_float(_place(sessions, 0).z).is_equal_approx(-_dash.distance, 0.01)
	var seconds: float = float(steps) / Engine.physics_ticks_per_second
	assert_float(seconds).is_equal_approx(_dash.duration, 0.04)
	await _wait(LATER)
	assert_float(_place(sessions, 0).z).is_equal_approx(-_dash.distance, 0.01)
	assert_array(_ended).is_equal([[_id(sessions[0]), &"dash"], [_id(sessions[0]), &"dash"]])


## In a gap there is no room to stand up. The host and a client.
func test_who_is_in_a_gap_goes_on_crouched() -> void:
	_add_gap(-1.5)
	for steak: int in 2:
		var sessions: Array[Node] = await _create_pair(&"steak", steak, ASIDE)
		var body: PlayerBase = _body(sessions, steak)
		await _crouch_to(body, -1.4)
		# Without the key it goes on crouched, because there is no room.
		(body.input as FixedInput).keys.wants_crouch = false
		var start: float = body.global_position.z
		_use(sessions[steak])
		(
			assert_bool(
				await _until(func() -> bool: return _state_of(sessions, steak) == &"UsingAbility")
			)
			. is_true()
		)
		assert_bool(body.is_crouched).is_true()
		await _wait(LATER)
		assert_float(body.global_position.z).is_equal_approx(start - _dash.distance, 0.01)
		assert_float(body.global_position.y).is_equal_approx(0.0, 0.01)
		assert_bool(body.is_crouched).is_false()
		assert_int(_corrections(sessions)).is_equal(0)
		await _close(sessions)


## Off a ledge, the jump is as late as without the dash.
func test_the_dash_does_not_give_more_time_to_jump() -> void:
	var sessions: Array[Node] = await _create_pair(&"steak", 0, ASIDE)
	var body: PlayerBase = _body(sessions, 0)
	_add_box(Vector3(2.0, 1.0, 2.0), Vector3(10.0, 0.5, 0.0))
	await _wait(1)
	body.teleport(Vector3(10.0, 1.0, 0.0))
	await _wait(5)
	_use(sessions[0])
	await _wait(1)
	while _state_of(sessions, 0) == &"UsingAbility":
		await _wait(1)
	var height: float = body.global_position.y
	(body.input as FixedInput).keys.wants_jump = true
	await _wait(3)
	assert_float(body.global_position.y).is_less(height)


func test_a_wall_stops_both() -> void:
	const WALL: float = -3.0
	_add_box(Vector3(6.0, 3.0, 1.0), Vector3(0.0, 1.5, WALL - 0.5))
	var sessions: Array[Node] = await _create_pair(&"steak", 1, AHEAD)
	_use(sessions[1])
	await _wait(LATER)
	for player: int in 2:
		var radius: float = _body(sessions, player).data.body_radius
		assert_float(_place(sessions, player).z).is_equal_approx(WALL + radius, 0.05)
	assert_int(_corrections(sessions)).is_equal(0)


## It jumps and dashes with the key to crouch, and lets it go before landing.
func test_who_dashes_in_the_air_stands_up() -> void:
	for steak: int in 2:
		var sessions: Array[Node] = await _create_pair(&"steak", steak, ASIDE)
		var body: PlayerBase = _body(sessions, steak)
		(body.input as FixedInput).keys.wants_jump = true
		await _wait(8)
		(body.input as FixedInput).keys.wants_crouch = true
		await _wait(1)
		_use(sessions[steak])
		assert_bool(await _until(func() -> bool: return body.is_crouched)).is_true()
		await _assert_it_lands_standing(body)
		assert_int(_corrections(sessions)).is_equal(0)
		await _close(sessions)


## In the same step the chef stops it and it lets the key go.
func test_who_is_stopped_while_it_lets_the_key_go_stands_up() -> void:
	var place: Vector3 = Vector3(0.0, 0.0, -2.5)
	var sessions: Array[Node] = await _create_pair(&"steak", 0, place, GameConfig.CHEF)
	var body: PlayerBase = _body(sessions, 0)
	var keys: PlayerIntent = (body.input as FixedInput).keys
	keys.wants_crouch = true
	await _wait(1)
	_use(sessions[0])
	var speed: float = _dash.distance / _dash.duration
	var step: Vector3 = Vector3.FORWARD * speed / Engine.physics_ticks_per_second
	var is_stopped: Callable = func() -> bool:
		return body.is_crouched and body.probe.is_somebody_ahead(step)
	assert_bool(await _until(is_stopped)).is_true()
	keys.wants_crouch = false
	await _wait(2)
	assert_str(_state_of(sessions, 0)).is_equal(&"Idle")
	assert_bool(body.is_crouched).is_false()


## Its hiding place is still in the way of the dash.
func test_who_hides_in_some_furniture_is_not_pushed() -> void:
	var ahead: Vector3 = Vector3(0.0, 0.0, -2.0)
	var sessions: Array[Node] = await _create_pair(&"steak", 1, ahead)
	_hide(sessions, 0, ahead, false)
	_use(sessions[1])
	await _wait(LATER)
	assert_float(_place(sessions, 1).z).is_equal_approx(-_dash.distance, 0.01)
	assert_vector(_place(sessions, 0)).is_equal_approx(ahead, Vector3.ONE * 0.01)
