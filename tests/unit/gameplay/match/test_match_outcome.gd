class_name TestMatchOutcome
extends GdUnitTestSuite
## Who wins and how each player ends (GDD §3.3).

var _rules: CaptureRules


func before_test() -> void:
	_rules = CaptureRules.new(90.0, {1: 2, 3: 2, 4: 3, 5: 2})


func test_the_victories_are_the_ones_of_the_document() -> void:
	assert_array(MatchOutcome.VICTORIES).contains_exactly_in_any_order(
		[MatchOutcome.ESCAPED, MatchOutcome.SURVIVED, MatchOutcome.BANQUET]
	)
