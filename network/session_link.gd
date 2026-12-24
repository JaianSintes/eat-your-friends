class_name SessionLink
extends Node
## Network side of the session: who joins, who leaves and who stops answering.
##
## The host decides. A client asks to join and waits for the answer.

signal started
signal ended(reason: StringName)
signal player_joined(player_id: int)
signal player_left(player_id: int)

const HOST_ID: int = 1
const CONNECTION_FAILED: StringName = &"connection_failed"
const HOST_LEFT: StringName = &"host_left"
const HOST_LOST: StringName = &"host_lost"
const LEFT: StringName = &"left"
const EXPELLED: StringName = &"expelled"
const ALREADY_JOINED: StringName = &"already_joined"
## Several can be lost before somebody seems disconnected.
const HEARTBEATS_PER_TIMEOUT: float = 10.0

## The match has started: nobody else can join.
var is_locked: bool = false

var _roster: SessionRoster
var _transport: SessionTransport
var _version: String = ""
var _player_name: String = ""
var _monitor: ConnectionMonitor
var _heartbeat_interval: float = 0.0
var _until_heartbeat: float = 0.0
## What the host has to announce. It waits until every message of the frame is read: before
## that, somebody who still seems connected may have left already.
var _arrivals: PackedInt32Array = []
var _departures: PackedInt32Array = []


func _ready() -> void:
	set_process(false)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(stop.bind(CONNECTION_FAILED))
	multiplayer.server_disconnected.connect(stop.bind(HOST_LEFT))


func _process(delta: float) -> void:
	var session: SessionRoster = _roster
	_announce_changes()
	if _roster != session:
		return
	for peer_id: int in _monitor.advance(delta):
		if not multiplayer.is_server():
			stop(HOST_LOST if is_joined() else CONNECTION_FAILED)
			return
		drop(peer_id)
	_announce_changes()
	if _roster != session:
		return
	_until_heartbeat -= delta
	if _until_heartbeat <= 0.0 and is_joined():
		_until_heartbeat = _heartbeat_interval
		_send_heartbeat()


func start(
	peer: MultiplayerPeer,
	timeout: float,
	version: String,
	player_name: String = "",
	transport: SessionTransport = SessionTransport.new()
) -> void:
	is_locked = false
	_transport = transport
	_version = version
	_player_name = player_name
	_roster = SessionRoster.new()
	_monitor = ConnectionMonitor.new(timeout)
	_heartbeat_interval = timeout / HEARTBEATS_PER_TIMEOUT
	_until_heartbeat = 0.0
	_arrivals.clear()
	_departures.clear()
	_disable_relay()
	multiplayer.multiplayer_peer = peer
	set_process(true)
	if multiplayer.is_server():
		_roster.add(HOST_ID, player_name)
		_announce_start()
	else:
		_monitor.track(HOST_ID)


func stop(reason: StringName = LEFT) -> void:
	if not is_active():
		return
	set_process(false)
	_roster = null
	# Replaced before closing it, so that its last signals do not come back here.
	var peer: MultiplayerPeer = multiplayer.multiplayer_peer
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	peer.close()
	ended.emit(reason)


## Only the host: that player counts as disconnected.
func drop(player_id: int) -> void:
	multiplayer.multiplayer_peer.disconnect_peer(player_id)
	_depart(player_id)


## Only the host, and not in a match: that player leaves, and cannot come back.
func expel(player_id: int) -> void:
	var is_possible: bool = is_joined() and multiplayer.is_server() and not is_locked
	if not is_possible or player_id == HOST_ID or not _roster.has(player_id):
		return
	print("[net] expelled %d" % player_id)
	_transport.expel(multiplayer.multiplayer_peer, player_id)
	notify_rejected.rpc_id(player_id, EXPELLED)
	_depart(player_id)
	# It closes on receiving it. If it does not, the monitor will, as with who is not accepted.
	_monitor.track(player_id)


## There is a session or an attempt to join one.
func is_active() -> bool:
	return _roster != null


## The host has accepted this player, or it is the host.
func is_joined() -> bool:
	return is_active() and _roster.has(multiplayer.get_unique_id())


func players() -> PackedInt32Array:
	return _roster.ids() if is_active() else PackedInt32Array()


func name_of(player_id: int) -> String:
	return _roster.name_of(player_id) if is_active() else ""


