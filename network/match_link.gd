class_name MatchLink
extends Node
## Tells everybody that the match starts, and that they can move once all have loaded it.
## Only the host decides it.

signal started
signal everybody_loaded
## Only on the host: that player has used up the time to load.
signal took_too_long(player_id: int)

## Only while somebody is loading.
var _gate: LoadGate


func _ready() -> void:
	set_process(false)


## After the link of the session: who leaves in this frame is no longer waited for.
func _process(delta: float) -> void:
	for player_id: int in _gate.advance(delta):
		print("[net] %d took too long to load" % player_id)
		took_too_long.emit(player_id)
	if _gate.is_open():
		var player_ids: PackedInt32Array = _gate.loaded()
		reset()
		for player_id: int in player_ids:
			notify_everybody_loaded.rpc_id(player_id)


## Only for the players accepted in the session: who is still connecting does not enter.
func start(player_ids: PackedInt32Array, load_timeout: float) -> void:
	_gate = LoadGate.new(player_ids, SessionLink.HOST_ID, load_timeout)
	set_process(true)
	for player_id: int in player_ids:
		notify_match_started.rpc_id(player_id)


func reset() -> void:
	_gate = null
	set_process(false)


func forget(player_id: int) -> void:
	if _gate != null:
		_gate.forget(player_id)


## The host also asks: its request follows the same way as the others.
@rpc("any_peer", "call_local", "reliable")
func request_loaded() -> void:
	if not multiplayer.is_server():
		return
	var player_id: int = multiplayer.get_remote_sender_id()
	if _gate == null or not _gate.mark_loaded(player_id):
		print("[net] ignored that %d has loaded: nobody was waiting" % player_id)


@rpc("authority", "call_local", "reliable")
func notify_match_started() -> void:
	started.emit()


@rpc("authority", "call_local", "reliable")
func notify_everybody_loaded() -> void:
	everybody_loaded.emit()
