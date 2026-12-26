class_name SpectatorLabel
extends VBoxContainer
## Says who the spectator follows, how many ingredients are left and how to change.

var _watched: int = Spectator.NOBODY
var _ingredients: int = 0

@onready var _player: Label = $Player
@onready var _left: Label = $Left


func _ready() -> void:
	hide()


## The language can change while it watches.
func _process(_delta: float) -> void:
	if not visible:
		return
	var names: Array[String] = [PlayerLabel.describe(_watched), PlayerLabel.character(_watched)]
	_player.text = tr("UI_HUD_WATCHING") % names
	_left.text = tr("UI_HUD_INGREDIENTS_LEFT") % _ingredients


## `ingredients_left` are the ones in play.
func show_player(player_id: int, ingredients_left: int) -> void:
	_watched = player_id
	_ingredients = ingredients_left
	visible = player_id != Spectator.NOBODY
	_process(0.0)
