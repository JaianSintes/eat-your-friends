class_name TestCaptureRules
extends GdUnitTestSuite
## Captures, marinating, rescues and eliminations (GDD §3.3 and §6).

const DURATION: float = 90.0
const STEP: float = 0.5
const MEAL: float = 3.0
const MUSHROOM: int = 2
const POTATO: int = 3
const CARROT: int = 4
const STEAK: int = 5
const LIMITS: Dictionary[int, int] = {MUSHROOM: 2, POTATO: 2, CARROT: 2, STEAK: 3}

var _rules: CaptureRules
var _eliminated: Dictionary[int, StringName]
var _eaten: Array[int] = []


func before_test() -> void:
	_start(LIMITS)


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


func test_it_marinates_when_its_dressing_is_complete_and_a_rescue_does_not_undo_it() -> void:
	var condiments: Array[StringName] = [&"salt", &"chili", &"honey"]
	_rules.dressings = Dressings.draw(7, [MUSHROOM, POTATO], condiments, 2)
	var recipe: Array[StringName] = _rules.dressings.recipe_of(MUSHROOM)
	assert_array(recipe).has_size(2)
	_marinate(MUSHROOM)
	_wait(DURATION * 2.0)
	assert_bool(_rules.dress(MUSHROOM, recipe[0])).is_true()
	assert_bool(_rules.dress(MUSHROOM, recipe[0])).is_false()
	assert_int(_rules.status_of(MUSHROOM)).is_equal(CaptureRules.Status.PLACED)
	assert_bool(_rules.dress(MUSHROOM, recipe[1])).is_true()
	assert_float(_rules.remaining_of(MUSHROOM)).is_equal(DURATION)
	assert_bool(_rules.rescue(MUSHROOM, POTATO)).is_true()
	_start({MUSHROOM: 3, POTATO: 2}, _rules.dressings)
	_marinate(MUSHROOM)
	_wait(DURATION)
	assert_int(_rules.status_of(MUSHROOM)).is_equal(CaptureRules.Status.READY)
	assert_dict(_eliminated).is_empty()
	assert_bool(_rules.rescue(MUSHROOM, POTATO)).is_true()


func test_the_chef_eats_a_dish_that_is_ready_and_whoever_it_has_in_its_arms() -> void:
	_rules = CaptureRules.new(DURATION, {MUSHROOM: 2, POTATO: 2, CARROT: 2}, MEAL)
	_rules.eaten.connect(_eaten.append)
	_marinate(MUSHROOM)
	assert_bool(_rules.eat(MUSHROOM)).is_false()
	_wait(DURATION)
	assert_bool(_rules.eat(MUSHROOM)).is_true()
	assert_int(_rules.status_of(MUSHROOM)).is_equal(CaptureRules.Status.ELIMINATED)
	assert_bool(_rules.grab(POTATO)).is_false()
	_wait(MEAL)
	_marinate(POTATO)
	# Nobody is free then: both are out, but only one can be eaten.
	_rules.grab(CARROT)
	assert_bool(_rules.is_anybody_in_play()).is_false()
	assert_bool(_rules.is_chef_eating()).is_true()
	assert_array(_eaten).is_equal([MUSHROOM, CARROT])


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


func test_who_disconnects_is_eliminated_free_or_captured() -> void:
	_marinate(MUSHROOM)
	_rules.grab(POTATO)
	for player_id: int in [MUSHROOM, POTATO, CARROT]:
		_rules.forget(player_id)
		assert_str(_eliminated[player_id]).is_equal(CaptureRules.DISCONNECTED)
	assert_int(_rules.carried()).is_equal(0)
	assert_float(_rules.remaining_of(MUSHROOM)).is_equal(0.0)
	assert_dict(_eliminated).has_size(3)


## Table of endings of GDD §3.3. The one of the last survivor belongs to its own rules.
func test_the_chef_wins_if_it_eliminates_everybody_who_does_not_escape() -> void:
	for escaped: int in LIMITS.size() + 1:
		_start(LIMITS)
		var player_ids: Array[int] = LIMITS.keys()
		for player_id: int in player_ids.slice(0, escaped):
			_rules.escape(player_id)
		for player_id: int in player_ids.slice(escaped):
			assert_bool(_rules.chef_wins()).is_false()
			_capture_until_it_is_out(player_id)
		assert_bool(_rules.is_anybody_in_play()).is_false()
		assert_bool(_rules.chef_wins()).is_equal(escaped < LIMITS.size())


func _start(limits: Dictionary[int, int], dressings: Dressings = Dressings.new()) -> void:
	_eliminated = {}
	_rules = CaptureRules.new(DURATION, limits)
	_rules.dressings = dressings
	_rules.eliminated.connect(func(id: int, reason: StringName) -> void: _eliminated[id] = reason)


func _marinate(player_id: int) -> void:
	_rules.grab(player_id)
	_rules.place()


## Somebody who is free rescues it each time.
func _capture_until_it_is_out(player_id: int) -> void:
	while _rules.is_in_play(player_id):
		_marinate(player_id)
		if not _rules.free_players().is_empty():
			_rules.rescue(player_id, _rules.free_players()[0])


func _wait(seconds: float) -> void:
	for _step: int in roundi(seconds / STEP):
		_rules.advance(STEP)
