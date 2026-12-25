class_name TestFallRules
extends GdUnitTestSuite
## Who is knocked down goes on rolling until it gets up (GDD §4.3).

const STEP: float = 1.0 / 60.0

var _dash: AbilityData = GameConfig.abilities[&"dash"]


func test_it_goes_all_its_metres_in_all_its_time() -> void:
	var fall: FallRules = _create(_dash.distance / _dash.duration)
	var all: float = _dash.push_distance + _dash.tumble_distance
	assert_float(fall.metres_at(0.0)).is_equal(0.0)
	assert_float(fall.metres_at(_dash.knockdown_duration)).is_equal_approx(all, 0.001)
	assert_float(fall.metres_at(_dash.knockdown_duration * 3.0)).is_equal_approx(all, 0.001)
	assert_float(fall.metres_at(_dash.knockdown_duration - 0.1)).is_less(all)


## Slower and slower, also from the push to the roll.
func test_it_always_brakes_and_never_in_a_jump() -> void:
	for speed: float in [_dash.distance / _dash.duration, 6.0]:
		var fall: FallRules = _create(speed)
		var last: float = speed
		for step: int in floori(_dash.knockdown_duration / STEP):
			var now: float = (
				(fall.metres_at((step + 1) * STEP) - fall.metres_at(step * STEP)) / STEP
			)
			assert_float(now).is_between(last - speed * 0.1, last + 0.001)
			last = now
		assert_float(last).is_between(0.0, 0.2)


## The push is a blow, and the roll is slow.
func test_the_push_is_short() -> void:
	var fall: FallRules = _create(_dash.distance / _dash.duration)
	assert_float(fall.metres_at(_dash.knockdown_duration * 0.35)).is_greater(_dash.push_distance)


func _create(speed: float) -> FallRules:
	return FallRules.new(
		_dash.push_distance, _dash.tumble_distance, speed, _dash.knockdown_duration
	)
