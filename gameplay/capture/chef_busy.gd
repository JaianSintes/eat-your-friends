class_name ChefBusy
extends RefCounted
## What keeps the chef from grabbing and eating somebody: a meal (GDD §6.4 and §6.6), or an attack
## (GDD §6.5). Only the host has one, in CaptureRules.

## Seconds left of each one.
var _eating: float = 0.0
var _stunned: float = 0.0


func eat(duration: float) -> void:
	_eating = duration


## It leaves its meal. An attack never shortens the one before.
func stun(duration: float) -> void:
	_eating = 0.0
	_stunned = maxf(_stunned, duration)


func is_eating() -> bool:
	return _eating > 0.0


func is_active() -> bool:
	return is_eating() or _stunned > 0.0


func advance(delta: float) -> void:
	_eating = maxf(_eating - delta, 0.0)
	_stunned = maxf(_stunned - delta, 0.0)
