class_name TestRollingView
extends GdUnitTestSuite
## What who rolls sees (GDD §4.3).

const FRAME: float = 1.0 / 60.0
const RADIUS: float = 0.3

var _view: RollingView


func before_test() -> void:
	_view = RollingView.new()


func after_test() -> void:
	GameConfig.does_view_roll = true


## Forwards: from the front to the floor, wherever it looks.
func test_it_goes_head_over_heels_along_its_way() -> void:
	_view.advance(0.25, true, Vector3.FORWARD * 5.0, RADIUS)
	assert_float(_view.angle).is_equal_approx(RollingView.FASTEST * 0.25, 0.001)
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
	assert_float(_view.angle).is_equal_approx(2.0 * FRAME, 0.0001)
	_view.advance(FRAME, true, Vector3.DOWN * 9.0, RADIUS)
	assert_float(_view.angle).is_equal_approx(2.0 * FRAME, 0.0001)


## By the shortest way, in a quarter of a second at most.
func test_it_ends_straight() -> void:
	for seconds: float in [0.1, 0.45, 0.55, 0.9]:
		_view.angle = 0.0
		_view.advance(seconds, true, Vector3.FORWARD * 5.0, RADIUS)
		var last: float = _apart()
		for _frame: int in 16:
			_view.advance(FRAME, false, Vector3.ZERO, RADIUS)
			assert_float(_apart()).is_less_equal(last)
			last = _apart()
		assert_float(_view.angle).is_equal(0.0)
		assert_bool(_view.turn_in(Basis.IDENTITY) == Basis.IDENTITY).is_true()


func test_who_gets_dizzy_can_turn_it_off() -> void:
	GameConfig.does_view_roll = false
	_view.advance(0.25, true, Vector3.FORWARD * 5.0, RADIUS)
	assert_float(_view.angle).is_equal(0.0)


func _apart() -> float:
	return minf(_view.angle, TAU - _view.angle)
