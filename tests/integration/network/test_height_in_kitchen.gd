class_name TestHeightInKitchen
extends KitchenTestSuite
## The check of the height with a real body in the real level: what the keys can do is always
## valid, whatever the network does with the messages.


## From the boxes of the alley to the floor and back, jumping all the time.
func test_no_movement_of_the_keys_is_corrected() -> void:
	await _start(Vector3(20.0, 0.95, 38.0))
	assert_int(await _count_rejected(0.0, 0.0)).is_equal(0)
	assert_float(_highest).is_greater(1.5)


func test_nor_with_messages_that_arrive_late_or_never() -> void:
	await _start(Vector3(21.0, 0.95, 38.0))
	assert_int(await _count_rejected(0.15, 0.1)).is_equal(0)
	assert_float(_highest).is_greater(1.5)


## Walking against the edges: boxes, ramps, the stage and the dock.
func test_the_edges_hold_the_body() -> void:
	for start: Vector3 in [Vector3(21, 1.0, 8.5), Vector3(3, 0.6, 3.0), Vector3(15.2, 0.75, 31.5)]:
		await _start(start)
		var checked: int = 0
		for step: int in 240:
			_keys.keys.direction = Vector2(0.0, 0.3)
			_keys.turn(Vector2(0.03, 0.0))
			await get_tree().physics_frame
			if step > 5 and _player.is_on_floor():
				checked += 1
				(
					assert_bool(_is_held_at(_player.global_position))
					. override_failure_message("not held at %s" % _player.global_position)
					. is_true()
				)
		assert_int(checked).is_greater(100)


## It jumps over a box of the storage and stays between it and the wall, held by its sides. There
## is room for the body there, so the wall is made thicker.
func test_what_holds_the_body_by_its_sides_counts() -> void:
	const WALL: float = 15.15
	const BOX: float = 15.75
	var thickness: float = BOX - WALL - _player.data.body_radius * 2.0
	var slab: LevelBlock = LevelBlock.new()
	slab.size = Vector3(2.0, 3.0, thickness)
	slab.position = Vector3(24.4, 0.0, WALL + thickness * 0.5)
	_level.add_child(slab)
	for x: float in [24.32, 24.39, 24.46]:
		await _start(Vector3(x, 0.0, 17.2))
		_keys.yaw = 0.0
		_keys.keys.direction = Vector2(0.0, 1.0)
		_keys.keys.wants_jump = true
		var checked: int = 0
		for _step: int in 200:
			await get_tree().physics_frame
			var place: Vector3 = _player.global_position
			if _player.is_on_floor() and place.y > 0.3:
				checked += 1
				(
					assert_bool(_is_held_at(place))
					. override_failure_message("not held at %s" % place)
					. is_true()
				)
		assert_int(checked).is_greater(60)


func test_a_wall_at_the_side_does_not_hold() -> void:
	await _start(Vector3(0.45, 0.0, 9.0))
	assert_bool(_is_held_at(Vector3(0.45, 0.0, 9.0))).is_true()
	for height: float in [0.5, 1.0, 2.0]:
		assert_bool(_is_held_at(Vector3(0.45, height, 9.0))).is_false()


## A bit inside a wall or a piece of furniture, the support would find it at any height.
func test_nobody_climbs_from_inside_something_solid() -> void:
	const STEP: float = 1.0 / 30.0
	# The wall of the dining room, one of its tables and a shelf of the storage.
	var starts: Array[Vector3] = [Vector3(0.45, 0, 9), Vector3(7, 0, 7.4), Vector3(22.5, 0, 26)]
	var into: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.LEFT]
	for index: int in starts.size():
		await _start(starts[index])
		for depth: int in range(0, 40, 2):
			var place: Vector3 = starts[index] + into[index] * depth * 0.01
			var sync: MovementSync = _player.sync
			var now: Array[float] = [0.0]
			sync.clock = func() -> float: return now[0]
			sync.start_checking(starts[index])
			var highest: float = 0.0
			for step: int in 120:
				now[0] += STEP
				var state: MovementState = MovementState.create(
					now[0], place + Vector3.UP * 0.05 * step, Vector2.ZERO, false
				)
				if not sync.find_problem(state).is_empty():
					# It would go back to the floor.
					break
				highest = state.position.y
			(
				assert_float(highest)
				. override_failure_message("%.2f m up from %s" % [highest, place])
				. is_less(_player.data.jump_height * GameConfig.balance.speed_tolerance + 0.3)
			)


## Modified clients, for 30 s and ignoring the corrections. Each pattern is a list of heights.
func test_nobody_stays_in_the_air() -> void:
	const START: Vector3 = Vector3(5.0, 0.0, 9.0)
	const MESSAGES: int = 900
	const LONGEST: float = 1.5
	var low_once: Array[float] = [0.62]
	for _index: int in 19:
		low_once.append(1.6)
	var patterns: Array[Array] = [[1.0], [0.6], [0.1], [0.6, 0.62], [0.1, 0.12], low_once]
	await _start(START)
	var sync: MovementSync = _player.sync
	var now: Array[float] = [0.0]
	sync.clock = func() -> float: return now[0]
	for pattern: Array in patterns:
		now[0] = 0.0
		sync.start_checking(START)
		var last_accepted: float = 0.0
		for message: int in MESSAGES:
			now[0] += 1.0 / MovementSync.SENDS_PER_SECOND
			var height: float = pattern[message % pattern.size()]
			var place: Vector3 = START + Vector3.UP * height
			var state: MovementState = MovementState.create(now[0], place, Vector2.ZERO, false)
			if sync.check(state):
				last_accepted = now[0]
		(
			assert_float(last_accepted)
			. override_failure_message("%s for %.1f s" % [pattern, last_accepted])
			. is_less(LONGEST)
		)


## The roofs and the walls would hold a body, but nobody reaches them. A box and the highest place
## of the level do count: during a cut, the player keeps on climbing.
func test_after_a_silence_only_what_can_be_reached_holds() -> void:
	const START: Vector3 = Vector3(5.0, 0.0, 9.0)
	const ROOF: float = 3.8
	await _start(START)
	var sync: MovementSync = _player.sync
	var now: Array[float] = [0.0]
	sync.clock = func() -> float: return now[0]
	var roof: Vector3 = Vector3(START.x, ROOF, START.z)
	assert_bool(_is_held_at(roof)).is_true()
	assert_bool(_player.probe.fits_at(roof)).is_true()
	for silence: float in [0.1, 0.5, 0.8, 1.0, 3.0, 10.0]:
		now[0] = 0.0
		sync.start_checking(START)
		var accepted: int = 0
		for message: int in 90:
			now[0] += silence if message == 0 else 1.0 / MovementSync.SENDS_PER_SECOND
			if sync.check(MovementState.create(now[0], roof, Vector2.ZERO, false)):
				accepted += 1
		(
			assert_int(accepted)
			. override_failure_message("%d on the roof after %.1f s" % [accepted, silence])
			. is_equal(0)
		)


func test_below_the_floor_there_is_no_ground() -> void:
	await _start(Vector3(5.0, 0.0, 9.0))
	assert_bool(_player.probe.is_over_ground(Vector3(5.0, 0.0, 9.0))).is_true()
	assert_bool(_player.probe.is_over_ground(Vector3(5.0, 3.0, 9.0))).is_true()
	assert_bool(_player.probe.is_over_ground(Vector3(5.0, -0.7, 9.0))).is_false()
	assert_bool(_player.probe.is_over_ground(Vector3(-5.0, 0.0, 9.0))).is_false()
