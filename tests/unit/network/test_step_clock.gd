class_name TestStepClock
extends GdUnitTestSuite

const STEP: float = 1.0 / 60.0

var _clock: StepClock


func before_test() -> void:
	_clock = StepClock.new()
	_clock.advance(STEP, 100.0)


func test_it_starts_at_the_time_of_the_system() -> void:
	assert_float(StepClock.new().advance(STEP, 50.0)).is_equal_approx(50.0, 0.0001)


## At 40 FPS some frames run one step and others two.
func test_the_steps_of_uneven_frames_have_a_regular_time() -> void:
	var previous: float = 0.0
	for step: int in range(1, 300):
		var frame: float = ceilf(step * STEP * 40.0) / 40.0
		var time: float = _clock.advance(STEP, 100.0 + frame)
		# It needs a moment to find the pace.
		if step > 120:
			assert_float(time - previous).is_between(STEP * 0.7, STEP * 1.3)
		previous = time


func test_it_follows_the_system_after_a_pause() -> void:
	var time: float = 0.0
	for _step: int in Engine.max_physics_steps_per_frame:
		time = _clock.advance(STEP, 103.0)
	assert_float(time).is_equal_approx(103.0, 0.0001)


## With the same time in all of them, the others would see the whole way in one moment.
func test_the_steps_after_a_pause_have_a_regular_time() -> void:
	for pause: float in [0.09, 0.12, 0.2, 3.0] as Array[float]:
		before_test()
		var now: float = 100.0 + pause
		var count: int = mini(floori(pause / STEP + 0.01), Engine.max_physics_steps_per_frame)
		var previous: float = _clock.advance(STEP, now)
		for _step: int in count - 1:
			var time: float = _clock.advance(STEP, now)
			assert_float(time - previous).is_equal_approx(STEP, 0.0001)
			previous = time


func test_a_small_delay_disappears() -> void:
	var time: float = 0.0
	for step: int in range(1, 120):
		time = _clock.advance(STEP, 100.08 + step * STEP)
	assert_float(time).is_equal_approx(100.08 + 119 * STEP, 0.005)


## Not even with more steps than the engine runs in a row.
func test_it_is_never_ahead_of_the_system() -> void:
	for _step: int in Engine.max_physics_steps_per_frame + 2:
		assert_float(_clock.advance(STEP, 103.0)).is_less_equal(103.0)
