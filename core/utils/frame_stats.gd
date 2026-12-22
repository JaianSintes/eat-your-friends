class_name FrameStats
extends RefCounted
## Duration of the frames of a measurement, in milliseconds.

const SLOWEST_SHARE: float = 0.01

var _frames: PackedFloat64Array = []


func add(milliseconds: float) -> void:
	_frames.append(milliseconds)


func count() -> int:
	return _frames.size()


func average() -> float:
	return _average_from(0)


## Average of the slowest 1 % of the frames, at least one.
func slowest_average() -> float:
	var slowest: int = maxi(1, roundi(_frames.size() * SLOWEST_SHARE))
	return _average_from(_frames.size() - slowest)


func _average_from(first: int) -> float:
	if _frames.is_empty():
		return 0.0
	var ordered: PackedFloat64Array = _frames.duplicate()
	ordered.sort()
	var total: float = 0.0
	for index: int in range(first, ordered.size()):
		total += ordered[index]
	return total / (ordered.size() - first)
