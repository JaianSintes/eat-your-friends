class_name SessionRoster
extends RefCounted
## Who is in the session, in order of arrival. Players are their network ID.

const MAX_PLAYERS: int = 5

## A dictionary keeps the order in which its keys were added.
var _names: Dictionary[int, String] = {}


## Returns false, without changes, if the player was already in or there is no room.
## The name is always cleaned: it comes from another machine.
func add(player_id: int, player_name: String = "") -> bool:
	if is_full() or has(player_id):
		return false
	_names[player_id] = JoinRules.clean_name(player_name)
	return true


## Returns false if the player was not in.
func remove(player_id: int) -> bool:
	return _names.erase(player_id)


func has(player_id: int) -> bool:
	return _names.has(player_id)


func is_full() -> bool:
	return _names.size() >= MAX_PLAYERS


func ids() -> PackedInt32Array:
	return PackedInt32Array(_names.keys())


## In the same order as `ids`.
func names() -> PackedStringArray:
	return PackedStringArray(_names.values())


## Empty if the player is not in or did not say it.
func name_of(player_id: int) -> String:
	return _names.get(player_id, "")
