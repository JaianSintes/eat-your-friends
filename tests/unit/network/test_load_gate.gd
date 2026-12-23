class_name TestLoadGate
extends GdUnitTestSuite
## Who the host waits for before the match starts.

const HOST: int = 1
const TIMEOUT: float = 30.0


func test_it_opens_when_the_last_one_has_loaded() -> void:
	var gate: LoadGate = LoadGate.new([HOST, 2, 3], HOST, TIMEOUT)
	for player_id: int in [3, HOST]:
		assert_bool(gate.mark_loaded(player_id)).is_true()
		assert_bool(gate.is_open()).is_false()
	assert_bool(gate.mark_loaded(2)).is_true()
	assert_bool(gate.is_open()).is_true()
	assert_array(gate.loaded()).contains_exactly_in_any_order([HOST, 2, 3])


func test_only_who_is_awaited_can_report_and_only_once() -> void:
	var gate: LoadGate = LoadGate.new([HOST, 2], HOST, TIMEOUT)
	assert_bool(gate.mark_loaded(9)).is_false()
	assert_bool(gate.mark_loaded(2)).is_true()
	assert_bool(gate.mark_loaded(2)).is_false()
	assert_array(gate.loaded()).contains_exactly([2])


func test_who_leaves_is_not_awaited() -> void:
	var gate: LoadGate = LoadGate.new([HOST, 2, 3], HOST, TIMEOUT)
	gate.mark_loaded(HOST)
	gate.mark_loaded(3)
	gate.forget(2)
	gate.forget(3)
	assert_bool(gate.is_open()).is_true()
	assert_array(gate.loaded()).contains_exactly([HOST])


func test_who_takes_too_long_is_left_out_once() -> void:
	var gate: LoadGate = LoadGate.new([HOST, 2, 3], HOST, TIMEOUT)
	gate.mark_loaded(HOST)
	gate.mark_loaded(2)
	assert_array(_wait(gate, TIMEOUT - 1.0)).is_empty()
	assert_bool(gate.is_open()).is_false()
	assert_array(_wait(gate, 2.0)).contains_exactly([3])
	assert_bool(gate.is_open()).is_true()
	assert_array(gate.loaded()).contains_exactly_in_any_order([HOST, 2])


func test_the_host_is_awaited_without_a_limit() -> void:
	var gate: LoadGate = LoadGate.new([HOST, 2], HOST, TIMEOUT)
	gate.mark_loaded(2)
	assert_array(_wait(gate, TIMEOUT * 2.0)).is_empty()
	assert_bool(gate.is_open()).is_false()


func _wait(gate: LoadGate, seconds: float) -> Array[int]:
	const STEP: float = 0.5
	var late: Array[int] = []
	for _step: int in roundi(seconds / STEP):
		late.append_array(gate.advance(STEP))
	return late
