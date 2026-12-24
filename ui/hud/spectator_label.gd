class_name SpectatorLabel
extends VBoxContainer
## Says who the spectator follows, how many ingredients are left and how to change.

@onready var _player: Label = $Player
@onready var _left: Label = $Left


func _ready() -> void:
	hide()


## `ingredients_left` are the ones in play.
func show_player(player_id: int, ingredients_left: int) -> void:
	visible = player_id != Spectator.NOBODY
	if visible:
		var names: Array[String] = [
			PlayerLabel.describe(player_id), PlayerLabel.character(player_id)
		]
		_player.text = tr("UI_HUD_WATCHING") % names
		_left.text = tr("UI_HUD_INGREDIENTS_LEFT") % ingredients_left
