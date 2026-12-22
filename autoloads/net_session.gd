extends Node
## Access to the session: create it, join it, leave it and see who is in.
##
## It has no rules and no RPC: network/ does the work, over any transport.

signal session_started
signal session_ended(reason: StringName)

## Seconds without an answer until somebody counts as disconnected.
var disconnect_timeout: float = 0.0

var _link: SessionLink


func _ready() -> void:
	# With the game paused, it must keep answering the others.
	process_mode = Node.PROCESS_MODE_ALWAYS
	disconnect_timeout = GameConfig.balance.disconnect_timeout
	_link = SessionLink.new()
	# The same name in every instance: the RPCs find each other by path.
	_link.name = "Link"
	add_child(_link)
	_link.started.connect(_on_started)
	_link.ended.connect(_on_ended)
	_link.player_joined.connect(_on_player_joined)
	_link.player_left.connect(_on_player_left)


func host(transport: SessionTransport) -> Error:
	return _start(transport, transport.create_host)


func join(transport: SessionTransport) -> Error:
	return _start(transport, transport.create_client)


func leave() -> void:
	_link.stop()


## Starts the session that the command line asks for. Used by tools/instances.py.
func launch(arguments: PackedStringArray) -> void:
	var options: LocalLaunch = LocalLaunch.parse(arguments)
	if options.role.is_empty():
		return
	var transport: LocalTransport = LocalTransport.new(options.port)
	var error: Error = host(transport) if options.role == LocalLaunch.HOST else join(transport)
	if error != OK:
		push_error("[net] the local session did not start: %s" % error_string(error))


func is_active() -> bool:
	return _link.is_active()


func is_host() -> bool:
	return is_active() and multiplayer.is_server()


## Network IDs, in order of arrival. Empty without a session.
func players() -> PackedInt32Array:
	return _link.players()


func _start(transport: SessionTransport, create: Callable) -> Error:
	if is_active():
		return ERR_ALREADY_IN_USE
	if not transport.is_available():
		return ERR_UNAVAILABLE
	var peer: MultiplayerPeer = create.call()
	if peer == null:
		return ERR_CANT_CREATE
	_link.start(peer, disconnect_timeout)
	return OK


func _on_started() -> void:
	print("[net] started as %s" % ("host" if is_host() else "client"))
	session_started.emit()


func _on_ended(reason: StringName) -> void:
	print("[net] ended: %s" % reason)
	session_ended.emit(reason)


func _on_player_joined(player_id: int) -> void:
	print("[net] players=%d" % players().size())
	EventBus.player_joined.emit(player_id)


func _on_player_left(player_id: int) -> void:
	print("[net] players=%d" % players().size())
	EventBus.player_left.emit(player_id)
