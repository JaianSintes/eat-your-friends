class_name MatchScene
extends Node3D
## The match. For now it is an empty room where everybody arrives from the lobby.

@onready var _leave: Button = %Leave


func _ready() -> void:
	_leave.pressed.connect(NetSession.leave)