@rpc("any_peer", "call_remote", "reliable")
func request_join(version: String, player_name: String) -> void:
	var player_id: int = multiplayer.get_remote_sender_id()
	if not multiplayer.is_server():
		return
	if _roster.has(player_id):
		_log_rejection(player_id, ALREADY_JOINED)
		return
	var rejection: StringName = JoinRules.find_rejection(
		version, _version, is_locked, _roster.is_full()
	)
	if _transport.is_expelled(multiplayer.multiplayer_peer, player_id):
		rejection = EXPELLED
	if not rejection.is_empty():
		_log_rejection(player_id, rejection)
		# It closes on receiving this. If it does not, the monitor will: it never answers.
		notify_rejected.rpc_id(player_id, rejection)
		return
	_roster.add(player_id, player_name)
	_monitor.heard(player_id)
	_arrivals.append(player_id)


@rpc("authority", "call_remote", "reliable")
func notify_accepted(player_ids: PackedInt32Array, names: PackedStringArray) -> void:
	if player_ids.size() != names.size():
		stop.call_deferred(CONNECTION_FAILED)
		return
	for index: int in player_ids.size():
		_roster.add(player_ids[index], names[index])
	_announce_start()


@rpc("authority", "call_remote", "reliable")
func notify_rejected(reason: StringName) -> void:
	# Deferred: this message still belongs to the connection that is going to close.
	stop.call_deferred(reason)


@rpc("authority", "call_remote", "reliable")
func notify_player_joined(player_id: int, player_name: String) -> void:
	if _roster.add(player_id, player_name):
		player_joined.emit(player_id)


@rpc("authority", "call_remote", "reliable")
func notify_player_left(player_id: int) -> void:
	if _roster.remove(player_id):
		player_left.emit(player_id)


@rpc("any_peer", "call_remote", "unreliable")
func sync_heartbeat() -> void:
	var peer_id: int = multiplayer.get_remote_sender_id()
	# Who has not been accepted cannot stay connected by just sending heartbeats.
	if is_active() and (_roster.has(peer_id) or not multiplayer.is_server()):
		_monitor.heard(peer_id)


## Who listens can leave the session at any moment: then nothing else is announced.
func _announce_start() -> void:
	var session: SessionRoster = _roster
	started.emit()
	for player_id: int in session.ids():
		if _roster == session:
			player_joined.emit(player_id)


func _log_rejection(player_id: int, reason: StringName) -> void:
	print("[net] rejected %d: %s" % [player_id, reason])


func _send_heartbeat() -> void:
	if multiplayer.is_server():
		for player_id: int in _others():
			sync_heartbeat.rpc_id(player_id)
	else:
		sync_heartbeat.rpc_id(HOST_ID)


## Accepted clients, except the one given.
func _others(player_id: int = HOST_ID) -> PackedInt32Array:
	var others: PackedInt32Array = []
	for id: int in _roster.ids():
		if id != HOST_ID and id != player_id:
			others.append(id)
	return others


## Clients only talk to the host. The engine would also tell each one about the others, even
## who has just left, and that causes errors.
func _disable_relay() -> void:
	var api: SceneMultiplayer = multiplayer
	# It cannot change with a connection, not even with the one that means "no network".
	api.multiplayer_peer = null
	api.server_relay = false


func _announce_changes() -> void:
	var session: SessionRoster = _roster
	var arrivals: PackedInt32Array = _arrivals.duplicate()
	var departures: PackedInt32Array = _departures.duplicate()
	_arrivals.clear()
	_departures.clear()
	# Who enters and leaves in the same frame is not announced.
	departures = _only(departures, func(id: int) -> bool: return not arrivals.has(id))
	arrivals = _only(arrivals, _roster.has)
	for player_id: int in departures:
		for other_id: int in _others():
			if not arrivals.has(other_id):
				notify_player_left.rpc_id(other_id, player_id)
	for player_id: int in arrivals:
		notify_accepted.rpc_id(player_id, _roster.ids(), _roster.names())
		for other_id: int in _others(player_id):
			if not arrivals.has(other_id):
				notify_player_joined.rpc_id(other_id, player_id, name_of(player_id))
	for player_id: int in departures:
		if _roster == session:
			player_left.emit(player_id)
	for player_id: int in arrivals:
		if _roster == session:
			player_joined.emit(player_id)


## The place is free at once, for who asks to join in the same frame. The rest know it later.
func _depart(player_id: int) -> void:
	_monitor.forget(player_id)
	if _roster.remove(player_id):
		_departures.append(player_id)


func _only(player_ids: PackedInt32Array, condition: Callable) -> PackedInt32Array:
	var chosen: PackedInt32Array = []
	for player_id: int in player_ids:
		if condition.call(player_id):
			chosen.append(player_id)
	return chosen


func _on_peer_connected(peer_id: int) -> void:
	if is_active() and multiplayer.is_server():
		_monitor.track(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	if is_active() and multiplayer.is_server():
		_depart(peer_id)


func _on_connected_to_server() -> void:
	_monitor.heard(HOST_ID)
	request_join.rpc_id(HOST_ID, _version, _player_name)
