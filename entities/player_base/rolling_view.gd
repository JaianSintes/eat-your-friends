class_name RollingView
extends RefCounted
## What who rolls sees (GDD §4.3): the camera goes head over heels with the body, and it ends
## straight. It is only for the eyes: where the player looks does not change.

## Radians per second. A body that goes downhill turns much faster, and nobody would see anything.
const FASTEST: float = TAU
## The same, for getting straight at the end, by the shortest way.
const STRAIGHTENING: float = TAU * 2.0
## Metres per second. With less, where it goes is not clear.
const SLOWEST: float = 0.1

## From 0, straight, to a whole turn.
var angle: float = 0.0

## Across its way.
var _axis: Vector3 = Vector3.RIGHT


## In each frame. `velocity` is the one of a body of that radius.
func advance(delta: float, is_rolling: bool, velocity: Vector3, radius: float) -> void:
	velocity.y = 0.0
	if is_rolling and GameConfig.does_view_roll:
		if velocity.length() < SLOWEST:
			return
		_axis = velocity.normalized().cross(Vector3.UP)
		angle = fposmod(angle + minf(velocity.length() / radius, FASTEST) * delta, TAU)
		return
	var straight: float = TAU if angle > PI else 0.0
	angle = fposmod(move_toward(angle, straight, STRAIGHTENING * delta), TAU)


## For a camera inside a head that looks there.
func turn_in(head: Basis) -> Basis:
	return head.inverse() * Basis(_axis, -angle) * head if angle > 0.0 else Basis.IDENTITY
