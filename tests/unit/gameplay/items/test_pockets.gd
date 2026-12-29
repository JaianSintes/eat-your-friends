class_name TestPockets
extends GdUnitTestSuite

var _pockets: Pockets


func before_test() -> void:
	_pockets = Pockets.new(3)


func test_it_starts_empty_with_the_first_slot() -> void:
	assert_int(_pockets.size()).is_equal(3)
	assert_int(_pockets.active).is_equal(0)
	assert_int(_pockets.in_hand()).is_equal(Pockets.NOTHING)
	assert_array(_pockets.all()).is_empty()


func test_what_is_taken_goes_to_the_hand() -> void:
	for number: int in [7, 8, 9]:
		assert_bool(_pockets.add(number)).is_true()
		assert_int(_pockets.in_hand()).is_equal(number)
	assert_array([_pockets.at(0), _pockets.at(1), _pockets.at(2)]).is_equal([7, 8, 9])


func test_an_empty_hand_is_filled_before_the_other_slots() -> void:
	_pockets.select(1)
	_pockets.add(7)
	assert_int(_pockets.at(1)).is_equal(7)
	assert_int(_pockets.active).is_equal(1)
	# The first free one.
	_pockets.add(8)
	assert_int(_pockets.at(0)).is_equal(8)
	assert_int(_pockets.active).is_equal(0)


func test_with_all_the_slots_full_nothing_more_fits() -> void:
	for number: int in [7, 8, 9]:
		_pockets.add(number)
	assert_bool(_pockets.has_room()).is_false()
	assert_bool(_pockets.add(10)).is_false()
	assert_array(_pockets.all()).contains_exactly_in_any_order([7, 8, 9])


func test_what_is_dropped_leaves_the_hand_empty() -> void:
	_pockets.add(7)
	_pockets.add(8)
	assert_bool(_pockets.remove(8)).is_true()
	assert_int(_pockets.in_hand()).is_equal(Pockets.NOTHING)
	assert_int(_pockets.active).is_equal(1)
	assert_bool(_pockets.remove(8)).is_false()
	assert_bool(_pockets.remove(Pockets.NOTHING)).is_false()
	assert_array(_pockets.all()).is_equal([7])


func test_the_one_in_the_hand_is_the_first_of_all() -> void:
	for number: int in [7, 8, 9]:
		_pockets.add(number)
	_pockets.select(1)
	assert_array(_pockets.all()).is_equal([8, 7, 9])


func test_only_its_own_slots_can_be_chosen() -> void:
	assert_bool(_pockets.select(2)).is_true()
	for wrong: int in [-1, 3]:
		assert_bool(_pockets.select(wrong)).is_false()
	assert_int(_pockets.active).is_equal(2)
