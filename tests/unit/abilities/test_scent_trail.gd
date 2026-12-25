class_name TestScentTrail
extends GdUnitTestSuite
## What the host tells the chef of where an ingredient has been (GDD §5.3).

var _balance: BalanceConfig = GameConfig.balance
var _trail: ScentTrail


func before_test() -> void:
	_trail = ScentTrail.new()


## It runs along a line for 30 s, at 4 m/s.
func test_it_has_the_last_seconds_until_the_given_moment() -> void:
	_run(30.0)
	var places: PackedVector3Array = _trail.blurred(30.0, 28.0, 0.0)
	var blur: float = _balance.smell_trail_blur
	assert_float(places[0].z).is_between(4.0 * 15.0 - blur, 4.0 * 15.0 + blur + 0.1)
	assert_float(places[-1].z).is_between(4.0 * 28.0 - blur - 0.1, 4.0 * 28.0 + blur)
	assert_int(places.size()).is_equal(27)
	assert_int(_trail.blurred(30.0, 30.0, 0.0).size()).is_less_equal(ScentTrail.capacity())


## Never the exact place, and never to the same side: it is curved.
func test_it_is_moved_to_a_side_that_turns() -> void:
	_run(30.0)
	var sides: PackedFloat64Array = []
	var places: PackedVector3Array = _trail.blurred(30.0, 28.0, 0.0)
	for index: int in places.size():
		var real: Vector3 = Vector3.BACK * 4.0 * (15.0 + index * ScentTrail.STEP)
		assert_float(places[index].distance_to(real)).is_equal_approx(
			_balance.smell_trail_blur, 0.01
		)
		assert_float(places[index].y).is_equal_approx(0.0, 0.001)
		sides.append(places[index].z - real.z)
	sides.sort()
	assert_float(sides[-1] - sides[0]).is_greater(_balance.smell_trail_blur)


func test_each_smell_can_move_it_to_another_side() -> void:
	_run(30.0)
	var one: Vector3 = _trail.blurred(30.0, 28.0, 0.0)[0]
	var other: Vector3 = _trail.blurred(30.0, 28.0, PI)[0]
	assert_float(one.distance_to(other)).is_equal_approx(_balance.smell_trail_blur * 2.0, 0.01)


func test_without_time_before_it_is_empty() -> void:
	assert_array(_trail.blurred(1.0, 1.0, 0.0)).is_empty()
	_run(1.0)
	assert_array(_trail.blurred(1.0, -1.0, 0.0)).is_empty()


func _run(seconds: float) -> void:
	for step: int in roundi(seconds * 60.0) + 1:
		_trail.add(Vector3.BACK * 4.0 * step / 60.0, step / 60.0)
