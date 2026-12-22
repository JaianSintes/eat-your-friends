extends Node
## Starts Steam, runs its callbacks and gives the identity of the player.
##
## Without Steam it stays disabled, without errors, and the rest of the game works the same.

## Test application of Valve, shared by every developer. It changes in M9 (B5-D22).
const APP_ID: int = 480
## Local instances and captures use it: they must not show the author as playing.
const NO_STEAM_ARGUMENT: String = "--no-steam"
const HEADLESS: String = "headless"

var is_available: bool = false
var steam_id: int = 0
var player_name: String = ""


func _ready() -> void:
	# The callbacks cannot stop with the game paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if can_start(DisplayServer.get_name(), OS.get_cmdline_user_args()):
		start()


func _process(_delta: float) -> void:
	Steam.run_callbacks()


func _exit_tree() -> void:
	if is_available:
		is_available = false
		Steam.steamShutdown()


## Whether this process must use Steam: not in tests, CI or local instances.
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
	set_process(true)
