class_name Butter
extends RefCounted
## Who cannot be grabbed because of the butter bar (GDD §7.10): the next grab slips, and none
## works for a while. Only the host has one, in CaptureRules.

## The chef has just tried it. That capture does not count.
signal slipped(player_id: int)

var _grace_time: float
var _spread: Array[int] = []
## Seconds left of who has already slipped.
var _slippery: Dictionary[int, float] = {}


func _init(grace_time: float = 0.0) -> void:
	_grace_time = grace_time


## False if it already has some.
func spread_on(player_id: int) -> bool:
	if _spread.has(player_id):
		return false
	_spread.append(player_id)
	return true


## Whether this grab fails.
func stops_grab(player_id: int) -> bool:
	if _slippery.has(player_id):
		return true
	if not _spread.has(player_id):
		return false
	_spread.erase(player_id)
	_slippery[player_id] = _grace_time
	slipped.emit(player_id)
	return true


func advance(delta: float) -> void:
	for player_id: int in _slippery.keys():
		_slippery[player_id] -= delta
		if _slippery[player_id] <= 0.0:
			_slippery.erase(player_id)
