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


## Everybody walks at SPEED. Each packet can be late at random, always the same way.
func _receive(seconds: float, jitter: float) -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 7
	for index: int in roundi(seconds / STEP) + 1:
		var time: float = index * STEP
		_buffer.add(_state(time, time * SPEED), time + random.randf() * jitter)


func _state(time: float, x: float) -> MovementState:
	return MovementState.create(OTHER_CLOCK + time, Vector3(x, 0.0, 0.0), Vector2.ZERO, false)
