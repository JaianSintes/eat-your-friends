class_name TestThrows
extends ItemTestSuite
## Throwing the objects, between several players (GDD §7.4).


func test_everybody_sees_it_fly_and_land_in_the_same_place() -> void:
	var sessions: Array[Node] = await _create_items(2)
	await _take(sessions, 1, SALT)
	await _throw(sessions[1], Vector3.FORWARD, 1.0)
	var is_flying: Callable = func() -> bool:
		return sessions.all(
			func(session: Node) -> bool: return _item(session, SALT).status == Item.Status.FLYING
		)
	assert_bool(await _until(is_flying)).is_true()
	assert_bool(await _until(func() -> bool: return _drops.size() == 2)).is_true()
	assert_int(_drops[0][1]).is_equal(_id(sessions[1]))
	var expected: float = GameConfig.balance.throw_max_distance / 3.0
	for session: Node in sessions:
		var place: Vector3 = _item(session, SALT).resting_place()
		assert_vector(place).is_equal_approx(Vector3(0.0, 0.0, -expected), Vector3.ONE * 0.3)
		assert_array(_slots(session, _id(sessions[1]))).is_empty()


## A modified client that says that it has held the key for longer.
func test_the_host_counts_the_charge() -> void:
	var sessions: Array[Node] = await _create_items(2)
	await _take(sessions, 1, SALT)
	await _throw(sessions[1], Vector3.FORWARD, 0.0, 3.0)
	assert_bool(await _until(func() -> bool: return _drops.size() == 2)).is_true()
	var balance: BalanceConfig = GameConfig.balance
	var farthest: float = 15.0 * balance.throw_latency_margin / balance.throw_charge_time
	assert_float(absf(_item(sessions[0], SALT).resting_place().z)).is_less(farthest + 0.3)


func test_with_the_rubber_band_in_another_slot_it_goes_farther() -> void:
	var sessions: Array[Node] = await _create_items(1)
	await _take(sessions, 0, BAND)
	await _take(sessions, 0, SALT)
	await _throw(sessions[0], Vector3.FORWARD, 9.0)
	assert_bool(await _until(func() -> bool: return _drops.size() == 1)).is_true()
	var farthest: float = GameConfig.balance.throw_max_distance_band
	assert_float(-_item(sessions[0], SALT).resting_place().z).is_equal_approx(farthest, 0.6)


## The band itself is not a sling.
func test_the_rubber_band_flies_as_the_rest() -> void:
	var sessions: Array[Node] = await _create_items(1)
	await _take(sessions, 0, BAND)
	await _throw(sessions[0], Vector3.FORWARD, 9.0)
	assert_bool(await _until(func() -> bool: return _drops.size() == 1)).is_true()
	var farthest: float = GameConfig.balance.throw_max_distance
	assert_float(-_item(sessions[0], BAND).resting_place().z).is_equal_approx(farthest, 0.5)


func test_a_wall_stops_it() -> void:
	var sessions: Array[Node] = await _create_items(1)
	await _take(sessions, 0, SALT)
	var wall: LevelBlock = auto_free(LevelBlock.new())
	wall.size = Vector3(6.0, 6.0, 0.2)
	wall.position = Vector3(0.0, 0.0, -4.0)
	add_child(wall)
	await _wait_for_the_host()
	await _throw(sessions[0], Vector3.FORWARD, 3.0)
	assert_bool(await _until(func() -> bool: return _drops.size() == 1)).is_true()
	assert_float(_item(sessions[0], SALT).resting_place().z).is_between(-3.9, -3.6)


## It touches the others, but not who throws it.
func test_it_stops_against_another_player() -> void:
	var sessions: Array[Node] = await _create_items(2)
	await _take(sessions, 0, SALT)
	_bodies[_id(sessions[1])].teleport(Vector3(0.0, 0.0, -3.0))
	await _wait_for_the_host()
	var struck: Array[int] = []
	_item(sessions[0], SALT).struck.connect(
		func(_place: Vector3, _normal: Vector3, player_id: int) -> void: struck.append(player_id)
	)
	await _throw(sessions[0], Vector3(0.0, -0.21, -1.0), 3.0)
	assert_bool(await _until(func() -> bool: return _drops.size() == 2)).is_true()
	assert_array(struck).is_equal([_id(sessions[1])])
	assert_float(_item(sessions[0], SALT).resting_place().z).is_between(-3.0, -2.4)


## What nobody could reach goes back too.
func test_out_of_the_level_it_goes_back() -> void:
	var sessions: Array[Node] = await _create_items(1)
	await _take(sessions, 0, SALT)
	_bodies[1].teleport(Vector3(0.0, 0.0, -95.0))
	await _wait_for_the_host()
	await _throw(sessions[0], Vector3.FORWARD, 3.0)
	_item(sessions[0], SALT)._flight.elapsed = Flight.LONGEST
	assert_bool(await _until(func() -> bool: return _drops.size() == 1)).is_true()
	_items(sessions[0])._physics_process(GameConfig.balance.item_respawn_delay + 0.1)
	await _wait_for_the_host()
	assert_vector(_item(sessions[0], SALT).resting_place()).is_equal(PLACES[SALT])
