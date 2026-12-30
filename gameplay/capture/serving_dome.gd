class_name ServingDome
extends Node3D
## The lid of a dish that is ready (GDD §6.4): it covers it for a moment, goes up, and stays above
## it until somebody takes the dish.

## Metres over the dish, and seconds that it covers it and that it goes up.
const HEIGHT: float = 1.0
const COVER_TIME: float = 0.35
const RISE_TIME: float = 0.5

var _is_raised: bool = false
var _tween: Tween

@onready var _lid: Node3D = $Lid


func _ready() -> void:
	hide()


func set_raised(value: bool) -> void:
	if value == _is_raised:
		return
	_is_raised = value
	visible = value
	if _tween != null:
		_tween.kill()
	if not value:
		return
	_lid.position.y = 0.0
	_tween = create_tween()
	_tween.tween_interval(COVER_TIME)
	var rise: PropertyTweener = _tween.tween_property(_lid, "position:y", HEIGHT, RISE_TIME)
	rise.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
