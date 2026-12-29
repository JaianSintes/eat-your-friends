class_name TestItemReturns
extends GdUnitTestSuite
## When the objects go back to the level (GDD §7.4).

var _returns: ItemReturns


func before_test() -> void:
	_returns = ItemReturns.new()


func test_each_one_goes_back_once_when_its_time_is_over() -> void:
	_returns.wait(3, 5.0)
	_returns.wait(7, 60.0)
	assert_array(_returns.advance(4.9)).is_empty()
	assert_array(_returns.advance(0.2)).is_equal([3])
	assert_array(_returns.advance(54.0)).is_empty()
	assert_array(_returns.advance(1.0)).is_equal([7])
	assert_array(_returns.advance(100.0)).is_empty()


func test_who_takes_it_ends_the_wait() -> void:
	_returns.wait(3, 5.0)
	_returns.wait(7, 5.0)
	_returns.forget(3)
	_returns.forget(4)
	assert_array(_returns.advance(6.0)).is_equal([7])


func test_a_new_wait_starts_again() -> void:
	_returns.wait(3, 5.0)
	_returns.advance(4.0)
	_returns.wait(3, 5.0)
	assert_array(_returns.advance(4.0)).is_empty()
	_returns.clear()
	assert_array(_returns.advance(9.0)).is_empty()
