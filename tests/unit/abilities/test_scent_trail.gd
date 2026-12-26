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
	var places: PackedVector3Array = _trail.blurred(30.0, 28.0, 0.0, _anywhere)
	var blur: float = _balance.smell_trail_blur
	assert_float(places[0].z).is_between(4.0 * 15.0 - blur, 4.0 * 15.0 + blur + 0.1)
	assert_float(places[-1].z).is_between(4.0 * 28.0 - blur - 0.1, 4.0 * 28.0 + blur)
	assert_int(places.size()).is_equal(27)
	assert_int(_trail.blurred(30.0, 30.0, 0.0, _anywhere).size()).is_less_equal(
		ScentTrail.capacity()
	)


## Never the exact place, and never to the same side: it is curved.
func test_it_is_moved_to_a_side_that_turns() -> void:
	_run(30.0)
	var sides: PackedFloat64Array = []
	var places: PackedVector3Array = _trail.blurred(30.0, 28.0, 0.0, _anywhere)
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
	var one: Vector3 = _trail.blurred(30.0, 28.0, 0.0, _anywhere)[0]
	var other: Vector3 = _trail.blurred(30.0, 28.0, PI, _anywhere)[0]
	assert_float(one.distance_to(other)).is_equal_approx(_balance.smell_trail_blur * 2.0, 0.01)


func test_without_time_before_it_is_empty() -> void:
	assert_array(_trail.blurred(1.0, 1.0, 0.0, _anywhere)).is_empty()
	_run(1.0)
	assert_array(_trail.blurred(1.0, -1.0, 0.0, _anywhere)).is_empty()


## In the middle it goes away, behind a wall for example, and it comes back.
func test_only_the_places_that_it_reaches_are_in_it() -> void:
	_run(30.0)
	var is_near: Callable = func(place: Vector3) -> bool: return place.z < 70.0 or place.z > 100.0
	var all: PackedVector3Array = _trail.blurred(30.0, 28.0, 0.0, _anywhere)
	var near: PackedVector3Array = _trail.blurred(30.0, 28.0, 0.0, is_near)
	assert_int(near.size()).is_between(1, all.size() - 1)
	# The order and the side of the others do not change.
	assert_vector(near[0]).is_equal(all[0])
	assert_vector(near[-1]).is_equal(all[-1])
	# One cut in the middle, and none at the ends.
	assert_int(near.count(ScentTrail.GAP)).is_equal(1)
	var cut: int = near.find(ScentTrail.GAP)
	assert_float(near[cut - 1].z).is_less(72.0)
	assert_float(near[cut + 1].z).is_greater(98.0)
	var is_far: Callable = func(place: Vector3) -> bool: return place.z > 80.0 and place.z < 90.0
	assert_int(_trail.blurred(30.0, 28.0, 0.0, is_far).count(ScentTrail.GAP)).is_equal(0)
	var nowhere: Callable = func(_place: Vector3) -> bool: return false
	assert_array(_trail.blurred(30.0, 28.0, 0.0, nowhere)).is_empty()


func _anywhere(_place: Vector3) -> bool:
	return true


func _run(seconds: float) -> void:
	for step: int in roundi(seconds * 60.0) + 1:
		_trail.add(Vector3.BACK * 4.0 * step / 60.0, step / 60.0)
