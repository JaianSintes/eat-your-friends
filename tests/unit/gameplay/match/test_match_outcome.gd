class_name TestMatchOutcome
extends GdUnitTestSuite
## Who wins and how each player ends (GDD §3.3).

const CHARACTERS: Dictionary[int, StringName] = {
	1: &"mushroom", 2: &"chef", 3: &"potato", 4: &"steak", 5: &"carrot"
}

var _rules: CaptureRules


func before_test() -> void:
	_rules = CaptureRules.new(90.0, {1: 2, 3: 2, 4: 3, 5: 2})


func test_each_player_has_the_outcome_of_what_happened_to_it() -> void:
	_rules.escape(1)
	_rules.forget(3)
	_rules.grab(4)
	_rules.place()
	_rules.advance(90.0)
	_rules.grab(5)
	var expected: Dictionary[int, StringName] = {
		1: MatchOutcome.ESCAPED,
		2: MatchOutcome.BANQUET,
		3: MatchOutcome.DISCONNECTED,
		4: MatchOutcome.COOKED,
		5: MatchOutcome.COOKED,
	}
	assert_dict(MatchOutcome.find_all(CHARACTERS, _rules)).is_equal(expected)


func test_the_chef_stays_hungry_if_everybody_escapes() -> void:
	for player_id: int in [1, 3, 4, 5]:
		_rules.escape(player_id)
	var outcomes: Dictionary[int, StringName] = MatchOutcome.find_all(CHARACTERS, _rules)
	assert_str(outcomes[2]).is_equal(MatchOutcome.HUNGRY)
	assert_int(outcomes.values().count(MatchOutcome.ESCAPED)).is_equal(4)


## What happened first counts: leaving later does not change it.
func test_who_leaves_after_its_end_keeps_its_outcome() -> void:
	_rules.escape(1)
	_rules.grab(3)
	_rules.place()
	_rules.advance(90.0)
	_rules.forget(1)
	_rules.forget(3)
	var outcomes: Dictionary[int, StringName] = MatchOutcome.find_all(CHARACTERS, _rules)
	assert_str(outcomes[1]).is_equal(MatchOutcome.ESCAPED)
	assert_str(outcomes[3]).is_equal(MatchOutcome.COOKED)


## The host had not loaded the match yet, so its rules do not know that player.
func test_who_left_before_the_rules_existed_is_disconnected() -> void:
	_rules = CaptureRules.new(90.0, {1: 2})
	_rules.escape(1)
	var outcomes: Dictionary[int, StringName] = MatchOutcome.find_all(CHARACTERS, _rules)
	assert_str(outcomes[5]).is_equal(MatchOutcome.DISCONNECTED)
	# It counts as eliminated, also for the chef.
	assert_str(outcomes[2]).is_equal(MatchOutcome.BANQUET)


## The chef did not catch everybody, also if somebody left before the rules existed.
func test_with_a_survivor_the_chef_does_not_win() -> void:
	_rules.escape(1)
	_rules.forget(3)
	_rules.forget(4)
	assert_bool(_rules.survive(5)).is_true()
	assert_bool(_rules.is_anybody_in_play()).is_false()
	var outcomes: Dictionary[int, StringName] = MatchOutcome.find_all(CHARACTERS, _rules)
	assert_str(outcomes[5]).is_equal(MatchOutcome.SURVIVED)
	assert_str(outcomes[2]).is_equal(MatchOutcome.HUNGRY)
	_rules = CaptureRules.new(90.0, {5: 2})
	_rules.survive(5)
	outcomes = MatchOutcome.find_all(CHARACTERS, _rules)
	assert_str(outcomes[1]).is_equal(MatchOutcome.DISCONNECTED)
	assert_str(outcomes[2]).is_equal(MatchOutcome.HUNGRY)


## Also the steak, which has three captures.
func test_the_last_one_is_out_with_its_first_capture() -> void:
	for player_id: int in [1, 3, 5] as Array[int]:
		_rules.forget(player_id)
	_rules.grab(4)
	assert_int(_rules.status_of(4)).is_equal(CaptureRules.Status.ELIMINATED)
	assert_bool(_rules.survive(4)).is_false()
	assert_bool(_rules.chef_wins()).is_true()


func test_the_victories_are_the_ones_of_the_document() -> void:
	assert_array(MatchOutcome.VICTORIES).contains_exactly_in_any_order(
		[MatchOutcome.ESCAPED, MatchOutcome.SURVIVED, MatchOutcome.BANQUET]
	)
