class_name TestSnapshotBuffer
extends GdUnitTestSuite

const SPEED: float = 6.0
const STEP: float = 1.0 / 30.0
## The clock of the other machine started at another moment.
const OTHER_CLOCK: float = 500.0

var _buffer: SnapshotBuffer


func before_test() -> void:
	_buffer = SnapshotBuffer.new()


func test_without_states_there_is_nothing_to_show() -> void:
	assert_object(_buffer.sample(0.0)).is_null()


func test_it_shows_the_past_between_two_states() -> void:
	_receive(1.0, 0.0)
	var now: float = 0.95
	var expected: float = (now - SnapshotBuffer.DELAY) * SPEED
	assert_float(_buffer.sample(now).position.x).is_equal_approx(expected, 0.001)


func test_irregular_packets_do_not_cause_jumps() -> void:
	_receive(1.9, 0.05)
	var last: float = _buffer.sample(0.3).position.x
	for frame: int in range(1, 90):
		var place: float = _buffer.sample(0.3 + frame / 60.0).position.x
		assert_float(place - last).is_equal_approx(SPEED / 60.0, 0.01)
		last = place
	assert_int(_buffer.starved).is_equal(0)


## All the packets take 60 ms, until one takes 40.
func test_a_faster_packet_does_not_cause_a_jump() -> void:
	var last: float = NAN
	var fastest: float = 0.0
	var arrived: int = 0
	for frame: int in range(12, 120):
		var now: float = frame / 60.0
		while arrived * STEP + _way_of(arrived) <= now:
			var time: float = arrived * STEP
			_buffer.add(_state(time, time * SPEED), time + _way_of(arrived))
			arrived += 1
		var place: float = _buffer.sample(now).position.x
		if is_finite(last):
			fastest = maxf(fastest, (place - last) * 60.0)
		last = place
	assert_float(fastest).is_between(SPEED * 1.05, SPEED * (1.001 + SnapshotBuffer.CATCH_UP))
	assert_int(_buffer.starved).is_equal(0)
	# In the end it is as close as if the first one had been the fast one.
	var expected: float = (119 / 60.0 - 0.04 - SnapshotBuffer.DELAY) * SPEED
	assert_float(last).is_equal_approx(expected, 0.02)


func test_a_long_difference_is_corrected_at_once() -> void:
	_buffer.add(_state(0.0, 0.0), 1.0)
	_buffer.sample(1.0)
	for index: int in range(1, 31):
		_buffer.add(_state(index * STEP, index * STEP * SPEED), 1.0 + index * 0.001)
	var expected: float = (1.03 - 0.03 - SnapshotBuffer.DELAY) * SPEED
	assert_float(_buffer.sample(1.03).position.x).is_equal_approx(expected, 0.02)


## The states of that time are lost, but the player went on walking.
func test_after_a_short_cut_it_catches_up_little_by_little() -> void:
	var places: PackedFloat64Array = _places_with_a_cut(0.18)
	var fastest: float = 0.0
	for frame: int in range(1, places.size()):
		fastest = maxf(fastest, (places[frame] - places[frame - 1]) * 60.0)
	assert_int(_buffer.starved).is_greater(0)
	assert_float(fastest).is_between(SPEED * 1.05, SPEED * (1.001 + SnapshotBuffer.CATCH_UP))
	assert_float(places[-1]).is_equal_approx((3.0 - SnapshotBuffer.DELAY) * SPEED, 0.02)


func test_after_a_long_cut_it_jumps_to_its_place() -> void:
	var places: PackedFloat64Array = _places_with_a_cut(0.4)
	# Three frames after the first state that arrives.
	var frame: int = roundi(1.4 * 60.0) + 3
	var expected: float = (frame / 60.0 - SnapshotBuffer.DELAY) * SPEED
	assert_float(places[frame]).is_equal_approx(expected, 0.02)


func test_it_stops_in_the_last_state() -> void:
	_receive(1.0, 0.0)
	assert_float(_buffer.sample(9.0).position.x).is_equal_approx(SPEED, 0.001)
	assert_int(_buffer.starved).is_equal(1)


func test_old_and_repeated_states_are_ignored() -> void:
	_buffer.add(_state(1.0, 10.0), 1.0)
	_buffer.add(_state(0.5, 99.0), 1.1)
	_buffer.add(_state(1.0, 99.0), 1.2)
	assert_float(_buffer.sample(9.0).position.x).is_equal(10.0)


func test_the_view_turns_the_short_way() -> void:
	var from: MovementState = MovementState.create(0.0, Vector3.ZERO, Vector2(3.0, 0.0), false)
	var to: MovementState = MovementState.create(1.0, Vector3.ZERO, Vector2(-3.0, 0.0), true)
	assert_float(absf(from.blend(to, 0.5).look.x)).is_greater(3.0)


func test_the_light_changes_half_way() -> void:
	var from: MovementState = MovementState.create(0.0, Vector3.ZERO, Vector2.ZERO, false, false)
	var to: MovementState = MovementState.create(1.0, Vector3.ZERO, Vector2.ZERO, false, true)
	assert_bool(from.blend(to, 0.4).is_lit).is_false()
	assert_bool(from.blend(to, 0.6).is_lit).is_true()


func test_a_state_with_impossible_numbers_is_not_valid() -> void:
	assert_bool(_state(0.0, 1.0).is_valid()).is_true()
	assert_bool(_state(0.0, NAN).is_valid()).is_false()
	assert_bool(_state(INF, 0.0).is_valid()).is_false()


## What is shown in each frame of 3 s, when nothing arrives for `cut` seconds after the first.
func _places_with_a_cut(cut: float) -> PackedFloat64Array:
	var places: PackedFloat64Array = []
	var arrived: int = 0
	for frame: int in 181:
		var now: float = frame / 60.0
		while arrived * STEP <= now + 0.001:
			var time: float = arrived * STEP
			if time <= 1.0 or time >= 1.0 + cut:
				_buffer.add(_state(time, time * SPEED), time)
			arrived += 1
		places.append(_buffer.sample(now).position.x)
	return places


func _way_of(index: int) -> float:
	return 0.04 if index >= 20 else 0.06


## Everybody walks at SPEED. Each packet can be late at random, always the same way.
func _receive(seconds: float, jitter: float) -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 7
	for index: int in roundi(seconds / STEP) + 1:
		var time: float = index * STEP
		_buffer.add(_state(time, time * SPEED), time + random.randf() * jitter)


func _state(time: float, x: float) -> MovementState:
	return MovementState.create(OTHER_CLOCK + time, Vector3(x, 0.0, 0.0), Vector2.ZERO, false)
