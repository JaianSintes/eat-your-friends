class_name HoldTable
extends RefCounted
## Who is holding the key on which object, and since when. Each player holds only one.

var _objects: Dictionary[int, StringName] = {}
## Number that each player gave to its press.
var _presses: Dictionary[int, int] = {}
var _remaining: Dictionary[int, float] = {}


func start(player_id: int, object_id: StringName, press: int, seconds: float) -> void:
	_objects[player_id] = object_id
	_presses[player_id] = press
	_remaining[player_id] = seconds


## What was done is lost: the next time starts from zero.
func stop(player_id: int) -> void:
	_objects.erase(player_id)
	_presses.erase(player_id)
	_remaining.erase(player_id)


## Empty if that player holds nothing.
func object_of(player_id: int) -> StringName:
	return _objects.get(player_id, &"")


## 0 if that player holds nothing.
func press_of(player_id: int) -> int:
	return _presses.get(player_id, 0)


func users_of(object_id: StringName) -> PackedInt32Array:
	var users: PackedInt32Array = []
	for player_id: int in _objects:
		if _objects[player_id] == object_id:
			users.append(player_id)
	return users


func players() -> PackedInt32Array:
	return PackedInt32Array(_objects.keys())


## Lets time pass and returns who has just finished. They still hold it until `stop`.
func advance(delta: float) -> PackedInt32Array:
	var finished: PackedInt32Array = []
	for player_id: int in _remaining:
		_remaining[player_id] -= delta
		if _remaining[player_id] <= 0.0:
			finished.append(player_id)
	return finished
