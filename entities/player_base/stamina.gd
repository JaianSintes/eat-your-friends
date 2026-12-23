class_name Stamina
extends RefCounted
## Seconds of sprint left (GDD §4.1). It refills after some time without sprinting.

var _duration: float
var _regen_delay: float
var _refill_time: float
var _left: float
var _rested: float = 0.0
## After using all of it, the key has to be released: if not, whoever holds it would sprint
## for an instant every time that it starts to refill.
var _is_exhausted: bool = false


func _init(data: CharacterData) -> void:
	_duration = data.stamina_duration
	_regen_delay = data.stamina_regen_delay
	_refill_time = data.stamina_refill_time
	_left = _duration


func can_sprint() -> bool:
	return _left > 0.0 and not _is_exhausted


## From 0 to 1.
func fraction() -> float:
	return _left / _duration if _duration > 0.0 else 0.0


func advance(delta: float, is_sprinting: bool, is_key_held: bool) -> void:
	if _duration <= 0.0:
		# The chef has none.
		return
	if not is_key_held:
		_is_exhausted = false
	if is_sprinting:
		_rested = 0.0
		_left = maxf(_left - delta, 0.0)
		_is_exhausted = is_zero_approx(_left)
		return
	var before: float = _rested
	_rested += delta
	# Only the part of this step after the delay counts.
	var refilling: float = _rested - maxf(before, _regen_delay)
	if refilling > 0.0:
		_left = minf(_left + refilling * _duration / _refill_time, _duration)
