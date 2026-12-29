class_name TestThrowRules
extends GdUnitTestSuite

const HEIGHT: float = 0.6

var _balance: BalanceConfig = GameConfig.balance


## In a straight line with the time (B3-D73).
func test_the_distance_grows_with_the_charge() -> void:
	var full: float = _balance.throw_charge_time
	assert_float(ThrowRules.distance_of(0.0, false, _balance)).is_equal(0.0)
	assert_float(ThrowRules.distance_of(full * 0.5, false, _balance)).is_equal_approx(
		_balance.throw_max_distance * 0.5, 0.001
	)
	for seconds: float in [full, full * 5.0]:
		assert_float(ThrowRules.distance_of(seconds, false, _balance)).is_equal(
			_balance.throw_max_distance
		)
	assert_float(ThrowRules.distance_of(-1.0, false, _balance)).is_equal(0.0)


func test_with_the_rubber_band_it_goes_farther() -> void:
	assert_float(ThrowRules.distance_of(_balance.throw_charge_time, true, _balance)).is_equal(
		_balance.throw_max_distance_band
	)


func test_looking_ahead_it_falls_at_that_distance() -> void:
	for distance: float in [1.0, 7.5, 15.0, 25.0]:
		for height: float in [0.4, HEIGHT, 2.0]:
			var landing: Vector3 = _land(Vector3.FORWARD, distance, height)
			assert_float(landing.x).is_equal_approx(0.0, 0.001)
			assert_float(-landing.z).is_equal_approx(distance, 0.05)


## Neither with the eyes on the floor nor on the ceiling does it go farther.
func test_nobody_throws_farther_than_its_distance() -> void:
	for degrees: int in range(-89, 90, 2):
		var look: Vector3 = Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(degrees))
		var landing: Vector3 = _land(look, 15.0, HEIGHT)
		(
			assert_float(Vector2(landing.x, landing.z).length())
			. override_failure_message(str(degrees))
			. is_less(15.0 * 1.35)
		)


func test_it_goes_where_its_player_looks() -> void:
	for yaw: float in [0.0, 1.0, PI, -2.0]:
		var look: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, yaw)
		var landing: Vector3 = _land(look, 10.0, HEIGHT)
		assert_vector(landing.normalized()).is_equal_approx(look, Vector3.ONE * 0.01)


func test_straight_up_or_down_it_does_not_fail() -> void:
	for look: Vector3 in [Vector3.UP, Vector3.DOWN]:
		var velocity: Vector3 = ThrowRules.velocity_of(look, 15.0, HEIGHT, _balance)
		assert_bool(velocity.is_finite()).is_true()
		assert_float(velocity.length()).is_less(40.0)


func test_without_charge_it_only_falls() -> void:
	var velocity: Vector3 = ThrowRules.velocity_of(Vector3.FORWARD, 0.0, HEIGHT, _balance)
	assert_vector(velocity).is_equal_approx(Vector3.ZERO, Vector3.ONE * 0.001)


## Where it touches a flat ground, from over the origin.
func _land(look: Vector3, distance: float, height: float) -> Vector3:
	var velocity: Vector3 = ThrowRules.velocity_of(look, distance, height, _balance)
	var gravity: float = _balance.item_gravity
	var rise: float = velocity.y
	var seconds: float = (rise + sqrt(rise * rise + 2.0 * gravity * height)) / gravity
	return Vector3(velocity.x, 0.0, velocity.z) * seconds
