class_name SteamLobby
extends RefCounted
## The lobby of Steam that goes with a session. Its answers arrive later, by signals.

## The lobby exists: the host can start its session.
signal opened
## The lobby is ours and valid: its host can be reached.
signal found(host_steam_id: int)
signal failed(reason: StringName)

enum Step { NONE, OPENING, ENTERING, INSIDE }

const SteamNode := preload("res://autoloads/steam_service.gd")
const LOBBY_FAILED: StringName = &"lobby_failed"

var _steam: SteamNode
var _version: String
var _step: Step = Step.NONE
var _lobby_id: int = 0


func _init(steam: SteamNode, version: String) -> void:
	_steam = steam
	_version = version
	_steam.lobby_created.connect(_on_lobby_created)
	_steam.lobby_entered.connect(_on_lobby_entered)


func is_available() -> bool:
	return _steam.is_available


## Inside a lobby, or waiting for one.
func is_active() -> bool:
	return _step != Step.NONE


func open() -> void:
	leave()
	_step = Step.OPENING
	_steam.create_lobby(SessionRoster.MAX_PLAYERS)


func enter(text: String) -> void:
	leave()
	var lobby_id: int = LobbyData.parse_code(text)
	if lobby_id == 0:
		failed.emit(LobbyData.LOBBY_NOT_FOUND)
		return
	_step = Step.ENTERING
	_lobby_id = lobby_id
	_steam.join_lobby(lobby_id)


func leave() -> void:
	if _step == Step.INSIDE:
		_steam.leave_lobby(_lobby_id)
	_step = Step.NONE
	_lobby_id = 0


## Only the host. Nobody else can enter during the match.
func set_playing(is_playing: bool) -> void:
	if _step == Step.INSIDE:
		var state: String = LobbyData.PLAYING if is_playing else LobbyData.WAITING
		_steam.set_lobby_data(_lobby_id, LobbyData.STATE, state)
		_steam.set_lobby_joinable(_lobby_id, not is_playing)


## What a friend pastes to join. Empty outside a lobby.
func code() -> String:
	return str(_lobby_id) if _step == Step.INSIDE else ""


## Returns false if the window of Steam cannot be shown over the game.
func invite() -> bool:
	return _step == Step.INSIDE and _steam.invite_to_lobby(_lobby_id)


func _fail(reason: StringName) -> void:
	leave()
	failed.emit(reason)


func _on_lobby_created(lobby_id: int) -> void:
	if _step != Step.OPENING:
		# The player gave up while Steam was creating it.
		if lobby_id != 0:
			_steam.leave_lobby(lobby_id)
		return
	if lobby_id == 0:
		_fail(LOBBY_FAILED)
		return
	_step = Step.INSIDE
	_lobby_id = lobby_id
	var data: Dictionary[String, String] = LobbyData.create(_version)
	for key: String in data:
		_steam.set_lobby_data(lobby_id, key, data[key])
	opened.emit()


## Steam also announces it to who creates the lobby.
func _on_lobby_entered(lobby_id: int, rejection: StringName) -> void:
	if _step != Step.ENTERING or lobby_id != _lobby_id:
		if lobby_id != _lobby_id and _step != Step.OPENING and rejection.is_empty():
			_steam.leave_lobby(lobby_id)
		return
	if not rejection.is_empty():
		_fail(rejection)
		return
	_step = Step.INSIDE
	var data: Dictionary[String, String] = {}
	for key: String in [LobbyData.GAME, LobbyData.VERSION, LobbyData.STATE]:
		data[key] = _steam.lobby_data(lobby_id, key)
	var problem: StringName = LobbyData.find_rejection(data, _version)
	if problem.is_empty():
		found.emit(_steam.lobby_owner(lobby_id))
	else:
		_fail(problem)
