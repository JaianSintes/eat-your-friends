class_name TestSwitchPress
extends GdUnitTestSuite
## The time between the two switches (GDD §7.2).

const PLAYER: int = 7
const WINDOW: float = 3.0

var _press: SwitchPress


func before_test() -> void:
	_press = SwitchPress.new()


func test_without_a_press_nothing_runs_out() -> void:
	assert_bool(_press.is_pressed()).is_false()
	assert_bool(_press.advance(1000.0)).is_false()


func test_the_other_one_is_late_after_the_window_and_only_once() -> void:
	_press.press(PLAYER, WINDOW)
	assert_int(_press.presser_id).is_equal(PLAYER)
	# Right at the limit is still in time.
	assert_bool(_press.advance(WINDOW)).is_false()
	assert_bool(_press.advance(0.01)).is_true()
	assert_bool(_press.advance(1000.0)).is_false()
	# The host says when it goes back.
	assert_bool(_press.is_pressed()).is_true()
	_press.clear()
	assert_bool(_press.is_pressed()).is_false()


func test_once_both_are_in_it_stays_pressed() -> void:
	_press.press(PLAYER, WINDOW)
	_press.stop_waiting()
	assert_bool(_press.advance(1000.0)).is_false()
	assert_bool(_press.is_pressed()).is_true()


func test_after_going_back_the_window_is_whole_again() -> void:
	_press.press(PLAYER, WINDOW)
	_press.advance(WINDOW - 0.1)
	_press.clear()
	assert_bool(_press.advance(1000.0)).is_false()
	_press.press(PLAYER, WINDOW)
	assert_bool(_press.advance(WINDOW - 0.1)).is_false()
