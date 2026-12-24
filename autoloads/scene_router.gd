extends Node
## Changes between the menu, the lobby and the match. It does not decide when: it follows the
## session.

const MENU: String = "res://ui/menus/main_menu.tscn"
const LOBBY: String = "res://ui/lobby/lobby.tscn"
const MATCH: String = "res://gameplay/match/match.tscn"
const PERFORMANCE: String = "res://levels/dev/perf_reference.tscn"

## Why the last session ended, until the menu shows it. Empty if there is nothing to say.
var _pending_reason: StringName = &""


func _ready() -> void:
	NetSession.session_started.connect(_go_to.bind(LOBBY))
	NetSession.match_started.connect(_go_to.bind(MATCH))
	NetSession.returned_to_lobby.connect(_go_to.bind(LOBBY))
	NetSession.session_ended.connect(_on_session_ended)
	# The first scene does not exist yet.
	_launch.call_deferred()


## The reason is given only once.
func take_reason() -> StringName:
	var reason: StringName = _pending_reason
	_pending_reason = &""
	return reason


func _launch() -> void:
	var user_arguments: PackedStringArray = OS.get_cmdline_user_args()
	if _is_in(MENU) and PerfReference.is_requested(user_arguments):
		# An exported game cannot receive a scene in the command line.
		_go_to(PERFORMANCE)
		return
	NetSession.launch(OS.get_cmdline_args(), user_arguments)


func _on_session_ended(reason: StringName) -> void:
	# The menu listens to the attempts that fail in it.
	if _is_in(MENU):
		return
	if reason != SessionLink.LEFT:
		_pending_reason = reason
	_go_to(MENU)


func _is_in(path: String) -> bool:
	var scene: Node = get_tree().current_scene
	return scene != null and scene.scene_file_path == path


## Deferred: whoever asks for it can belong to the scene that is going to disappear.
func _go_to(path: String) -> void:
	_change.call_deferred(path)


func _change(path: String) -> void:
	var error: Error = get_tree().change_scene_to_file(path)
	if error != OK:
		push_error("[scene] %s did not open: %s" % [path, error_string(error)])
		return
	print("[scene] %s" % path.get_file().get_basename())
