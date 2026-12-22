class_name LocalSession
extends Control
## Development scene: starts the session of the command line and shows who is in.

@onready var _players: Label = $Players


func _ready() -> void:
	EventBus.player_joined.connect(_show_players.unbind(1))
	EventBus.player_left.connect(_show_players.unbind(1))
	NetSession.session_ended.connect(_show_players.unbind(1))
	NetSession.launch(OS.get_cmdline_user_args())


func _show_players() -> void:
	var lines: PackedStringArray = []
	for player_id: int in NetSession.players():
		lines.append(("> %d" if player_id == multiplayer.get_unique_id() else "  %d") % player_id)
	_players.text = "\n".join(lines)
