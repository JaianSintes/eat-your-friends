class_name TestHoldTable
extends GdUnitTestSuite

const BELL: StringName = &"bell"
const LEVER: StringName = &"lever"

var _table: HoldTable


func before_test() -> void:
	_table = HoldTable.new()


func test_it_finishes_after_the_whole_time() -> void:
	_table.start(2, BELL, 1, 1.0)
	assert_array(_table.advance(0.9)).is_empty()
	assert_array(_table.advance(0.2)).contains_exactly([2])


func test_who_lets_go_starts_from_zero() -> void:
	_table.start(2, BELL, 1, 1.0)
	_table.advance(0.9)
	_table.stop(2)
	assert_array(_table.advance(1.0)).is_empty()
	_table.start(2, BELL, 1, 1.0)
	assert_array(_table.advance(0.9)).is_empty()


func test_each_player_has_its_own_time_and_object() -> void:
	_table.start(2, BELL, 1, 1.0)
	_table.advance(0.5)
	_table.start(3, BELL, 1, 1.0)
	_table.start(4, LEVER, 1, 5.0)
	assert_array(_table.users_of(BELL)).contains_exactly_in_any_order([2, 3])
	assert_array(_table.advance(0.6)).contains_exactly([2])
	assert_str(_table.object_of(4)).is_equal(LEVER)
	assert_str(_table.object_of(9)).is_empty()


func test_changing_object_leaves_the_one_before() -> void:
	_table.start(2, BELL, 1, 1.0)
	_table.start(2, LEVER, 2, 1.0)
	assert_array(_table.users_of(BELL)).is_empty()
	assert_array(_table.players()).contains_exactly([2])
	assert_int(_table.press_of(2)).is_equal(2)
	_table.stop(2)
	assert_int(_table.press_of(2)).is_equal(0)


func test_it_knows_how_long_each_one_has_held() -> void:
	_table.start(2, BELL, 1, 1.0)
	_table.advance(0.3)
	assert_float(_table.elapsed_of(2)).is_equal_approx(0.3, 0.001)
	_table.stop(2)
	assert_float(_table.elapsed_of(2)).is_equal(0.0)
