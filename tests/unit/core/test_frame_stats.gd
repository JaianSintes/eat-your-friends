class_name TestFrameStats
extends GdUnitTestSuite


func test_the_average_counts_every_frame() -> void:
	assert_float(_stats([4.0, 6.0, 8.0]).average()).is_equal(6.0)


func test_the_slowest_ones_are_one_in_a_hundred() -> void:
	var frames: Array[float] = []
	for _frame: int in 198:
		frames.append(4.0)
	frames.append_array([20.0, 10.0])
	assert_float(_stats(frames).slowest_average()).is_equal(15.0)


func test_with_few_frames_there_is_always_a_slowest_one() -> void:
	assert_float(_stats([4.0, 9.0, 5.0]).slowest_average()).is_equal(9.0)


func test_without_frames_everything_is_zero() -> void:
	var stats: FrameStats = FrameStats.new()
	assert_float(stats.average()).is_equal(0.0)
	assert_float(stats.slowest_average()).is_equal(0.0)


func _stats(frames: Array[float]) -> FrameStats:
	var stats: FrameStats = FrameStats.new()
	for frame: float in frames:
		stats.add(frame)
	return stats
