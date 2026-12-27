class_name RollingView
extends RefCounted
## What who rolls sees (GDD §4.3): the camera goes head over heels with the body, and it ends
## straight. It is only for the eyes: where the player looks does not change.

## Radians per second. The body turns almost three times faster on the flat, and more downhill:
## nobody would see anything.
const FASTEST: float = TAU
## The same, for getting straight at the end, by the shortest way.
const STRAIGHTENING: float = TAU * 2.0
## Metres per second. With less, where it goes is not clear.
const SLOWEST: float = 0.1

## From straight to how it is now, in the axes of the level. Each frame adds its bit: so it does
## not jump if the body changes its way.
var turn: Quaternion = Quaternion.IDENTITY


## In each frame. `velocity` is the one of a body of that radius.
func advance(delta: float, is_rolling: bool, velocity: Vector3, radius: float) -> void:
	# With the computer busy, the engine says that some frames last less than nothing.
	delta = maxf(delta, 0.0)
	if not is_rolling or not GameConfig.settings.does_view_roll:
		var left: float = apart()
		var step: float = STRAIGHTENING * delta
		turn = Quaternion.IDENTITY if left <= step else turn.slerp(Quaternion.IDENTITY, step / left)
		return
	velocity.y = 0.0
	if velocity.length() < SLOWEST:
		return
	var axis: Vector3 = velocity.normalized().cross(Vector3.UP)
	var angle: float = minf(velocity.length() / radius, FASTEST) * delta
	turn = (Quaternion(axis, -angle) * turn).normalized()


## Radians that it is from being straight, by the shortest way.
func apart() -> float:
	return turn.angle_to(Quaternion.IDENTITY)


## For a camera inside a head that looks there.
func turn_in(head: Basis) -> Basis:
	return Basis.IDENTITY if turn == Quaternion.IDENTITY else head.inverse() * Basis(turn) * head
