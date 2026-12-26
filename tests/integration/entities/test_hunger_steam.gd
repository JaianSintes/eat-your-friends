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
	var last: float = 0.0
	for phase: int in HungerRules.PHASES.size():
		_chef.hunger_phase = phase
		assert_float(_chef.steam.amount_ratio).is_greater(last)
		assert_bool(_chef.steam.emitting).is_true()
		last = _chef.steam.amount_ratio
	assert_float(last).is_equal(1.0)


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
