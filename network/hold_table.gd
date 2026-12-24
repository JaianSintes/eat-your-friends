class_name HoldTable
extends RefCounted
## Who is holding the key on which object, and since when. Each player holds only one.

var _objects: Dictionary[int, StringName] = {}
## Number that each player gave to its press.
var _presses: Dictionary[int, int] = {}
var _lengths: Dictionary[int, float] = {}
var _elapsed: Dictionary[int, float] = {}


func start(player_id: int, object_id: StringName, press: int, seconds: float) -> void:
	_objects[player_id] = object_id
	_presses[player_id] = press
	_lengths[player_id] = seconds
	_elapsed[player_id] = 0.0


## What was done is lost here: who calls keeps it if the object needs it.
func stop(player_id: int) -> void:
	_objects.erase(player_id)
	_presses.erase(player_id)
	_lengths.erase(player_id)
	_elapsed.erase(player_id)


## Empty if that player holds nothing.
func object_of(player_id: int) -> StringName:
	return _objects.get(player_id, &"")


## 0 if that player holds nothing.
func press_of(player_id: int) -> int:
	return _presses.get(player_id, 0)


## Seconds. 0 if that player holds nothing.
func elapsed_of(player_id: int) -> float:
	return _elapsed.get(player_id, 0.0)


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
	for player_id: int in _elapsed:
		_elapsed[player_id] += delta
		if _elapsed[player_id] >= _lengths[player_id]:
			finished.append(player_id)
	return finished
