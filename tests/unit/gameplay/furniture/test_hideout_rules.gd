class_name TestHideoutRules
extends GdUnitTestSuite
## What happens to the furniture when somebody uses it (GDD §7.5).

const CHEF: int = 1
const POTATO: int = 2
const CARROT: int = 3

var _rules: HideoutRules


func before_test() -> void:
	_rules = HideoutRules.new(3)


func test_anybody_opens_it_and_the_chef_closes_it() -> void:
	for player_id: int in [CHEF, POTATO]:
		_rules.use(1, player_id, player_id != CHEF)
		_check(1, true, HideoutRules.NOBODY)
		_rules.use(1, CHEF, false)
		_check(1, false, HideoutRules.NOBODY)
	_check(0, false, HideoutRules.NOBODY)


func test_who_fits_goes_in_and_closes_it() -> void:
	_rules.use(0, POTATO, true)
	_rules.use(0, POTATO, true)
	_check(0, false, POTATO)


func test_who_does_not_fit_closes_it() -> void:
	_rules.use(0, POTATO, true)
	_rules.use(0, CARROT, false)
	_check(0, false, HideoutRules.NOBODY)


## Who is inside goes on there, to be seen by everybody.
func test_only_one_fits() -> void:
	_hide(0, POTATO)
	_rules.use(0, CARROT, true)
	_check(0, true, POTATO)
	_rules.use(0, CARROT, true)
	_check(0, false, POTATO)


func test_who_comes_out_leaves_it_open() -> void:
	_hide(2, POTATO)
	assert_int(_rules.leave(CARROT)).is_equal(-1)
	assert_int(_rules.leave(HideoutRules.NOBODY)).is_equal(-1)
	assert_int(_rules.leave(POTATO)).is_equal(2)
	_check(2, true, HideoutRules.NOBODY)
	assert_int(_rules.leave(POTATO)).is_equal(-1)


## The chef has taken it out, or it has left the match.
func test_without_its_occupant_it_stays_as_it_was() -> void:
	for is_open: bool in [true, false]:
		_hide(1, POTATO)
		if is_open:
			_rules.use(1, CHEF, false)
		assert_int(_rules.empty(POTATO)).is_equal(1)
		_check(1, is_open, HideoutRules.NOBODY)
		if is_open:
			_rules.use(1, CHEF, false)


## A message can be late: nobody is in two places.
func test_nobody_is_in_two_pieces() -> void:
	_hide(0, POTATO)
	_hide(1, POTATO)
	_check(0, false, HideoutRules.NOBODY)
	_check(1, false, POTATO)


func _hide(index: int, player_id: int) -> void:
	_rules.use(index, player_id, true)
	_rules.use(index, player_id, true)


func _check(index: int, is_open: bool, occupant: int) -> void:
	assert_bool(_rules.is_open(index)).is_equal(is_open)
	assert_int(_rules.occupant_of(index)).is_equal(occupant)
