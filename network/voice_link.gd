class_name VoiceLink
extends Node
## Carries the voices. Each player sends its own to the host, and the host passes it on only
## to who can hear it (TECH_SPEC §8.1). Like MovementLink, it lives with the session.

signal received(player_id: int, packet: PackedByteArray)

## Its own channel: the voice does not hold back anything else.
const CHANNEL: int = 2
## Bytes that travel without being divided: about 0.3 s of voice. Bigger ones are ignored.
const MAX_PACKET: int = 1200

## Players of the session. Who is connected but not accepted neither speaks nor hears.
var players: Callable
## Where each player is, as Dictionary[int, Vector3]. Without it everybody hears everybody.
var places: Callable

var _max_radius: float = 0.0
var _sent: int = 0
## Number of the last packet of each player: a late one would sound out of place.
var _latest: Dictionary[int, int] = {}


func start(find_players: Callable, max_radius: float) -> void:
	players = find_players
	_max_radius = max_radius


## A new session starts from zero.
func reset() -> void:
	_sent = 0
	_latest.clear()


## The local player speaks.
func send(packet: PackedByteArray) -> void:
	if packet.size() > MAX_PACKET:
		return
	_sent += 1
	if multiplayer.is_server():
		_pass_on(multiplayer.get_unique_id(), _sent, packet)
	else:
		sync_voice.rpc_id(SessionLink.HOST_ID, _sent, packet)


@rpc("any_peer", "call_remote", "unreliable", CHANNEL)
func sync_voice(number: int, packet: PackedByteArray) -> void:
	var player_id: int = multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or packet.is_empty():
		return
	if packet.size() > MAX_PACKET:
		if OS.is_debug_build():
			print("[voice] packet of %d ignored: too big" % player_id)
		return
	if _is_new(player_id, number):
		_pass_on(player_id, number, packet)


@rpc("authority", "call_remote", "unreliable", CHANNEL)
func sync_player_voice(player_id: int, number: int, packet: PackedByteArray) -> void:
	if _is_new(player_id, number):
		received.emit(player_id, packet)


## Who hears a player. Without places, everybody else.
static func find_listeners(
	speaker: int, player_ids: PackedInt32Array, positions: Variant, max_radius: float
) -> PackedInt32Array:
	var listeners: PackedInt32Array = []
	if not player_ids.has(speaker):
		return listeners
	for player_id: int in player_ids:
		if player_id != speaker and _reaches(speaker, player_id, positions, max_radius):
			listeners.append(player_id)
	return listeners


static func _reaches(from: int, to: int, positions: Variant, max_radius: float) -> bool:
	if positions == null:
		return true
	var known: Dictionary[int, Vector3] = positions
	return known.has(from) and known.has(to) and known[from].distance_to(known[to]) < max_radius


func _pass_on(speaker: int, number: int, packet: PackedByteArray) -> void:
	var player_ids: PackedInt32Array = players.call()
	var positions: Variant = places.call() if places.is_valid() else null
	for player_id: int in find_listeners(speaker, player_ids, positions, _max_radius):
		if player_id == multiplayer.get_unique_id():
			received.emit(speaker, packet)
		else:
			sync_player_voice.rpc_id(player_id, speaker, number, packet)


func _is_new(player_id: int, number: int) -> bool:
	if number <= _latest.get(player_id, 0):
		return false
	_latest[player_id] = number
	return true
