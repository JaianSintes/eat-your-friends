extends Node
## Access to the session: create it, join it, leave it and see who is in. It has no rules and
## no RPC: network/ does the work, over any transport.

## A lobby is being created or joined, also by an invitation. The answer comes later.
signal attempt_started
signal session_started
## Also when an attempt to create or to join fails.
signal session_ended(reason: StringName)
signal match_started
## Every player has loaded the match: from now on they can move.
signal everybody_loaded
## After the results, with the same players.
signal returned_to_lobby

const NO_STEAM: StringName = &"no_steam"

## Seconds without an answer until somebody counts as disconnected.
var disconnect_timeout: float = 0.0
## Seconds to load the match.
var load_timeout: float = 0.0
## Only who has the same one can join.
var version: String = ""
## The characters send and receive their movement through it.
var movement: MovementLink = MovementLink.new()
## The same for their voices.
var voice: VoiceLink = VoiceLink.new()
## What they choose before it.
var choices: LobbyLink = LobbyLink.new()
## What the players do in a match.
var services: MatchServices = MatchServices.new()
var interaction: InteractionLink = services.interaction
var capture: CaptureLink = services.capture
var tasks: TaskLink = services.tasks
var ending: MatchEnd = services.ending

var _link: SessionLink = SessionLink.new()
var _match: MatchLink = MatchLink.new()
var _lobby: SteamLobby
## Who is who in this match. Empty in the lobby.
var _characters: Dictionary[int, StringName] = {}
var _local_port: int = 0
## What the command line asks for. Its match does not wait for anybody: never in a release.
var _start_at: int = 0
var _has_chef: bool = true


func _ready() -> void:
	# With the game paused, it must keep answering the others.
	process_mode = Node.PROCESS_MODE_ALWAYS
	disconnect_timeout = GameConfig.balance.disconnect_timeout
	load_timeout = GameConfig.balance.load_timeout
	version = ProjectSettings.get_setting("application/config/version")
	# The same names in every instance: the RPCs find each other by path.
	_add_link(_link, "Link")
	_add_link(_match, "Match")
	_add_link(movement, "Movement")
	_add_link(voice, "Voice")
	_add_link(services, "Services")
	_add_link(choices, "Choices")
	movement.get_players = players
	voice.start(players, GameConfig.balance.voice_max_radius)
	services.start(players)
	choices.start(_link)
	ending.returned.connect(_on_returned)
	_link.started.connect(_on_started)
	_link.ended.connect(_on_ended)
	_link.player_joined.connect(_on_player_joined)
	_link.player_left.connect(_on_player_left)
	_match.started.connect(_on_match_started)
	_match.everybody_loaded.connect(everybody_loaded.emit)
	_match.took_too_long.connect(_link.drop)
	_lobby = SteamLobby.new(SteamService, version)
	_lobby.opened.connect(func() -> void: _check(host(SteamTransport.new())))
	_lobby.found.connect(func(id: int) -> void: _check(join(SteamTransport.new(id))))
	_lobby.failed.connect(_on_ended)
	SteamService.lobby_requested.connect(_on_lobby_requested)


## The connection closes before Steam: the autoloads leave in the opposite order.
func _exit_tree() -> void:
	if is_active():
		multiplayer.multiplayer_peer.close()
	_lobby.leave()


func host(transport: SessionTransport) -> Error:
	return _start(transport, transport.create_host)


func join(transport: SessionTransport) -> Error:
	return _start(transport, transport.create_client)


## With Steam, or inside this PC in debug builds. If it fails, `session_ended` says why.
func create_lobby() -> void:
	if is_busy():
		return
	attempt_started.emit()
	if _lobby.is_available():
		_lobby.open()
	else:
		_play_locally(LocalLaunch.HOST, LocalTransport.DEFAULT_PORT)


## The code is the one that `lobby_code` gives to who is inside.
func join_lobby(code: String) -> void:
	if is_busy():
		return
	attempt_started.emit()
	if _lobby.is_available():
		_lobby.enter(code)
		return
	if not can_play():
		_on_ended(NO_STEAM)
		return
	var port: int = LobbyData.parse_code(code)
	if port > LocalTransport.MAX_PORT:
		_on_ended(LobbyData.LOBBY_NOT_FOUND)
	else:
		_play_locally(LocalLaunch.JOIN, port if port > 0 else LocalTransport.DEFAULT_PORT)


func leave() -> void:
	if is_active():
		_link.stop()
	elif is_busy():
		_on_ended(SessionLink.LEFT)


## Only the host, with enough players and all of them ready.
func start_match() -> void:
	if can_start_match():
		_begin_match()


## This player has loaded the match. `everybody_loaded` answers when the others have too.
func report_loaded() -> void:
	if is_active():
		_match.request_loaded.rpc_id(SessionLink.HOST_ID)


