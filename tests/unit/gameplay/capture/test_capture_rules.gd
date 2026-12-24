class_name TestCaptureRules
extends GdUnitTestSuite
## Captures, marinating, rescues and eliminations (GDD §3.3 and §6).

const DURATION: float = 90.0
const STEP: float = 0.5
const MUSHROOM: int = 2
const POTATO: int = 3
const CARROT: int = 4
const STEAK: int = 5
const CHEF: int = 1
const LIMITS: Dictionary[int, int] = {MUSHROOM: 2, POTATO: 2, CARROT: 2, STEAK: 3}

var _rules: CaptureRules
var _eliminated: Dictionary[int, StringName]


func before_test() -> void:
	_start(LIMITS)


func test_everybody_starts_free_and_without_captures() -> void:
	for player_id: int in LIMITS:
		assert_bool(_rules.is_free(player_id)).is_true()
		assert_int(_rules.captures_of(player_id)).is_equal(0)
	assert_int(_rules.carried()).is_equal(0)
	assert_bool(_rules.is_anybody_in_play()).is_true()
	assert_bool(_rules.chef_wins()).is_false()


func test_a_grabbed_one_is_carried_and_then_marinates() -> void:
	assert_bool(_rules.grab(MUSHROOM)).is_true()
	assert_int(_rules.carried()).is_equal(MUSHROOM)
	assert_int(_rules.captures_of(MUSHROOM)).is_equal(1)
	assert_float(_rules.remaining_of(MUSHROOM)).is_equal(0.0)
	assert_bool(_rules.place()).is_true()
	assert_int(_rules.carried()).is_equal(0)
	assert_int(_rules.status_of(MUSHROOM)).is_equal(CaptureRules.Status.MARINATING)
	assert_float(_rules.remaining_of(MUSHROOM)).is_equal(DURATION)
	assert_dict(_eliminated).is_empty()


func test_the_last_capture_of_each_one_eliminates_it_without_marinating() -> void:
	for player_id: int in [MUSHROOM, STEAK]:
		for capture: int in range(1, LIMITS[player_id]):
			_marinate(player_id)
			assert_dict(_eliminated).is_empty()
			assert_bool(_rules.rescue(player_id, CARROT)).is_true()
			assert_int(_rules.captures_of(player_id)).is_equal(capture)
		assert_bool(_rules.grab(player_id)).is_true()
		assert_dict(_eliminated).is_equal({player_id: CaptureRules.CAPTURES})
		assert_int(_rules.carried()).is_equal(0)
		assert_bool(_rules.place()).is_false()
		_eliminated.clear()


func test_the_chef_carries_only_one() -> void:
	_rules.grab(MUSHROOM)
	assert_bool(_rules.grab(POTATO)).is_false()
	assert_bool(_rules.is_free(POTATO)).is_true()
	assert_int(_rules.captures_of(POTATO)).is_equal(0)


func test_only_a_free_ingredient_can_be_grabbed() -> void:
	_marinate(MUSHROOM)
	_rules.forget(POTATO)
	for player_id: int in [MUSHROOM, POTATO, CHEF, 0]:
		assert_bool(_rules.grab(player_id)).is_false()
	assert_int(_rules.captures_of(MUSHROOM)).is_equal(1)


func test_without_a_rescue_it_is_eliminated_when_the_time_ends() -> void:
	_marinate(MUSHROOM)
	_wait(DURATION - STEP)
	assert_dict(_eliminated).is_empty()
	_wait(STEP)
	assert_dict(_eliminated).is_equal({MUSHROOM: CaptureRules.MARINATED})
	_wait(DURATION)
	assert_dict(_eliminated).has_size(1)


func test_the_time_does_not_pass_while_it_is_carried() -> void:
	_rules.grab(MUSHROOM)
	_wait(DURATION * 2.0)
	assert_int(_rules.carried()).is_equal(MUSHROOM)


func test_two_marinating_have_their_own_time() -> void:
	_marinate(MUSHROOM)
	_wait(30.0)
	_marinate(POTATO)
	_wait(DURATION - 30.0)
	assert_dict(_eliminated).is_equal({MUSHROOM: CaptureRules.MARINATED})
	assert_float(_rules.remaining_of(POTATO)).is_equal(30.0)
	# Both can also run out of it in the same step.
	_start(LIMITS)
	_marinate(MUSHROOM)
	_marinate(POTATO)
	_rules.advance(DURATION)
	assert_dict(_eliminated).is_equal(
		{MUSHROOM: CaptureRules.MARINATED, POTATO: CaptureRules.MARINATED}
	)


func test_each_capture_has_the_complete_time() -> void:
	_marinate(STEAK)
	_wait(80.0)
	_rules.rescue(STEAK, POTATO)
	assert_float(_rules.remaining_of(STEAK)).is_equal(0.0)
	_wait(DURATION)
	assert_bool(_rules.is_free(STEAK)).is_true()
	_marinate(STEAK)
	assert_float(_rules.remaining_of(STEAK)).is_equal(DURATION)


func test_only_a_free_ingredient_can_rescue() -> void:
	_marinate(MUSHROOM)
	_marinate(POTATO)
	_rules.forget(STEAK)
	for rescuer_id: int in [MUSHROOM, POTATO, STEAK, CHEF, 0]:
		assert_bool(_rules.rescue(MUSHROOM, rescuer_id)).is_false()
	assert_bool(_rules.rescue(MUSHROOM, CARROT)).is_true()


