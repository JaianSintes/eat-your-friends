class_name ScentTrail
extends RefCounted
## Where an ingredient has been in the last seconds, for the Smell of the chef (GDD §5.3). Only
## the host has it. What the chef receives is never the exact way: it is always moved to one
## side, and that side turns little by little, so that it is curved.

## Seconds between two places.
const STEP: float = 0.5
## How far the side turns, to each hand, and how long it takes to come back.
const SWING: float = 1.2
const SWING_TIME: float = 7.0
## In a trail, where it leaves the reach and comes back: what is before and after is not joined.
const GAP: Vector3 = Vector3.INF

var _times: PackedFloat64Array = []
var _places: PackedVector3Array = []


## The most places that a trail can have.
static func capacity() -> int:
	return ceili(GameConfig.balance.smell_trail_duration / STEP) + 1


## Whether what has arrived makes sense: the trails one after another, and how many places each one
## has.
static func are_whole(lengths: PackedInt32Array, places: PackedVector3Array) -> bool:
	var total: int = 0
	for length: int in lengths:
		if length < 0 or length > capacity():
			return false
		total += length
	var can_be: Callable = func(place: Vector3) -> bool: return place.is_finite() or place == GAP
	return total == places.size() and Array(places).all(can_be)


## In each physics step, with the clock of the host.
func add(place: Vector3, now: float) -> void:
	if not _times.is_empty() and now - _times[-1] < STEP:
		return
	_times.append(now)
	_places.append(place)
	while _times[0] < now - GameConfig.balance.smell_trail_duration:
		_times.remove_at(0)
		_places.remove_at(0)


## The places that `reaches` accepts, from the oldest one to the newest one before `until`.
## `side` is an angle, by chance.
func blurred(now: float, until: float, side: float, reaches: Callable) -> PackedVector3Array:
	var trail: PackedVector3Array = []
	var is_cut: bool = false
	for index: int in _times.size():
		var time: float = _times[index]
		if time < now - GameConfig.balance.smell_trail_duration or time > until:
			continue
		if not reaches.call(_places[index]):
			is_cut = not trail.is_empty()
			continue
		if is_cut:
			trail.append(GAP)
			is_cut = false
		var angle: float = side + SWING * sin(TAU * time / SWING_TIME)
		var away: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, angle)
		trail.append(_places[index] + away * GameConfig.balance.smell_trail_blur)
	return trail
