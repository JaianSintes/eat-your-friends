class_name SessionRoster
extends RefCounted
## Who is in the session, in order of arrival. Players are their network ID.

const MAX_PLAYERS: int = 5

var _ids: PackedInt32Array = []


## Returns false, without changes, if the player was already in or there is no room.
func add(player_id: int) -> bool:
	if is_full() or has(player_id):
		return false
	_ids.append(player_id)
	return true


## Returns false if the player was not in.
func remove(player_id: int) -> bool:
	var index: int = _ids.find(player_id)
	if index < 0:
		return false
	_ids.remove_at(index)
	return true


func has(player_id: int) -> bool:
	return _ids.has(player_id)


func is_full() -> bool:
	return _ids.size() >= MAX_PLAYERS


func ids() -> PackedInt32Array:
	return _ids.duplicate()
