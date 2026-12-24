class_name RollRules
extends RefCounted
## How the potato rolls (GDD §4.3). Velocities are horizontal, and the numbers come from its
## AbilityData.


## After that time on a floor with that normal. The slope pulls downhill, also who goes up; on
## the flat it goes back to its own speed.
static func advance(velocity: Vector3, normal: Vector3, data: AbilityData, delta: float) -> Vector3:
	var change: float = data.slope_acceleration * delta
	if is_slope(normal, data):
		var downhill: Vector3 = Vector3(normal.x, 0.0, normal.z).normalized()
		return (velocity + downhill * change).limit_length(data.max_speed)
	return velocity.normalized() * move_toward(velocity.length(), data.flat_speed, change)


static func is_slope(normal: Vector3, data: AbilityData) -> bool:
	# The angles of the engine are not exact.
	return rad_to_deg(normal.angle_to(Vector3.UP)) > data.slope_min_angle - 0.1


## The keys only count in part, and nothing without them.
static func steer(velocity: Vector3, direction: Vector3, data: AbilityData) -> Vector3:
	if direction.is_zero_approx():
		return velocity
	return Motion.in_air(direction, velocity.length(), velocity, data.steering_factor)
