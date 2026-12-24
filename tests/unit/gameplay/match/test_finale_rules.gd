class_name TestFinaleRules
extends GdUnitTestSuite
## When the last survivor starts and wins, and when the chef learns where they are (GDD §3.3).

var _balance: BalanceConfig = GameConfig.balance
var _rules: FinaleRules
var _heard: Array[String] = []


func before_test() -> void:
	_heard.clear()
	_rules = FinaleRules.new(_balance)
	_rules.survivor_started.connect(_heard.append.bind("started"))
	_rules.revealed.connect(_heard.append.bind("revealed"))
	_rules.survived.connect(_heard.append.bind("survived"))


func test_with_two_or_more_nothing_happens_until_the_exit_closes() -> void:
	_rules.advance(1000.0, 4, false)
	assert_array(_heard).is_empty()
	_rules.advance(1.0, 4, true)
	_rules.advance(_balance.exit_closed_reveal_interval - 0.1, 4, true)
	assert_array(_heard).is_empty()
	_rules.advance(0.2, 3, true)
	assert_array(_heard).is_equal(["revealed"])
	_rules.advance(_balance.exit_closed_reveal_interval, 2, true)
	assert_array(_heard).is_equal(["revealed", "revealed"])


func test_the_last_one_is_revealed_until_it_wins() -> void:
	_rules.advance(0.1, 1, false)
	assert_array(_heard).is_equal(["started"])
	var steps: int = roundi(_balance.last_survivor_duration)
	for second: int in steps - 1:
		_rules.advance(1.0, 1, false)
	assert_array(_heard).not_contains(["survived"])
	# At the end it wins: it is not revealed any more.
	_rules.advance(1.0, 1, false)
	assert_str(_heard[-1]).is_equal("survived")
	var reveals: int = (
		ceili(_balance.last_survivor_duration / _balance.last_survivor_reveal_interval) - 1
	)
	assert_int(_heard.count("revealed")).is_equal(reveals)
	assert_int(_heard.count("started")).is_equal(1)


## Its time starts again, whatever was left for the next reveal.
func test_the_last_one_starts_with_the_exit_closed_too() -> void:
	_rules.advance(1.0, 2, true)
	_rules.advance(_balance.exit_closed_reveal_interval - 0.1, 2, true)
	_rules.advance(0.1, 1, true)
	_rules.advance(_balance.last_survivor_reveal_interval - 0.1, 1, true)
	assert_array(_heard).is_equal(["started"])
	_rules.advance(0.2, 1, true)
	assert_array(_heard).is_equal(["started", "revealed"])


func test_without_anybody_in_play_nothing_happens() -> void:
	_rules.advance(0.1, 1, false)
	_rules.advance(1000.0, 0, true)
	assert_array(_heard).is_equal(["started"])
