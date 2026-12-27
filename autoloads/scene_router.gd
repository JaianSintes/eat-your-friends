extends Node
## Changes between the menu, the lobby and the match. It does not decide when: it follows the
## session.

const MENU: String = "res://ui/menus/main_menu.tscn"
const LOBBY: String = "res://ui/lobby/lobby.tscn"
const MATCH: String = "res://gameplay/match/match.tscn"
## What the scripts of the match preload, and the scripts that take longest. Without this, all
## of it would load in one go, with the script of the match.
const HIDDEN_IN_THE_MATCH: Array[String] = [
	"res://entities/player_base/round_shadow.tscn",
	"res://entities/player_base/player_base.tscn",
	"res://entities/chef/chef.tscn",
	"res://abilities/camouflage/disguises.tscn",
	"res://gameplay/tasks/fuse/fuse.tscn",
	"res://gameplay/tasks/fuse/fuse_panel.tscn",
	"res://gameplay/tasks/grate/grate.tscn",
	"res://gameplay/tasks/freight_lift/lift_lever.tscn",
	"res://gameplay/tasks/freight_lift/freight_lift.tscn",
	"res://gameplay/tasks/twin_switches/twin_switch.tscn",
	"res://levels/dev/movement_report.gd",
	"res://levels/dev/route_input.gd",
]
const PERFORMANCE: String = "res://levels/dev/perf_reference.tscn"

## Why the last session ended, until the menu shows it. Empty if there is nothing to say.
var _pending_reason: StringName = &""
## The match is big: if loading it stopped the game, the others would think that this player has
## left (TECH_SPEC §7.5).
var _match_load: GradualScene = GradualScene.new()


func _ready() -> void:
	NetSession.session_started.connect(_go_to.bind(LOBBY))
	NetSession.match_started.connect(_go_to.bind(MATCH))
	NetSession.returned_to_lobby.connect(_go_to.bind(LOBBY))
	NetSession.session_ended.connect(_on_session_ended)
	# The first scene does not exist yet.
	_launch.call_deferred()


func _process(_delta: float) -> void:
	match _match_load.advance():
		GradualScene.Status.READY:
			_report(MATCH, get_tree().change_scene_to_packed(_match_load.scene))
		GradualScene.Status.FAILED:
			_report(MATCH, ERR_CANT_OPEN)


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
	if path != MATCH:
		# The session can end while the match loads.
		_match_load.cancel()
		_report(path, get_tree().change_scene_to_file(path))
		return
	_match_load.start(MATCH, HIDDEN_IN_THE_MATCH)


func _report(path: String, error: Error) -> void:
	if error != OK:
		push_error("[scene] %s did not open: %s" % [path, error_string(error)])
		return
	print("[scene] %s" % path.get_file().get_basename())
