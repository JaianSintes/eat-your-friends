class_name PlayerVolumes
extends RefCounted
## How loud the local player hears each one, and whom it has silenced, itself included: then its
## microphone sends nothing. Nobody else knows it.

## From 0 to 1. Who is not here sounds as it is.
var _volumes: Dictionary[int, float] = {}
var _silenced: Dictionary[int, bool] = {}


func set_volume(player_id: int, value: float) -> void:
	_volumes[player_id] = clampf(value, 0.0, 1.0)


func volume_of(player_id: int) -> float:
	return _volumes.get(player_id, 1.0)


func silence(player_id: int, value: bool) -> void:
	_silenced[player_id] = value


func is_silenced(player_id: int) -> bool:
	return _silenced.get(player_id, false)


## What has to be added to the volume of that player.
func gain_db(player_id: int) -> float:
	if is_silenced(player_id):
		return Attenuation.SILENCE_DB
	return maxf(linear_to_db(volume_of(player_id)), Attenuation.SILENCE_DB)
