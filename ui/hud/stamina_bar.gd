class_name StaminaBar
extends ProgressBar
## The sprint that the local player has left, only while some is missing (GDD §8.2).

var _player: PlayerBase


func _ready() -> void:
	hide()


func _process(_delta: float) -> void:
	var is_playing: bool = (
		is_instance_valid(_player)
		and _player.data.stamina_duration > 0.0
		and not _player.captivity.is_active()
	)
	value = _player.stamina.fraction() if is_playing else 1.0
	visible = value < 1.0


func watch(player: PlayerBase) -> void:
	_player = player


## The match is over.
func stop() -> void:
	set_process(false)
	hide()
