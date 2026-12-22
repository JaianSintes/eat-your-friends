class_name Motion
extends RefCounted
## Formulas of the movement (GDD §4.1). The numbers come from CharacterData.


## Speed that reaches that height with that gravity.
static func jump_speed(height: float, gravity: float) -> float:
	return sqrt(2.0 * gravity * height)


## Horizontal velocity for a direction in the plane, of length 1 at most.
static func on_floor(direction: Vector3, speed: float) -> Vector3:
	return direction.limit_length() * speed


## In the air only a part of the velocity obeys the player: the rest is the one of the jump.
static func in_air(
	direction: Vector3, speed: float, takeoff: Vector3, air_control: float
) -> Vector3:
	return takeoff.lerp(on_floor(direction, speed), air_control)
