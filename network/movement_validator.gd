class_name MovementValidator
extends RefCounted
## The host checks that the movement of a client is possible (TECH_SPEC §7.4): its average
## speed in one second cannot exceed the one allowed at each moment, with a tolerance.
##
## Only the horizontal movement counts: HeightValidator checks the rest.
##
## A rejection changes nothing: what was travelled in the last second still counts. If it did
## not, somebody could move forward from one correction to the next. A step that is accepted here
## and rejected by HeightValidator counts too, for the same reason.

const WINDOW: float = 1.0

var _tolerance: float
var _position: Vector3
var _time: float
## Each step of the last second: when it ended, how long it took, distance and allowed distance.
var _steps: Array[Vector4] = []


func _init(tolerance: float, start: Vector3, now: float) -> void:
	_tolerance = tolerance
	_position = start
	_time = now


## Last valid position.
func position() -> Vector3:
	return _position


## A correction can send the player further back. What was travelled still counts.
func go_back(place: Vector3) -> void:
	_position = place


## Returns false, without changes, if the character could not be there. `now` is the clock of
## the host: the one of the client could lie.
func accept(target: Vector3, allowed_speed: float, now: float) -> bool:
	var elapsed: float = now - _time
	var distance: float = Vector2(target.x - _position.x, target.z - _position.z).length()
	var travelled: float = distance
	# After a cut in the connection, the whole pause counts: the player kept on walking.
	var allowed: float = allowed_speed * elapsed
	var covered: float = elapsed
	for step: Vector4 in _steps:
		if step.x > now - WINDOW:
			travelled += step.z
			allowed += step.w
			covered += step.y
	# Without a complete second yet, the rest counts as if the player had been still.
	allowed += allowed_speed * maxf(WINDOW - covered, 0.0)
	if travelled > allowed * _tolerance:
		return false
	_steps = _steps.filter(func(step: Vector4) -> bool: return step.x > now - WINDOW)
	_steps.append(Vector4(now, elapsed, distance, allowed_speed * elapsed))
	_position = target
	_time = now
	return true
