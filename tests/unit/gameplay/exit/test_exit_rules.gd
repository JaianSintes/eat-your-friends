class_name TestExitRules
extends GdUnitTestSuite
## The exit opens once and closes for ever (GDD §7.3).


func test_it_opens_for_a_while_and_closes_for_ever() -> void:
	var rules: ExitRules = ExitRules.new()
	assert_bool(rules.lets_out()).is_false()
	assert_bool(rules.advance(100.0)).is_false()
	assert_bool(rules.open(30.0)).is_true()
	assert_bool(rules.advance(29.9)).is_false()
	assert_bool(rules.lets_out()).is_true()
	assert_float(rules.remaining).is_equal_approx(0.1, 0.001)
	assert_bool(rules.advance(0.2)).is_true()
	assert_int(rules.status).is_equal(ExitRules.Status.CLOSED)
	# It says it only once.
	assert_bool(rules.advance(0.1)).is_false()
	assert_bool(rules.open(30.0)).is_false()
	assert_int(rules.status).is_equal(ExitRules.Status.CLOSED)


func test_opening_it_again_does_not_give_more_time() -> void:
	var rules: ExitRules = ExitRules.new()
	rules.open(30.0)
	rules.advance(20.0)
	assert_bool(rules.open(30.0)).is_false()
	assert_float(rules.remaining).is_equal(10.0)


func test_who_crossed_in_time_for_its_own_eyes_still_gets_out() -> void:
	var rules: ExitRules = ExitRules.new()
	rules.open(30.0)
	rules.advance(31.0)
	assert_bool(rules.lets_out()).is_true()
	rules.advance(ExitRules.LATE - 0.1)
	assert_bool(rules.lets_out()).is_true()
	rules.advance(0.2)
	assert_bool(rules.lets_out()).is_false()
