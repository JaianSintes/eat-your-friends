class_name TestMovementValidator
extends GdUnitTestSuite

const TOLERANCE: float = 1.25
const SPEED: float = 6.5
const STEP: float = 1.0 / 30.0
const DASH: float = 4.0

var _validator: MovementValidator
## Last valid place.
var _place: Vector3


func before_test() -> void:
	_validator = MovementValidator.new(TOLERANCE, Vector3.ZERO, 0.0)
	_place = Vector3.ZERO


func test_the_highest_speed_is_always_valid() -> void:
	assert_int(_walk(SPEED, SPEED, 5.0)).is_equal(0)


func test_up_to_the_tolerance_is_valid() -> void:
	assert_int(_walk(SPEED * 1.24, SPEED, 5.0)).is_equal(0)


func test_over_the_tolerance_is_not() -> void:
	assert_int(_walk(SPEED * 1.3, SPEED, 5.0)).is_greater(0)


func test_the_limit_depends_on_the_posture() -> void:
	assert_int(_walk(4.0, 2.0, 3.0)).is_greater(0)


func test_changing_posture_does_not_punish_the_past() -> void:
	assert_int(_walk(SPEED, SPEED, 2.0)).is_equal(0)
	var start: Vector3 = _place
	for index: int in range(1, 31):
		var target: Vector3 = start + Vector3.RIGHT * 2.0 * index * STEP
		assert_bool(_accept(target, 2.0, 2.0 + index * STEP)).is_true()


func test_a_jump_through_the_map_is_rejected_without_changes() -> void:
	assert_bool(_accept(Vector3.RIGHT * 20.0, SPEED, STEP)).is_false()
	# It still starts from there: this is too far from the place that was rejected.
	assert_bool(_accept(Vector3.LEFT * SPEED * STEP, SPEED, STEP)).is_true()


## Who jumps again after each rejection does not go further than who walks.
func test_the_rejections_give_no_advantage() -> void:
	const SECONDS: float = 5.0
	for jump: float in [1.0, 4.0, 8.0]:
		before_test()
		for index: int in range(1, roundi(SECONDS / STEP) + 1):
			var target: Vector3 = _place + Vector3.RIGHT * jump
			_accept(target, SPEED, index * STEP)
		assert_float(_place.x).is_less(SPEED * TOLERANCE * (SECONDS + 1.0))


func test_a_cut_in_the_connection_is_not_punished() -> void:
	assert_int(_walk(SPEED, SPEED, 2.0)).is_equal(0)
	var target: Vector3 = _place + Vector3.RIGHT * SPEED * 3.0
	assert_bool(_accept(target, SPEED, 5.0)).is_true()


func test_what_is_authorised_lets_it_go_those_metres_further() -> void:
	assert_int(_walk(SPEED, SPEED, 2.0)).is_equal(0)
	assert_bool(_accept(_place + Vector3.RIGHT * DASH * 1.5, SPEED, 2.0 + STEP)).is_false()
	_validator.grant(DASH, 3.0)
	assert_bool(_accept(_place + Vector3.RIGHT * DASH, SPEED, 2.0 + STEP)).is_true()
	var start: Vector3 = _place
	# It goes on running, and the dash is still in the last second.
	for index: int in range(1, 61):
		var target: Vector3 = start + Vector3.RIGHT * SPEED * index * STEP
		assert_bool(_accept(target, SPEED, 2.0 + STEP + index * STEP)).is_true()


## Who asks for a dash and runs with its metres wins those metres at most.
func test_it_is_spent_only_once() -> void:
	const SECONDS: float = 5.0
	var reached: Array[float] = []
	for metres: float in [0.0, DASH]:
		before_test()
		_validator.grant(metres, SECONDS)
		for index: int in range(1, roundi(SECONDS / STEP) + 1):
			for step: float in [1.0, 0.5, 0.25, 0.1, 0.05]:
				if _accept(_place + Vector3.RIGHT * step, SPEED, index * STEP):
					break
		reached.append(_place.x)
	assert_float(reached[1] - reached[0]).is_between(DASH * 0.5, DASH)


func test_it_expires() -> void:
	_validator.grant(DASH, 1.0)
	assert_int(_walk(SPEED, SPEED, 2.0)).is_equal(0)
	assert_bool(_accept(_place + Vector3.RIGHT * DASH, SPEED, 2.0 + STEP)).is_false()


func test_falling_has_no_limit() -> void:
	assert_bool(_accept(Vector3.DOWN * 50.0, SPEED, STEP)).is_true()


func _accept(target: Vector3, allowed: float, now: float) -> bool:
	var is_valid: bool = _validator.accept(target, allowed, now)
	if is_valid:
		_place = target
	return is_valid


## Movements rejected when walking in a straight line.
func _walk(speed: float, allowed: float, seconds: float) -> int:
	var rejected: int = 0
	for index: int in range(1, roundi(seconds / STEP) + 1):
		var target: Vector3 = Vector3.RIGHT * speed * index * STEP
		if not _accept(target, allowed, index * STEP):
			rejected += 1
	return rejected
