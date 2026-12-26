class_name TestRollingView
extends GdUnitTestSuite
## What who rolls sees (GDD §4.3).

const FRAME: float = 1.0 / 60.0
const RADIUS: float = 0.3

var _view: RollingView


func before_test() -> void:
	_view = RollingView.new()


func after_test() -> void:
	GameConfig.settings.does_view_roll = true


## Forwards: from the front to the floor, wherever it looks.
func test_it_goes_head_over_heels_along_its_way() -> void:
	_view.advance(0.25, true, Vector3.FORWARD * 5.0, RADIUS)
	assert_float(_view.apart()).is_equal_approx(RollingView.FASTEST * 0.25, 0.001)
	for yaw: float in [0.0, 1.0]:
		var head: Basis = Basis(Vector3.UP, yaw)
		var world: Basis = head * _view.turn_in(head)
		var expected: Vector3 = Basis(Vector3.RIGHT, -PI * 0.5) * (head * Vector3.FORWARD)
		assert_vector(world * Vector3.FORWARD).is_equal_approx(expected, Vector3.ONE * 0.001)
	assert_vector(_view.turn_in(Basis.IDENTITY) * Vector3.FORWARD).is_equal_approx(
		Vector3.DOWN, Vector3.ONE * 0.001
	)


## Slowly, it turns as the body does.
func test_a_slow_body_turns_it_slowly() -> void:
	_view.advance(FRAME, true, Vector3.RIGHT * 0.6, RADIUS)
	assert_float(_view.apart()).is_equal_approx(2.0 * FRAME, 0.0001)
	_view.advance(FRAME, true, Vector3.DOWN * 9.0, RADIUS)
	assert_float(_view.apart()).is_equal_approx(2.0 * FRAME, 0.0001)


## By the shortest way, in a quarter of a second at most.
func test_it_ends_straight() -> void:
	for seconds: float in [0.1, 0.45, 0.55, 0.9]:
		_view = RollingView.new()
		_view.advance(seconds, true, Vector3.FORWARD * 5.0, RADIUS)
		var last: float = _view.apart()
		for _frame: int in 16:
			_view.advance(FRAME, false, Vector3.ZERO, RADIUS)
			assert_float(_view.apart()).is_less_equal(last)
			last = _view.apart()
		assert_float(_view.apart()).is_equal(0.0)
		assert_bool(_view.turn_in(Basis.IDENTITY) == Basis.IDENTITY).is_true()


func test_who_gets_dizzy_can_turn_it_off() -> void:
	GameConfig.settings.does_view_roll = false
	_view.advance(0.25, true, Vector3.FORWARD * 5.0, RADIUS)
	assert_float(_view.apart()).is_equal(0.0)


## Up a ramp and down again, against something or with the keys: it never jumps.
func test_a_change_of_way_does_not_make_it_jump() -> void:
	var ways: Array[Vector3] = [
		Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3(1.0, 0.0, 1.0), Vector3.FORWARD
	]
	var last: Quaternion = _view.turn
	for way: Vector3 in ways:
		for _frame: int in 20:
			_view.advance(FRAME, true, way * 5.0, RADIUS)
			assert_float(last.angle_to(_view.turn)).is_less_equal(
				RollingView.FASTEST * FRAME + 0.001
			)
			last = _view.turn


## The engine gives one of those from time to time, with the computer busy.
func test_a_frame_that_lasts_less_than_nothing_changes_nothing() -> void:
	for is_rolling: bool in [false, true]:
		_view.advance(-0.05, is_rolling, Vector3.FORWARD * 5.0, RADIUS)
		assert_bool(_view.turn == Quaternion.IDENTITY).is_true()
