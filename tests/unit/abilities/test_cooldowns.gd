class_name TestCooldowns
extends GdUnitTestSuite


func test_each_player_waits_its_own_time() -> void:
	var cooldowns: Cooldowns = Cooldowns.new()
	assert_float(cooldowns.left_of(1)).is_equal(0.0)
	cooldowns.start(1, 5.0)
	cooldowns.advance(2.0)
	cooldowns.start(2, 5.0)
	cooldowns.advance(2.0)
	assert_float(cooldowns.left_of(1)).is_equal_approx(1.0, 0.001)
	assert_float(cooldowns.left_of(2)).is_equal_approx(3.0, 0.001)
	cooldowns.advance(9.0)
	assert_float(cooldowns.left_of(1)).is_equal(0.0)
