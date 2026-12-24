class_name Cooldowns
extends RefCounted
## Seconds that each player has to wait until it can use its ability again. The ones of the host
## decide; the others are only shown.

var _left: Dictionary[int, float] = {}


func start(player_id: int, seconds: float) -> void:
	_left[player_id] = seconds


func advance(delta: float) -> void:
	for player_id: int in _left:
		_left[player_id] = maxf(_left[player_id] - delta, 0.0)


func left_of(player_id: int) -> float:
	return _left.get(player_id, 0.0)
