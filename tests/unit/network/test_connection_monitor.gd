class_name TestConnectionMonitor
extends GdUnitTestSuite

const TIMEOUT: float = 10.0

var _monitor: ConnectionMonitor


func before_test() -> void:
	_monitor = ConnectionMonitor.new(TIMEOUT)
	_monitor.track(2)


func test_silence_shorter_than_the_limit_is_valid() -> void:
	assert_array(_advance(9)).is_empty()


func test_silence_of_the_limit_is_a_disconnection() -> void:
	assert_array(_advance(10)).is_equal(PackedInt32Array([2]))


func test_it_is_reported_only_once() -> void:
	_advance(10)
	assert_array(_advance(20)).is_empty()


func test_an_answer_starts_the_count_again() -> void:
	_advance(9)
	_monitor.heard(2)
	assert_array(_advance(9)).is_empty()


func test_each_one_has_its_own_count() -> void:
	_advance(5)
	_monitor.track(3)
	assert_array(_advance(5)).is_equal(PackedInt32Array([2]))
	assert_array(_advance(5)).is_equal(PackedInt32Array([3]))


func test_an_unknown_one_is_not_tracked_by_answering() -> void:
	_monitor.forget(2)
	_monitor.heard(2)
	assert_array(_advance(20)).is_empty()


func test_a_long_pause_of_this_process_does_not_blame_the_others() -> void:
	assert_array(_monitor.advance(60.0)).is_empty()


func _advance(seconds: int) -> PackedInt32Array:
	var lost: PackedInt32Array = []
	for _second: int in seconds:
		lost.append_array(_monitor.advance(1.0))
	return lost
