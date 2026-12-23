class_name MovementState
extends RefCounted
## Where a player is and where it looks at one moment. It is what travels through the network.

## Metres from the centre of the level, far beyond any of them. Bigger numbers overflow the
## calculations of who receives them.
const FARTHEST: float = 10000.0

## Clock of who moves, in seconds.
var time: float = 0.0
var position: Vector3 = Vector3.ZERO
## Yaw and pitch, in radians.
var look: Vector2 = Vector2.ZERO
var is_crouched: bool = false
## The flashlight is on.
var is_lit: bool = false


static func create(
	at: float, where: Vector3, facing: Vector2, crouched: bool, lit: bool = false
) -> MovementState:
	var state: MovementState = MovementState.new()
	state.time = at
	state.position = where
	state.look = facing
	state.is_crouched = crouched
	state.is_lit = lit
	return state


## Another machine could send anything.
func is_valid() -> bool:
	var is_near: bool = position.is_finite() and position.length() < FARTHEST
	return is_finite(time) and is_near and look.is_finite()


## Between this state (0) and the next one (1).
func blend(next: MovementState, weight: float) -> MovementState:
	return create(
		lerpf(time, next.time, weight),
		position.lerp(next.position, weight),
		Vector2(lerp_angle(look.x, next.look.x, weight), lerp_angle(look.y, next.look.y, weight)),
		next.is_crouched if weight >= 0.5 else is_crouched,
		next.is_lit if weight >= 0.5 else is_lit
	)
