class_name TestHeightValidator
extends GdUnitTestSuite

const TOLERANCE: float = 1.25
const STEP: float = 1.0 / 30.0
const HIGHEST: float = 2.2

var _data: CharacterData = GameConfig.characters[&"mushroom"]
var _validator: HeightValidator
var _now: float = 0.0
var _is_supported: bool = false


func before_test() -> void:
	_now = 0.0
	_validator = HeightValidator.new(_data, TOLERANCE, Vector3.ZERO, _now, _is_held, HIGHEST)


func test_a_whole_jump_is_valid() -> void:
	assert_int(_jump(0.0, 0.0)).is_equal(0)


func test_a_jump_whose_messages_arrive_late_is_valid() -> void:
	assert_int(_jump(0.0, HeightValidator.DELAY - STEP)).is_equal(0)


func test_falling_from_the_highest_place_is_valid() -> void:
	assert_bool(_hear(1.3, true)).is_true()
	assert_bool(_hear(2.2, true)).is_true()
	assert_int(_jump(2.2, 0.0)).is_equal(0)


func test_going_up_more_than_a_jump_is_not() -> void:
	var limit: float = _data.jump_height * TOLERANCE
	assert_bool(_hear(limit - 0.01, false)).is_true()
	assert_bool(_hear(limit + 0.01, false)).is_false()
	assert_bool(_hear(limit + 0.01, true)).is_false()


func test_a_ramp_is_valid_up_to_the_highest_place() -> void:
	for step: int in 45:
		assert_bool(_hear(step * 0.05, true)).is_true()


## The highest place where somebody can stand is valid even after a cut. A roof is not.
func test_after_a_silence_nobody_stands_higher_than_the_level_allows() -> void:
	const SILENCE: float = 3.0
	for height: float in [1.0, HIGHEST, HIGHEST + 0.1, 3.8]:
		before_test()
		_now += SILENCE
		assert_bool(_accept(Vector3.UP * height, true, _now)).is_equal(height <= HIGHEST)


func test_floating_is_not_valid() -> void:
	assert_bool(_hear(1.0, false)).is_true()
	assert_float(_float_at(1.0)).is_less(1.5)


## Neither falling slower than the gravity.
func test_gliding_is_not_valid() -> void:
	assert_bool(_hear(1.2, false)).is_true()
	var rejected: int = 0
	for step: int in 90:
		if not _hear(1.2 - step * STEP * 0.3, false):
			rejected += 1
	assert_int(rejected).is_greater(0)


## Who sends few messages cannot float either.
func test_staying_silent_helps_only_once() -> void:
	var heard: int = 0
	for _index: int in 10:
		_now += HeightValidator.DELAY * 1.5
		if _accept(Vector3.UP, false, _now):
			heard += 1
	assert_int(heard).is_less(5)


func test_after_a_cut_the_player_can_be_in_another_jump_or_higher() -> void:
	assert_bool(_hear(1.0, false)).is_true()
	_now += 3.0
	assert_bool(_hear(1.2, false)).is_true()
	assert_int(_fall_from(1.2)).is_equal(0)
	_now += 3.0
	# The same message tells where it stood and where it is.
	assert_bool(_hear(2.0, true)).is_true()
	assert_bool(_accept(Vector3.UP * 3.0, false, _now)).is_true()
	assert_int(_fall_from(3.0)).is_equal(0)


func test_a_silence_does_not_allow_a_higher_jump_without_a_support() -> void:
	_now += 3.0
	assert_bool(_accept(Vector3.UP * 2.0, false, _now)).is_false()


func test_a_short_silence_does_not_allow_a_higher_support() -> void:
	_now += HeightValidator.DELAY + 0.01
	assert_bool(_accept(Vector3.UP * 2.0, true, _now)).is_false()


func test_after_a_correction_it_starts_from_the_floor() -> void:
	var floor_place: Vector3 = Vector3(1.0, 0.5, 2.0)
	assert_bool(_accept(floor_place, true, STEP)).is_true()
	assert_bool(_accept(floor_place + Vector3.UP, false, STEP * 2.0)).is_true()
	assert_vector(_validator.go_back(5.0)).is_equal(floor_place)
	_now = 5.0
	assert_int(_jump(0.5, 0.0)).is_equal(0)


## Who ignores the corrections sends the same place again and again.
func test_ignoring_the_corrections_does_not_help_to_float() -> void:
	const MESSAGES: int = 900
	for height: float in [0.3, 0.5, 1.0, 1.6]:
		before_test()
		var last_accepted: float = 0.0
		for _message: int in MESSAGES:
			if _hear(height, false):
				last_accepted = _now
			else:
				_validator.go_back(_now)
		(
			assert_float(last_accepted)
			. override_failure_message("%.1f m high for %.1f s" % [height, last_accepted])
			. is_less(1.5)
		)


func test_silence_after_a_correction_does_not_help_either() -> void:
	_validator.go_back(_now)
	_now += HeightValidator.DELAY * 4.0
	assert_bool(_accept(Vector3.UP, false, _now)).is_false()


## The place where the correction leaves the player is valid, whatever there is below now.
func test_who_obeys_a_correction_can_move_again() -> void:
	_validator.go_back(_now)
	assert_bool(_hear(0.0, false)).is_true()
	assert_bool(_hear(0.5, false)).is_true()


## Without being seen on the floor, moving in the air is the same as staying still.
func test_going_up_and_down_in_the_air_is_not_valid() -> void:
	const MESSAGES: int = 900
	const PERIOD: int = 20
	# Highest, lowest, and how many messages of each period are low.
	for pattern: Vector3 in [
		Vector3(0.62, 0.6, 10.0), Vector3(1.6, 0.62, 1.0), Vector3(1.6, 0.1, 1.0)
	]:
		before_test()
		var last_accepted: float = 0.0
		for message: int in MESSAGES:
			var is_low: bool = message % PERIOD < int(pattern.z)
			if _hear(pattern.y if is_low else pattern.x, false):
				last_accepted = _now
			else:
				_validator.go_back(_now)
		(
			assert_float(last_accepted)
			. override_failure_message("%s for %.1f s" % [pattern, last_accepted])
			. is_less(1.5)
		)


func _is_held(_place: Vector3) -> bool:
	return _is_supported


func _accept(place: Vector3, is_supported: bool, now: float) -> bool:
	_is_supported = is_supported
	return _validator.accept(place, now)


func _hear(height: float, is_supported: bool) -> bool:
	_now += STEP
	return _accept(Vector3.UP * height, is_supported, _now)


## Messages rejected in a jump from that height to the floor at 0. `delay` holds back every
## message except the first one.
func _jump(height: float, delay: float) -> int:
	var rejected: int = 0
	var start: float = _now
	var speed: float = Motion.jump_speed(_data.jump_height, _data.gravity)
	for step: int in 60:
		var time: float = step * STEP
		var place: float = height + speed * time - _data.gravity * time * time * 0.5
		var arrival: float = start + time + (delay if step > 0 else 0.0)
		if not _accept(Vector3.UP * maxf(place, 0.0), step == 0 or place <= 0.0, arrival):
			rejected += 1
	return rejected


func _fall_from(height: float) -> int:
	var rejected: int = 0
	for step: int in 60:
		var place: float = height - _data.gravity * pow(step * STEP, 2.0) * 0.5
		if not _hear(maxf(place, 0.0), place <= 0.0):
			rejected += 1
	return rejected


## Seconds until it is rejected.
func _float_at(height: float) -> float:
	var start: float = _now
	while _now - start < 10.0:
		if not _hear(height, false):
			break
	return _now - start
