class_name MovementLink
extends Node
## Carries the movement of the players. Each one sends its own, and the host passes on what
## it accepts (TECH_SPEC §7.4).
##
## It lives with the session and not in the scene of the match: a message that arrives before
## loading it, or after leaving, is ignored without errors.

signal received(player_id: int, state: MovementState)
## The host puts the local player back in a valid place.
signal corrected(place: Vector3)

## Its own channel: a late packet of the movement does not hold back anything else.
## The order is kept here for each player: the one of the transport is common to all of them,
## and a packet of somebody that arrives early would discard the ones of the others.
const CHANNEL: int = 1

## Corrections received. A client repeats the last one in each message, so that the host can
## tell what was sent before knowing it.
var _corrections: int = 0
## Corrections that the host has sent to each player.
var _sent_corrections: Dictionary[int, int] = {}
## Time of the last state of each player.
var _latest: Dictionary[int, float] = {}


## A new match starts from zero.
func reset() -> void:
	_corrections = 0
	_sent_corrections.clear()
	_latest.clear()


## The local player has moved.
func send(state: MovementState) -> void:
	if multiplayer.is_server():
		relay(multiplayer.get_unique_id(), state)
	else:
		sync_movement.rpc_id(
			SessionLink.HOST_ID,
			_corrections,
			state.time,
			state.position,
			state.look,
			state.is_crouched
		)


## Only the host: the others see that movement.
func relay(player_id: int, state: MovementState) -> void:
	for other_id: int in multiplayer.get_peers():
		if other_id != player_id:
			sync_player.rpc_id(
				other_id, player_id, state.time, state.position, state.look, state.is_crouched
			)


## Only the host.
func correct(player_id: int, place: Vector3) -> void:
	_sent_corrections[player_id] = _sent_corrections.get(player_id, 0) + 1
	notify_corrected.rpc_id(player_id, _sent_corrections[player_id], place)


@rpc("any_peer", "call_remote", "unreliable", CHANNEL)
func sync_movement(
	corrections: int, time: float, place: Vector3, look: Vector2, is_crouched: bool
) -> void:
	if not multiplayer.is_server():
		return
	var player_id: int = multiplayer.get_remote_sender_id()
	if corrections != _sent_corrections.get(player_id, 0):
		return
	var state: MovementState = MovementState.create(time, place, look, is_crouched)
	if state.is_valid():
		_deliver(player_id, state)
	elif OS.is_debug_build():
		print("[net] movement of %d ignored: it is not valid" % player_id)


@rpc("authority", "call_remote", "unreliable", CHANNEL)
func sync_player(
	player_id: int, time: float, place: Vector3, look: Vector2, is_crouched: bool
) -> void:
	_deliver(player_id, MovementState.create(time, place, look, is_crouched))


@rpc("authority", "call_remote", "reliable")
func notify_corrected(corrections: int, place: Vector3) -> void:
	_corrections = corrections
	corrected.emit(place)


func _deliver(player_id: int, state: MovementState) -> void:
	if state.time <= _latest.get(player_id, -INF):
		return
	_latest[player_id] = state.time
	received.emit(player_id, state)
