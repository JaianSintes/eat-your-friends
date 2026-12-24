class_name TestHungerRules
extends GdUnitTestSuite
## The phases of the hunger of the chef (GDD §5.4).

var _starts: PackedFloat64Array = GameConfig.balance.hunger_phase_start
var _reached: Array[int] = []
var _rules: HungerRules


func before_test() -> void:
	_reached.clear()
	_rules = HungerRules.new(_starts)
	_rules.phase_reached.connect(func(phase: int) -> void: _reached.append(phase))


func test_each_phase_is_told_once_at_its_time() -> void:
	_rules.advance(0.01)
	assert_array(_reached).is_equal([0])
	_rules.advance(_starts[1] - 0.02)
	assert_array(_reached).is_equal([0])
	_rules.advance(0.02)
	assert_array(_reached).is_equal([0, 1])
	_rules.advance(_starts[2] - _starts[1])
	assert_array(_reached).is_equal([0, 1, 2])
	_rules.advance(10_000.0)
	assert_array(_reached).is_equal([0, 1, 2])


## After a cut, none is skipped.
func test_two_phases_can_arrive_in_the_same_step() -> void:
	_rules.advance(_starts[2])
	assert_array(_reached).is_equal([0, 1, 2])


func test_there_is_a_name_for_each_phase() -> void:
	assert_int(HungerRules.PHASES.size()).is_equal(_starts.size())
	assert_int(GameConfig.balance.chef_speed_by_phase.size()).is_equal(_starts.size())
