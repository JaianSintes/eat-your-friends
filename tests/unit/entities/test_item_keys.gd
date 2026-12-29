class_name TestItemKeys
extends GdUnitTestSuite
## What the keys of the objects ask for (GDD §7.4).

const STEP: float = 0.1

var _keys: ItemKeys
var _intent: PlayerIntent
## As [what, value], in order.
var _asked: Array[Array] = []


func before_test() -> void:
	_asked.clear()
	_intent = PlayerIntent.new()
	_keys = auto_free(ItemKeys.new())
	_keys.pockets = Pockets.new(3)
	_keys.slot_chosen.connect(func(slot: int) -> void: _asked.append([&"slot", slot]))
	_keys.dropped.connect(func() -> void: _asked.append([&"drop"]))
	_keys.charge_started.connect(func() -> void: _asked.append([&"charge"]))
	_keys.thrown.connect(func(seconds: float) -> void: _asked.append([&"throw", seconds]))


func test_a_number_chooses_its_slot() -> void:
	_intent.slot = 2
	_update()
	assert_array(_asked).is_equal([[&"slot", 1]])
	# The host has not said it yet, and that key is still there in the next step.
	_update()
	assert_array(_asked).has_size(1)


func test_the_slots_that_it_does_not_have_do_nothing() -> void:
	for slot: int in [1, 4, 5]:
		_intent.slot = slot
		_update()
	assert_array(_asked).is_empty()


func test_the_wheel_goes_round() -> void:
	_intent.slot_step = -1
	_update()
	assert_array(_asked).is_equal([[&"slot", 2]])
	_keys.pockets.select(2)
	_intent.slot_step = 1
	_update()
	assert_array(_asked[-1]).is_equal([&"slot", 0])


## Three notches before the host answers are three slots.
func test_the_wheel_does_not_wait_for_the_host() -> void:
	_intent.slot_step = 1
	for _notch: int in 3:
		_update()
	assert_array(_asked).is_equal([[&"slot", 1], [&"slot", 2], [&"slot", 0]])


func test_what_the_host_did_not_accept_can_be_asked_for_again() -> void:
	_intent.slot = 2
	_update()
	_update(ItemKeys.LONGEST_WAIT * 1.1)
	assert_array(_asked).is_equal([[&"slot", 1], [&"slot", 1]])


func test_without_anything_in_the_hand_nothing_is_dropped_or_thrown() -> void:
	_intent.wants_drop = true
	_hold_throw(1.0)
	assert_array(_asked).is_empty()
	_keys.pockets.add(7)
	_intent.wants_drop = true
	_update()
	assert_array(_asked).is_equal([[&"drop"]])


func test_letting_the_key_go_throws_with_the_time_that_it_was_held() -> void:
	_keys.pockets.add(7)
	_update()
	assert_float(_keys.charge()).is_equal(ItemKeys.NOT_CHARGING)
	_hold_throw(1.5)
	assert_array(_asked).is_equal([[&"charge"]])
	assert_float(_keys.charge()).is_equal_approx(0.5, 0.05)
	_intent.holds_throw = false
	_update()
	assert_float(_asked[1][1]).is_equal_approx(1.5, 0.11)
	assert_float(_keys.charge()).is_equal(ItemKeys.NOT_CHARGING)


func test_a_longer_charge_is_full() -> void:
	_keys.pockets.add(7)
	_update()
	_hold_throw(GameConfig.balance.throw_charge_time * 1.5)
	assert_float(_keys.charge()).is_equal(1.0)


## It is captured, it hides or it changes of object.
func test_with_its_hands_busy_the_charge_is_lost() -> void:
	_keys.pockets.add(7)
	_update()
	_hold_throw(0.5)
	_keys.update(STEP, _intent, false)
	assert_float(_keys.charge()).is_equal(ItemKeys.NOT_CHARGING)
	# The key is still held from before.
	_hold_throw(0.5)
	assert_float(_keys.charge()).is_equal(ItemKeys.NOT_CHARGING)
	_intent.holds_throw = false
	_update()
	_hold_throw(0.5)
	_keys.pockets.add(8)
	_hold_throw(0.5)
	assert_array(_asked).is_equal([[&"charge"], [&"charge"]])


## The host hears first the slot, and then the rest.
func test_the_slot_that_it_has_asked_for_is_already_in_its_hand() -> void:
	_keys.pockets.add(7)
	_keys.pockets.select(1)
	_update()
	_intent.slot = 1
	_update()
	_intent.slot = 0
	_hold_throw(0.5)
	_keys.pockets.select(0)
	_hold_throw(0.5)
	assert_array(_asked).is_equal([[&"slot", 0], [&"charge"]])
	assert_float(_keys.charge()).is_greater(0.2)
	# It changes to an empty one with the key held.
	_intent.slot = 2
	_update()
	assert_float(_keys.charge()).is_equal(ItemKeys.NOT_CHARGING)


func test_what_the_host_does_not_accept_is_not_charged() -> void:
	_keys.pockets.add(7)
	_keys.pockets.select(1)
	_update()
	_intent.slot = 1
	_update()
	_intent.slot = 0
	_hold_throw(ItemKeys.LONGEST_WAIT + STEP * 2.0)
	assert_float(_keys.charge()).is_equal(ItemKeys.NOT_CHARGING)


## Opening the menu is not letting go of the key.
func test_a_menu_does_not_throw_what_was_charged() -> void:
	_keys.pockets.add(7)
	_update()
	_hold_throw(0.5)
	_intent = PlayerIntent.new()
	_intent.is_interrupted = true
	_update()
	assert_array(_asked).is_equal([[&"charge"]])
	assert_float(_keys.charge()).is_equal(ItemKeys.NOT_CHARGING)


func test_with_its_hands_busy_nothing_is_asked_for() -> void:
	_keys.pockets.add(7)
	_intent.wants_drop = true
	_intent.slot = 2
	_keys.update(STEP, _intent, false)
	assert_array(_asked).is_empty()


func test_out_of_a_match_nothing_happens() -> void:
	_keys.pockets = null
	_intent.wants_drop = true
	_update()
	assert_array(_asked).is_empty()


func _hold_throw(seconds: float) -> void:
	_intent.holds_throw = true
	for _step: int in roundi(seconds / STEP):
		_update()


func _update(delta: float = STEP) -> void:
	_keys.update(delta, _intent, true)
