class_name MatchLink
extends Node
## Tells everybody that the match starts. Only the host can do it.

signal started


## Only for the players accepted in the session: who is still connecting does not enter.
func start(player_ids: PackedInt32Array) -> void:
	for player_id: int in player_ids:
		notify_match_started.rpc_id(player_id)


@rpc("authority", "call_local", "reliable")
func notify_match_started() -> void:
	started.emit()
