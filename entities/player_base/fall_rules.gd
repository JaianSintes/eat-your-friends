class_name FallRules
extends RefCounted
## How far who is knocked down by a Dash has gone (GDD §4.3): the push brakes until the body
## rolls, and the roll brakes until it stops, just when it gets up.

## Metres of the push and of the roll after it.
var push: float
var roll: float

var _push_speed: float
var _push_time: float
var _roll_speed: float
var _roll_time: float


## `speed` is the one of the push at its start, and `seconds` the time on the floor.
func _init(push_metres: float, roll_metres: float, speed: float, seconds: float) -> void:
	push = push_metres
	roll = roll_metres
	_push_speed = speed
	_roll_speed = _speed_between(speed, seconds)
	_push_time = 2.0 * push / (speed + _roll_speed)
	_roll_time = 2.0 * roll / _roll_speed if _roll_speed > 0.0 else 0.0


## Metres from the start, after that time.
func metres_at(time: float) -> float:
	if time < _push_time:
		return _braking(_push_speed, _roll_speed, _push_time, maxf(time, 0.0))
	if time < _push_time + _roll_time:
		return push + _braking(_roll_speed, 0.0, _roll_time, time - _push_time)
	return push + roll


static func _braking(from: float, to: float, seconds: float, time: float) -> float:
	return from * time + (to - from) * time * time / (2.0 * seconds)


## The one that the push ends with and the roll starts with, so that both fit in the time:
## 2 push / (speed + x) + 2 roll / x = seconds.
func _speed_between(speed: float, seconds: float) -> float:
	var half: float = (seconds * speed - 2.0 * (push + roll)) * 0.5
	return (sqrt(half * half + 2.0 * seconds * roll * speed) - half) / seconds
