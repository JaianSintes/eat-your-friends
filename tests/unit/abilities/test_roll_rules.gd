class_name TestRollRules
extends GdUnitTestSuite

const STEP: float = 1.0 / 60.0

var _data: AbilityData = GameConfig.abilities[&"roll"]


func test_the_flat_and_the_gentle_slopes_do_not_pull() -> void:
	var velocity: Vector3 = Vector3.RIGHT * _data.flat_speed
	for degrees: float in [0.0, _data.slope_min_angle - 1.0]:
		assert_vector(_advance(velocity, degrees, 1.0)).is_equal_approx(velocity, _error())


func test_a_slope_pulls_downhill_up_to_the_limit() -> void:
	var start: Vector3 = Vector3.RIGHT * _data.flat_speed
	var pulled: Vector3 = _advance(start, _data.slope_min_angle, 0.5)
	assert_float(pulled.x).is_equal_approx(_data.flat_speed + _data.slope_acceleration * 0.5, 0.01)
	assert_float(_advance(start, 15.0, 3.0).x).is_equal_approx(_data.max_speed, 0.01)


func test_who_goes_uphill_ends_up_going_down() -> void:
	var start: Vector3 = Vector3.LEFT * _data.flat_speed
	assert_float(_advance(start, 15.0, 0.5).x).is_equal_approx(-2.0, 0.01)
	assert_float(_advance(start, 15.0, 1.5).x).is_equal_approx(4.0, 0.01)


func test_on_the_flat_it_goes_back_to_its_speed() -> void:
	var fast: Vector3 = Vector3.RIGHT * _data.max_speed
	assert_float(_advance(fast, 0.0, 0.5).x).is_equal_approx(7.0, 0.01)
	assert_float(_advance(fast, 0.0, 2.0).x).is_equal_approx(_data.flat_speed, 0.01)


func test_the_keys_turn_it_only_in_part() -> void:
	var velocity: Vector3 = Vector3.FORWARD * _data.max_speed
	assert_vector(RollRules.steer(velocity, Vector3.ZERO, _data)).is_equal(velocity)
	assert_vector(RollRules.steer(velocity, Vector3.FORWARD, _data)).is_equal_approx(
		velocity, _error()
	)
	var turned: Vector3 = RollRules.steer(velocity, Vector3.RIGHT, _data)
	assert_float(turned.x).is_equal_approx(_data.max_speed * _data.steering_factor, 0.01)
	assert_float(turned.z).is_less(-_data.max_speed * 0.7)


## Downhill is to the right.
func _advance(velocity: Vector3, degrees: float, seconds: float) -> Vector3:
	var normal: Vector3 = Vector3.UP.rotated(Vector3.FORWARD, deg_to_rad(degrees))
	for _step: int in roundi(seconds / STEP):
		velocity = RollRules.advance(velocity, normal, _data, STEP)
	return velocity


func _error() -> Vector3:
	return Vector3.ONE * 0.001
