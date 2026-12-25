class_name TestScentClouds
extends GdUnitTestSuite
## What the chef sees when it smells (GDD §5.3).

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")

var _chef: Chef
var _clouds: ScentClouds


func before_test() -> void:
	_chef = auto_free(CHEF.instantiate())
	add_child(_chef)
	_chef.set_physics_process(false)
	_clouds = _chef.scents


func test_the_newest_part_is_stronger() -> void:
	_show([_walk(10)])
	var last: int = _clouds.places.size() - 1
	assert_float(_clouds.strengths[last]).is_greater(_clouds.strengths[1] * 3.0)


## No holes in the way, and nothing in a straight line.
func test_it_is_a_cloud_and_not_a_line() -> void:
	_show([_walk(10)])
	var sides: PackedFloat64Array = []
	for index: int in range(1, _clouds.places.size()):
		var place: Vector3 = _clouds.places[index]
		assert_float(place.distance_to(_clouds.places[index - 1])).is_less(
			ScentClouds.SIZES.x + 1.0
		)
		sides.append(place.x)
	sides.sort()
	assert_float(sides[-1] - sides[0]).is_greater(ScentClouds.SCATTER)


## Somebody who has been moved has not walked through the middle.
func test_a_jump_leaves_nothing_on_its_way() -> void:
	_show([PackedVector3Array([Vector3.ZERO, Vector3.BACK * 20.0])])
	assert_int(_clouds.places.size()).is_equal(2)


## It went behind a wall and came back: nothing is drawn through the wall, and what it has done
## afterwards is still the strongest.
func test_a_cut_is_not_joined() -> void:
	var trail: PackedVector3Array = _walk(3)
	trail.append(ScentTrail.GAP)
	trail.append_array([Vector3(4.0, 0.0, 4.0), Vector3(6.0, 0.0, 4.0)])
	_show([trail])
	var strongest: float = 0.0
	for index: int in _clouds.places.size():
		var place: Vector3 = _clouds.places[index]
		assert_bool(place.is_finite()).is_true()
		assert_bool(place.x > 0.8 and place.x < 3.2).is_false()
		strongest = maxf(strongest, _clouds.strengths[index])
	assert_float(_clouds.strengths[-1]).is_equal(strongest)


## It has just come back: there is only one place after the cut.
func test_the_newest_part_is_the_strongest_just_after_a_cut() -> void:
	var trail: PackedVector3Array = _walk(3)
	trail.append_array([ScentTrail.GAP, Vector3(4.0, 0.0, 4.0)])
	_show([trail])
	var before_it: PackedFloat64Array = _clouds.strengths.slice(0, -1)
	before_it.sort()
	assert_float(_clouds.strengths[-1]).is_greater(before_it[-1])


## It comes back and stops: where it has got to is the strongest, and what it adds there standing
## still is weak.
func test_standing_still_after_a_cut_is_still_the_strongest_part() -> void:
	for still: int in range(2, 6):
		var trail: PackedVector3Array = _walk(10)
		trail.append(ScentTrail.GAP)
		for _step: int in still:
			trail.append(Vector3(4.0, 0.0, 18.0))
		_show([trail])
		var arrival: int = _clouds.strengths.size() - still
		var before_it: PackedFloat64Array = _clouds.strengths.slice(0, arrival)
		before_it.sort()
		assert_float(_clouds.strengths[arrival]).is_greater(before_it[-1])
		for strength: float in _clouds.strengths.slice(arrival + 1):
			assert_float(strength).is_less(ScentClouds.STRONGEST * 0.3)


func test_they_stay_in_the_level_and_then_vanish() -> void:
	_show([_walk(4), PackedVector3Array()])
	var place: Vector3 = _clouds.to_global(_clouds.places[0])
	_chef.position = Vector3(9.0, 0.0, 9.0)
	assert_vector(_clouds.to_global(_clouds.places[0])).is_equal(place)
	_clouds._process(1.9)
	assert_bool(_clouds.visible).is_true()
	_clouds._process(0.2)
	assert_bool(_clouds.visible).is_false()


func test_with_nobody_there_is_nothing() -> void:
	_show([_walk(4)])
	_show([])
	assert_int(_clouds.places.size()).is_equal(0)


func _show(trails: Array[PackedVector3Array]) -> void:
	_clouds.show_trails(trails, 2.0)


func _walk(steps: int) -> PackedVector3Array:
	var places: PackedVector3Array = []
	for step: int in steps:
		places.append(Vector3.BACK * 2.0 * step)
	return places