func test_only_who_is_marinating_can_be_rescued() -> void:
	_rules.grab(MUSHROOM)
	_rules.forget(POTATO)
	for player_id: int in [MUSHROOM, POTATO, STEAK, CHEF]:
		assert_bool(_rules.rescue(player_id, CARROT)).is_false()


func test_the_last_one_in_play_is_eliminated_with_any_number_of_captures() -> void:
	_start({MUSHROOM: 2, STEAK: 3})
	_rules.forget(MUSHROOM)
	_eliminated.clear()
	_rules.grab(STEAK)
	assert_dict(_eliminated).is_equal({STEAK: CaptureRules.NOBODY_FREE})
	assert_bool(_rules.is_anybody_in_play()).is_false()


func test_if_nobody_is_free_all_the_captured_ones_are_eliminated() -> void:
	_marinate(MUSHROOM)
	_marinate(POTATO)
	_marinate(CARROT)
	assert_dict(_eliminated).is_empty()
	_rules.grab(STEAK)
	assert_dict(_eliminated).has_size(4)
	(
		assert_array(_eliminated.values())
		. contains_exactly(
			[
				CaptureRules.NOBODY_FREE,
				CaptureRules.NOBODY_FREE,
				CaptureRules.NOBODY_FREE,
				CaptureRules.NOBODY_FREE,
			]
		)
	)


func test_the_last_free_one_can_be_lost_in_any_way() -> void:
	var ways: Dictionary[StringName, Callable] = {
		CaptureRules.CAPTURES: func() -> void: _rules.grab(POTATO),
		CaptureRules.DISCONNECTED: func() -> void: _rules.forget(POTATO),
		&"": func() -> void: _rules.escape(POTATO),
	}
	for reason: StringName in ways:
		_start({MUSHROOM: 2, POTATO: 2})
		_marinate(POTATO)
		_rules.rescue(POTATO, MUSHROOM)
		_marinate(MUSHROOM)
		ways[reason].call()
		var expected: Dictionary[int, StringName] = {MUSHROOM: CaptureRules.NOBODY_FREE}
		if not reason.is_empty():
			expected[POTATO] = reason
		assert_dict(_eliminated).is_equal(expected)


func test_who_disconnects_is_eliminated_free_or_captured() -> void:
	_marinate(MUSHROOM)
	_rules.grab(POTATO)
	for player_id: int in [MUSHROOM, POTATO, CARROT]:
		_rules.forget(player_id)
		assert_str(_eliminated[player_id]).is_equal(CaptureRules.DISCONNECTED)
	assert_int(_rules.carried()).is_equal(0)
	assert_float(_rules.remaining_of(MUSHROOM)).is_equal(0.0)
	assert_dict(_eliminated).has_size(3)


func test_who_leaves_after_the_end_changes_nothing() -> void:
	_rules.escape(MUSHROOM)
	_rules.forget(MUSHROOM)
	_rules.forget(CHEF)
	assert_dict(_eliminated).is_empty()
	assert_int(_rules.status_of(MUSHROOM)).is_equal(CaptureRules.Status.ESCAPED)
	_rules.forget(POTATO)
	_rules.forget(POTATO)
	assert_dict(_eliminated).has_size(1)


## Nor survive as the last one.
func test_only_a_free_ingredient_can_escape() -> void:
	_marinate(MUSHROOM)
	_rules.grab(POTATO)
	for player_id: int in [MUSHROOM, POTATO, CHEF]:
		assert_bool(_rules.escape(player_id)).is_false()
		assert_bool(_rules.survive(player_id)).is_false()
	assert_bool(_rules.survive(CARROT)).is_true()


## One elimination can cause others: who hears about the first already sees them all.
func test_the_rules_are_up_to_date_when_they_announce() -> void:
	var in_play: Array[bool] = []
	_start({MUSHROOM: 2, POTATO: 2})
	_marinate(MUSHROOM)
	_rules.eliminated.connect(
		func(_id: int, _reason: StringName) -> void: in_play.append(_rules.is_anybody_in_play())
	)
	_rules.forget(POTATO)
	assert_array(in_play).contains_exactly([false, false])


## Table of endings of GDD §3.3. The one of the last survivor belongs to its own rules.
func test_the_chef_wins_if_it_eliminates_everybody_who_does_not_escape() -> void:
	for escaped: int in LIMITS.size() + 1:
		_start(LIMITS)
		var player_ids: Array[int] = LIMITS.keys()
		for player_id: int in player_ids.slice(0, escaped):
			_rules.escape(player_id)
		for player_id: int in player_ids.slice(escaped):
			assert_bool(_rules.chef_wins()).is_false()
			_marinate(player_id)
			_wait(DURATION)
		assert_bool(_rules.is_anybody_in_play()).is_false()
		assert_bool(_rules.chef_wins()).is_equal(escaped < LIMITS.size())


func _start(limits: Dictionary[int, int]) -> void:
	_eliminated = {}
	_rules = CaptureRules.new(DURATION, limits)
	_rules.eliminated.connect(func(id: int, reason: StringName) -> void: _eliminated[id] = reason)


func _marinate(player_id: int) -> void:
	_rules.grab(player_id)
	_rules.place()


func _wait(seconds: float) -> void:
	for _step: int in roundi(seconds / STEP):
		_rules.advance(STEP)
