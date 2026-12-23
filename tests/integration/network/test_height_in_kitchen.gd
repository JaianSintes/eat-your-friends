class_name TestHeightInKitchen
extends GdUnitTestSuite
## The check of the height with a real body in the real level: what the keys can do is always
## valid, whatever the network does with the messages.

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const STEPS_PER_MESSAGE: int = 2
## The steps are the same as in the game, but more of them fit in a second.
const HURRY: int = 8

var _level: Node3D
var _player: PlayerBase
var _keys: FixedInput
var _link: MovementLink
var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func before() -> void:
	Engine.time_scale = HURRY
	Engine.physics_ticks_per_second *= HURRY


func after() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second /= HURRY


func before_test() -> void:
	_level = auto_free(KITCHEN.instantiate())
	add_child(_level)
	_player = auto_free(PLAYER.instantiate())
	_keys = FixedInput.new()
	_link = auto_free(MovementLink.new())
	add_child(_link)
	_player.add_child(_keys)
	add_child(_player)
	_random.seed = 7


## From the boxes of the alley to the floor and back, jumping all the time.
func test_no_movement_of_the_keys_is_corrected() -> void:
	await _start(Vector3(20.0, 0.95, 38.0))
	assert_int(await _count_rejected(0.0, 0.0)).is_equal(0)


func test_nor_with_messages_that_arrive_late_or_never() -> void:
	await _start(Vector3(21.0, 0.95, 38.0))
	assert_int(await _count_rejected(0.15, 0.1)).is_equal(0)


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


func test_below_the_floor_there_is_no_ground() -> void:
	await _start(Vector3(5.0, 0.0, 9.0))
	assert_bool(_player.is_over_ground(Vector3(5.0, 0.0, 9.0))).is_true()
	assert_bool(_player.is_over_ground(Vector3(5.0, 3.0, 9.0))).is_true()
	assert_bool(_player.is_over_ground(Vector3(5.0, -0.7, 9.0))).is_false()
	assert_bool(_player.is_over_ground(Vector3(-5.0, 0.0, 9.0))).is_false()


func _is_held_at(place: Vector3) -> bool:
	return _player.distance_to_support(place, 0.1) == 0.0


func _start(place: Vector3) -> void:
	_player.teleport(place)
	if not _player.is_local:
		_player.start(1, _link, _keys)
	await get_tree().physics_frame
	await get_tree().physics_frame


## Presses keys at random and gives the validator what the host would receive.
func _count_rejected(jitter: float, loss: float) -> int:
	const STEPS: int = 900
	const STEP: float = 1.0 / 60.0
	var arrival: Array[float] = [0.0]
	_player.sync.clock = func() -> float: return arrival[0]
	_player.sync.start_checking(_player.global_position)
	var rejected: int = 0
	var highest: float = 0.0
	for step: int in STEPS:
		if step % 20 == 0:
			_keys.keys.direction = Vector2(_random.randf_range(-1.0, 1.0), 1.0)
			_keys.keys.wants_sprint = _random.randf() < 0.5
			_keys.keys.wants_crouch = _random.randf() < 0.2
			_keys.turn(Vector2(_random.randf_range(-1.5, 1.5), 0.0))
		_keys.keys.wants_jump = _random.randf() < 0.3
		await get_tree().physics_frame
		var place: Vector3 = _player.global_position
		highest = maxf(highest, place.y)
		if step % STEPS_PER_MESSAGE != 0 or _random.randf() < loss:
			continue
		# A late message arrives together with the next ones, in order.
		arrival[0] = maxf(arrival[0], step * STEP + _random.randf_range(0.0, jitter))
		if not _player.sync.find_problem(_player.state_at(step * STEP)).is_empty():
			rejected += 1
	assert_float(highest).is_greater(1.5)
	return rejected
