class_name LoadGate
extends RefCounted
## Who has loaded the match and who has not. It opens when nobody is left, so that all start
## at the same moment (GDD §3). Only the host has one.

var _loaded: PackedInt32Array = []
var _pending: PackedInt32Array = []
var _timer: ConnectionMonitor


## The host is awaited too, but its time never runs out: without it there is no match.
func _init(player_ids: PackedInt32Array, host_id: int, timeout: float) -> void:
	_pending = player_ids.duplicate()
	_timer = ConnectionMonitor.new(timeout)
	for player_id: int in player_ids:
		if player_id != host_id:
			_timer.track(player_id)


## Returns false if nobody was waiting for that player.
func mark_loaded(player_id: int) -> bool:
	if not _pending.has(player_id):
		return false
	_remove(player_id)
	_loaded.append(player_id)
	return true


## The player has left.
func forget(player_id: int) -> void:
	_remove(player_id)
	if _loaded.has(player_id):
		_loaded.remove_at(_loaded.find(player_id))


## Lets time pass and returns who has just run out of it. Nobody waits for them any more.
func advance(delta: float) -> PackedInt32Array:
	var late: PackedInt32Array = _timer.advance(delta)
	for player_id: int in late:
		_remove(player_id)
	return late


func is_open() -> bool:
	return _pending.is_empty()


func loaded() -> PackedInt32Array:
	return _loaded


func _remove(player_id: int) -> void:
	_timer.forget(player_id)
	if _pending.has(player_id):
		_pending.remove_at(_pending.find(player_id))
