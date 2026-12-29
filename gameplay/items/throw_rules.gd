class_name ThrowRules
extends RefCounted
## How far an object flies, and how it leaves the hand (GDD §7.4).


## Metres on flat ground: half of the time of the charge gives half of the distance.
static func distance_of(seconds: float, has_band: bool, balance: BalanceConfig) -> float:
	var farthest: float = (
		balance.throw_max_distance_band if has_band else balance.throw_max_distance
	)
	return farthest * clampf(seconds / balance.throw_charge_time, 0.0, 1.0)


## It leaves a bit over where its player looks, as fast as it takes to fall at that distance.
## `height` is the one of its hand over the ground.
static func velocity_of(
	look: Vector3, distance: float, height: float, balance: BalanceConfig
) -> Vector3:
	var lift: float = deg_to_rad(balance.throw_lift)
	var flat: Vector2 = Vector2(look.x, look.z)
	var angle: float = minf(atan2(look.y, flat.length()) + lift, PI * 0.5)
	# Looking down or almost straight up it would need any speed: the one of looking ahead is the
	# highest.
	var speed: float = minf(
		_speed_for(angle, distance, height, balance.item_gravity),
		_speed_for(lift, distance, height, balance.item_gravity)
	)
	var ahead: Vector2 = flat.normalized() * cos(angle)
	return Vector3(ahead.x, sin(angle), ahead.y) * speed


## INF if with that angle no speed is enough.
static func _speed_for(angle: float, distance: float, height: float, gravity: float) -> float:
	var room: float = distance * tan(angle) + height
	if room <= 0.0 or is_zero_approx(cos(angle)):
		return INF
	return distance / cos(angle) * sqrt(gravity / (2.0 * room))
