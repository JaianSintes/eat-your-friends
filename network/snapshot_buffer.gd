class_name SnapshotBuffer
extends RefCounted
## Shows another player a little in the past, between two states already received, so that it
## moves smoothly although the packets do not arrive at a regular pace.

## TECH_SPEC §7.4.
const DELAY: float = 0.1
const CAPACITY: int = 60
## The clocks of two PCs do not run exactly the same: the estimate forgets slowly.
const CLOCK_DRIFT: float = 0.001
## How much faster or slower the other player is shown while the estimate is corrected, and
## after a cut.
const CATCH_UP: float = 0.1

## Steps without a newer state to go to: the player seems to stop.
var starved: int = 0
var sampled: int = 0

var _states: Array[MovementState] = []
## Difference between our clock and the other one with the fastest packet received.
var _offset: float = INF
var _last_arrival: float = 0.0
## The one that is shown. It follows the other one little by little: the first fast packet would
## make the player cover in one frame the time that the estimate changes. A short cut moves it
## away, for the same reason.
var _shown_offset: float = INF
var _last_sample: float = 0.0


## `now` is our clock, in seconds. Old and repeated states are ignored.
func add(state: MovementState, now: float) -> void:
	if not _states.is_empty() and state.time <= _states[-1].time:
		return
	var drift: float = CLOCK_DRIFT * (now - _last_arrival) if is_finite(_offset) else 0.0
	_offset = minf(_offset + drift, now - state.time)
	_last_arrival = now
	_states.append(state)
	if _states.size() > CAPACITY:
		_states.pop_front()


## Forgets where the player was. The difference between the clocks is still the same.
func clear() -> void:
	_states.clear()


## The last one received, which is not shown yet, or null.
func newest() -> MovementState:
	return null if _states.is_empty() else _states[-1]


## State to show now, or null if nothing has arrived yet.
func sample(now: float) -> MovementState:
	if _states.is_empty():
		return null
	sampled += 1
	var time: float = now - _follow_offset(now) - DELAY
	while _states.size() > 1 and _states[1].time <= time:
		_states.pop_front()
	var from: MovementState = _states[0]
	if time <= from.time:
		return from
	if _states.size() == 1:
		starved += 1
		# It waits here. What comes next goes on from this place, and not from where the player
		# should be by then, unless the cut is too long (_follow_offset).
		_shown_offset = now - DELAY - from.time
		return from
	return from.blend(_states[1], inverse_lerp(from.time, _states[1].time, time))


func _follow_offset(now: float) -> float:
	# After loading or a cut the difference is long, and going little by little would take seconds.
	if absf(_offset - _shown_offset) > DELAY:
		_shown_offset = _offset
	var step: float = (now - _last_sample) * CATCH_UP
	_shown_offset = move_toward(_shown_offset, _offset, step)
	_last_sample = now
	return _shown_offset
