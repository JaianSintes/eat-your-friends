class_name TestPlayerRules
extends GdUnitTestSuite
## Stamina, jump and formulas with the real numbers of Annex A.

const STEP: float = 1.0 / 60.0

var _data: CharacterData = GameConfig.characters[&"mushroom"]
var _stamina: Stamina
var _jump: JumpWindow


func before_test() -> void:
	_stamina = Stamina.new(_data)
	_jump = JumpWindow.new(_data)


func test_the_sprint_lasts_what_the_table_says() -> void:
	var elapsed: float = 0.0
	while _stamina.can_sprint() and elapsed < 60.0:
		_stamina.advance(STEP, true, true)
		elapsed += STEP
	assert_float(elapsed).is_equal_approx(_data.stamina_duration, STEP * 1.5)


func test_it_does_not_refill_before_the_delay() -> void:
	_stamina.advance(1.0, true, true)
	var previous: float = _stamina.fraction()
	_stamina.advance(_data.stamina_regen_delay, false, false)
	assert_float(_stamina.fraction()).is_equal(previous)


func test_it_refills_completely_in_its_time() -> void:
	_stamina.advance(_data.stamina_duration, true, true)
	assert_float(_stamina.fraction()).is_equal(0.0)
	_stamina.advance(_data.stamina_regen_delay + _data.stamina_refill_time * 0.5, false, false)
	assert_float(_stamina.fraction()).is_equal_approx(0.5, 0.001)
	_stamina.advance(_data.stamina_refill_time, false, false)
	assert_float(_stamina.fraction()).is_equal(1.0)


func test_sprinting_again_restarts_the_delay() -> void:
	_stamina.advance(1.0, true, true)
	_stamina.advance(_data.stamina_regen_delay, false, false)
	_stamina.advance(STEP, true, true)
	var previous: float = _stamina.fraction()
	_stamina.advance(_data.stamina_regen_delay, false, false)
	assert_float(_stamina.fraction()).is_equal(previous)


func test_after_using_all_of_it_the_key_has_to_be_released() -> void:
	_stamina.advance(_data.stamina_duration, true, true)
	_stamina.advance(5.0, false, true)
	assert_bool(_stamina.can_sprint()).is_false()
	_stamina.advance(STEP, false, false)
	assert_bool(_stamina.can_sprint()).is_true()


func test_a_jump_a_little_late_is_valid() -> void:
	_jump.advance(STEP, true, false)
	assert_bool(_jump.advance(_data.coyote_time, false, true)).is_true()


func test_a_jump_too_late_is_not() -> void:
	_jump.advance(STEP, true, false)
	assert_bool(_jump.advance(_data.coyote_time + STEP, false, true)).is_false()


func test_a_jump_a_little_early_waits_for_the_floor() -> void:
	assert_bool(_jump.advance(STEP, false, true)).is_false()
	assert_bool(_jump.advance(_data.jump_buffer, true, false)).is_true()


func test_a_jump_too_early_is_forgotten() -> void:
	_jump.advance(STEP, false, true)
	assert_bool(_jump.advance(_data.jump_buffer + STEP, true, false)).is_false()


func test_one_key_gives_one_jump() -> void:
	assert_bool(_jump.advance(STEP, true, true)).is_true()
	assert_bool(_jump.advance(STEP, false, true)).is_false()


func test_in_the_air_only_a_part_obeys() -> void:
	var takeoff: Vector3 = Vector3.RIGHT * 4.0
	assert_vector(Motion.in_air(Vector3.ZERO, 4.0, takeoff, 0.8)).is_equal_approx(
		Vector3.RIGHT * 0.8, Vector3.ONE * 0.001
	)
	assert_vector(Motion.in_air(Vector3.RIGHT, 4.0, takeoff, 0.8)).is_equal_approx(
		takeoff, Vector3.ONE * 0.001
	)


func test_two_keys_at_once_are_not_faster() -> void:
	assert_float(Motion.on_floor(Vector3(1.0, 0.0, 1.0), 4.0).length()).is_equal_approx(4.0, 0.001)