## Starts the session that the command line asks for: a local one, for tools/instances.py, or
## the lobby of an invitation of Steam.
func launch(arguments: PackedStringArray, user_arguments: PackedStringArray) -> void:
	var options: LocalLaunch = LocalLaunch.parse(user_arguments)
	var invitation: int = LobbyData.find_invitation(arguments)
	if not options.role.is_empty():
		_start_at = options.start_at if GameConfig.allows_small_matches() else 0
		_has_chef = options.has_chef or not OS.is_debug_build()
		_match.fixed_seed = options.task_seed if OS.is_debug_build() else 0
		_play_locally(options.role, options.port)
	elif invitation != 0:
		join_lobby(str(invitation))


func is_active() -> bool:
	return _link.is_active()


## There is a session, or an attempt to create it or to join it.
func is_busy() -> bool:
	return is_active() or _lobby.is_active()


func is_host() -> bool:
	return is_active() and multiplayer.is_server()


func can_start_match() -> bool:
	return is_host() and choices.can_start()


## Whether this game can play with others: with Steam, or in a debug build.
func can_play() -> bool:
	return _lobby.is_available() or LocalTransport.new().is_available()


## Network IDs, in order of arrival. Empty without a session.
func players() -> PackedInt32Array:
	return _link.players()


func player_name(player_id: int) -> String:
	return _link.name_of(player_id)


## Who plays this match, with its character. Empty in the lobby. It is a copy.
func cast() -> Dictionary[int, StringName]:
	return _characters.duplicate()


## Chef or one of the ingredients. Empty out of a match.
func character_of(player_id: int) -> StringName:
	return _characters.get(player_id, &"")


## What the others paste to join.
func lobby_code() -> String:
	return _lobby.code() if _lobby.is_active() else str(_local_port)


func can_invite() -> bool:
	return _lobby.is_active()


## Returns false if Steam cannot show its window: then the code has to be shared.
func invite() -> bool:
	return _lobby.invite()


func _begin_match() -> void:
	_link.is_locked = true
	_lobby.set_playing(true)
	_match.start(RoleDraw.draw(players(), choices.current, _has_chef), load_timeout)


func _add_link(link: Node, link_name: String) -> void:
	link.name = link_name
	add_child(link)


func _start(transport: SessionTransport, create: Callable) -> Error:
	if is_active():
		return ERR_ALREADY_IN_USE
	if not transport.is_available():
		return ERR_UNAVAILABLE
	var peer: MultiplayerPeer = create.call()
	if peer == null:
		return ERR_CANT_CREATE
	_link.start(peer, disconnect_timeout, version, SteamService.player_name, transport)
	return OK


func _play_locally(role: String, port: int) -> void:
	var transport: LocalTransport = LocalTransport.new(port)
	_local_port = port
	_check(host(transport) if role == LocalLaunch.HOST else join(transport))


func _check(error: Error) -> void:
	if error == ERR_UNAVAILABLE:
		_on_ended(NO_STEAM)
	elif error != OK:
		push_error("[net] the session did not start: %s" % error_string(error))
		_on_ended(SessionLink.CONNECTION_FAILED)


## Nobody is taken out of a session by an invitation: it has to be accepted again later.
func _on_lobby_requested(lobby_id: int) -> void:
	if is_busy():
		print("[net] invitation ignored: there is already a session")
	join_lobby(str(lobby_id))


func _on_started() -> void:
	movement.reset()
	voice.reset()
	print("[net] started as %s" % ("host" if is_host() else "client"))
	session_started.emit()


func _on_ended(reason: StringName) -> void:
	_lobby.leave()
	_match.reset()
	_characters.clear()
	services.finish()
	print("[net] ended: %s" % reason)
	session_ended.emit(reason)


func _on_match_started(characters: Dictionary[int, StringName], random_seed: int) -> void:
	_characters = characters
	services.prepare(characters, player_name, random_seed)
	print("[net] playing as %s" % character_of(multiplayer.get_unique_id()))
	match_started.emit()


func _on_returned() -> void:
	_characters.clear()
	choices.return_to_lobby()
	if is_host():
		_link.is_locked = false
		_lobby.set_playing(false)
	returned_to_lobby.emit()


func _on_player_joined(player_id: int) -> void:
	print("[net] players=%d" % players().size())
	EventBus.player_joined.emit(player_id)
	if is_host() and not _link.is_locked and players().size() == _start_at:
		_begin_match()


func _on_player_left(player_id: int) -> void:
	print("[net] players=%d" % players().size())
	_match.forget(player_id)
	services.forget(player_id)
	_characters.erase(player_id)
	EventBus.player_left.emit(player_id)
