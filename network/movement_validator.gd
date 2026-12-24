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
##
## What the host has authorised apart, like a dash or a push, is some more metres. They are only
## spent by who goes over the limit, and only once: who does not dash wins nothing else.

const WINDOW: float = 1.0

var _tolerance: float
var _position: Vector3
var _time: float
## Each step of the last second: when it ended, how long it took, distance and allowed distance.
var _steps: Array[Vector4] = []
## Metres left of each authorisation, and until when they can be used.
var _grants: Array[Vector2] = []


func _init(tolerance: float, start: Vector3, now: float) -> void:
	_tolerance = tolerance
	_position = start
	_time = now


## A correction can send the player further back. What was travelled still counts.
func go_back(place: Vector3) -> void:
	_position = place


## The host lets it go those metres further, until that moment.
func grant(metres: float, until: float) -> void:
	_grants.append(Vector2(metres, until))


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
	var excess: float = maxf(travelled - allowed * _tolerance, 0.0)
	_grants = _grants.filter(func(one: Vector2) -> bool: return one.y >= now)
	if excess > _granted():
		return false
	_spend(excess)
	_steps = _steps.filter(func(step: Vector4) -> bool: return step.x > now - WINDOW)
	_steps.append(Vector4(now, elapsed, distance - excess, allowed_speed * elapsed))
	_position = target
	_time = now
	return true


func _granted() -> float:
	return _grants.reduce(func(total: float, one: Vector2) -> float: return total + one.x, 0.0)


func _spend(metres: float) -> void:
	for index: int in _grants.size():
		var spent: float = minf(metres, _grants[index].x)
		_grants[index].x -= spent
		metres -= spent
