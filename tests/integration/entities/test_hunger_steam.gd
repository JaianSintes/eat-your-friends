class_name TestHungerSteam
extends GdUnitTestSuite
## The steam of the chef says how hungry it is (GDD §5.4).

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")

var _chef: Chef


func before_test() -> void:
	_chef = auto_free(CHEF.instantiate())
	add_child(_chef)


func test_there_is_a_look_for_each_phase() -> void:
	for looks: Array[float] in [HungerSteam.SHARES, HungerSteam.SIZES, HungerSteam.SPEEDS]:
		assert_int(looks.size()).is_equal(HungerRules.PHASES.size())


func test_the_hungrier_the_more_steam() -> void:
	var last: Vector3 = Vector3.ZERO
	for phase: int in HungerRules.PHASES.size():
		_chef.hunger_phase = phase
		var now: Vector3 = _look()
		for part: int in 3:
			assert_float(now[part]).is_greater(last[part])
		assert_bool(_chef.steam.emitting).is_true()
		last = now
	assert_float(last.x).is_equal(1.0)


## Neither the chef nor who watches with its eyes.
func test_who_sees_with_its_eyes_does_not_see_it() -> void:
	assert_bool(_chef.steam.is_visible_in_tree()).is_true()
	_chef.set_watched(true)
	assert_bool(_chef.steam.is_visible_in_tree()).is_false()


func test_it_goes_down_with_who_crouches() -> void:
	_chef.steam._process(0.0)
	var standing: float = _chef.steam.position.y
	_chef.head().position.y -= 0.5
	_chef.steam._process(0.0)
	assert_float(_chef.steam.position.y).is_equal_approx(standing - 0.5, 0.001)


## How many puffs there are, how big they are and how fast they go.
func _look() -> Vector3:
	var puffs: ParticleProcessMaterial = _chef.steam.process_material
	return Vector3(_chef.steam.amount_ratio, puffs.scale_max, puffs.initial_velocity_max)
