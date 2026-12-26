class_name SpectatorLabel
extends VBoxContainer
## Says who the spectator follows, how many ingredients are left and how to change.

@onready var _player: Label = $Player
@onready var _left: Label = $Left
@onready var _keys: Label = $Keys


func _ready() -> void:
	hide()


## They can change while it watches.
func _process(_delta: float) -> void:
	if visible:
		var keys: Array[String] = [
			KeyBindings.name_of(&"spectate_next"), KeyBindings.name_of(&"spectate_previous")
		]
		_keys.text = tr("UI_HUD_SPECTATOR_KEYS") % keys


## `ingredients_left` are the ones in play.
func show_player(player_id: int, ingredients_left: int) -> void:
	visible = player_id != Spectator.NOBODY
	if visible:
		var names: Array[String] = [
			PlayerLabel.describe(player_id), PlayerLabel.character(player_id)
		]
		_player.text = tr("UI_HUD_WATCHING") % names
		_left.text = tr("UI_HUD_INGREDIENTS_LEFT") % ingredients_left
