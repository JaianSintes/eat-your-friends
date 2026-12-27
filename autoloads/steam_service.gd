extends Node
## Starts Steam, runs its callbacks and gives the identity of the player.
##
## Without Steam it stays disabled, without errors, and the rest of the game works the same.
## It also gives access to the lobbies: network/steam_lobby.gd decides what to do with them.

## The ID is 0 if Steam could not create it.
signal lobby_created(lobby_id: int)
## The rejection is empty if the player is inside.
signal lobby_entered(lobby_id: int, rejection: StringName)
## The player accepted an invitation, or chose to join a friend.
signal lobby_requested(lobby_id: int)

## Test application of Valve, shared by every developer. It changes in M9 (B5-D22).
const APP_ID: int = 480
## Local instances and captures use it: they must not show the author as playing.
const NO_STEAM_ARGUMENT: String = "--no-steam"
const HEADLESS: String = "headless"
## For friends and guests (B5-D29).
const LOBBY_TYPE: Steam.LobbyType = Steam.LOBBY_TYPE_FRIENDS_ONLY
const LOBBY_FULL: StringName = &"session_full"
const LOBBY_NOT_FOUND: StringName = &"lobby_not_found"
## Steam gives up on a connection after 10 s. With a much longer limit, only the
## `disconnect_timeout` of the game decides, as in the other transports.
const CONNECTION_TIMEOUT_MS: int = 120_000
## Bytes. Half a second of compressed voice, and one second of sound at 48,000 samples.
const VOICE_BUFFER: int = 8192
const SOUND_BUFFER: int = 96_000

var is_available: bool = false
var steam_id: int = 0
var player_name: String = ""


func _ready() -> void:
	# The callbacks cannot stop with the game paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if is_wanted():
		start()


func _process(_delta: float) -> void:
	Steam.run_callbacks()


func _exit_tree() -> void:
	if is_available:
		is_available = false
		Steam.steamShutdown()


## Whether somebody plays in this process: not in tests, CI or local instances.
func is_wanted() -> bool:
	return can_start(DisplayServer.get_name(), OS.get_cmdline_user_args())


static func can_start(display: String, arguments: PackedStringArray) -> bool:
	return display != HEADLESS and not arguments.has(NO_STEAM_ARGUMENT)


## Why Steam did not start, or an empty text if it did.
static func find_problem(response: Dictionary) -> String:
	var status: int = response.get("status", Steam.STEAM_API_INIT_RESULT_FAILED_GENERIC)
	if status == Steam.STEAM_API_INIT_RESULT_OK:
		return ""
	var detail: String = response.get("verbal", "")
	return detail if not detail.is_empty() else "status %d" % status


func start() -> void:
	var problem: String = find_problem(Steam.steamInitEx(APP_ID))
	if not problem.is_empty():
		# Not an error: the game is also played without Steam in development.
		print("[steam] disabled: %s" % problem)
		return
	is_available = true
	steam_id = Steam.getSteamID()
	player_name = Steam.getPersonaName()
	GameConfig.use_language_of_steam(Steam.getCurrentGameLanguage())
	Steam.setGlobalConfigValueInt32(
		Steam.NETWORKING_CONFIG_TIMEOUT_CONNECTED, CONNECTION_TIMEOUT_MS
	)
	# It takes a few seconds, so it is ready before the first lobby.
	Steam.initRelayNetworkAccess()
	Steam.lobby_created.connect(_on_lobby_created)
	Steam.lobby_joined.connect(_on_lobby_joined)
	Steam.join_requested.connect(_on_join_requested)
	set_process(true)


## Only for friends and guests. The answer is `lobby_created`.
func create_lobby(max_members: int) -> void:
	Steam.createLobby(LOBBY_TYPE, max_members)


## The answer is `lobby_entered`.
func join_lobby(lobby_id: int) -> void:
	Steam.joinLobby(lobby_id)


func leave_lobby(lobby_id: int) -> void:
	Steam.leaveLobby(lobby_id)


func set_lobby_joinable(lobby_id: int, is_joinable: bool) -> void:
	Steam.setLobbyJoinable(lobby_id, is_joinable)


func set_lobby_data(lobby_id: int, key: String, value: String) -> void:
	if not Steam.setLobbyData(lobby_id, key, value):
		push_error("[steam] the lobby did not accept its %s" % key)


## Empty if the lobby does not have it.
func lobby_data(lobby_id: int, key: String) -> String:
	return Steam.getLobbyData(lobby_id, key)


func lobby_owner(lobby_id: int) -> int:
	return Steam.getLobbyOwner(lobby_id)


## Returns false if the window of Steam cannot be shown over the game.
func invite_to_lobby(lobby_id: int) -> bool:
	if not Steam.isOverlayEnabled():
		return false
	Steam.activateGameOverlayInviteDialog(lobby_id)
	return true


## Where the player chooses its microphone, among other things.
func open_settings() -> void:
	if Steam.isOverlayEnabled():
		Steam.activateGameOverlay("Settings")
	else:
		# In its own window.
		OS.shell_open("steam://open/settings")


## Opens the microphone. Meanwhile, Steam lowers its own voice chat.
func start_voice() -> void:
	Steam.setInGameVoiceSpeaking(steam_id, true)
	Steam.startVoiceRecording()


## Steam still gives what it recorded for a moment.
func stop_voice() -> void:
	Steam.setInGameVoiceSpeaking(steam_id, false)
	Steam.stopVoiceRecording()


## Compressed voice since the last time. Empty if there is none.
func read_voice() -> PackedByteArray:
	return extract_voice(Steam.getVoice(VOICE_BUFFER), "buffer")


## Samples of 16 bits, one channel. Empty if the data are not a voice.
func decode_voice(packet: PackedByteArray, sample_rate: int) -> PackedByteArray:
	return extract_voice(Steam.decompressVoice(packet, sample_rate, SOUND_BUFFER), "uncompressed")


## The buffer can be longer than its content. The name of its size depends on the version.
static func extract_voice(response: Dictionary, field: String) -> PackedByteArray:
	var buffer: PackedByteArray = response.get(field, PackedByteArray())
	if response.get("result", Steam.VOICE_RESULT_NO_DATA) != Steam.VOICE_RESULT_OK:
		return PackedByteArray()
	var size: int = response.get("written", response.get("size", 0))
	return buffer.slice(0, size)


static func find_lobby_rejection(response: int) -> StringName:
	match response:
		Steam.CHAT_ROOM_ENTER_RESPONSE_SUCCESS:
			return &""
		Steam.CHAT_ROOM_ENTER_RESPONSE_FULL:
			return LOBBY_FULL
	return LOBBY_NOT_FOUND


func _on_lobby_created(result: int, lobby_id: int) -> void:
	lobby_created.emit(lobby_id if result == Steam.RESULT_OK else 0)


func _on_lobby_joined(lobby_id: int, _permissions: int, _is_locked: bool, response: int) -> void:
	lobby_entered.emit(lobby_id, find_lobby_rejection(response))


func _on_join_requested(lobby_id: int, _friend_id: int) -> void:
	lobby_requested.emit(lobby_id)
