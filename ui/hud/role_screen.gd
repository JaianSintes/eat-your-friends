class_name RoleScreen
extends Control
## The card of the own role while the match loads. It stays until there has been time to read
## it, or until any key, but never before everybody has loaded.

## The longest card takes this at a normal reading speed.
const READ_SECONDS: float = 10.0

var _left: float = READ_SECONDS
var _has_started: bool = false

@onready var _card: RoleCard = %Card
@onready var _hint: Label = %Hint


func _process(delta: float) -> void:
	_left -= delta
	if _has_started and _left <= 0.0:
		stop()


func _input(event: InputEvent) -> void:
	var is_press: bool = event is InputEventKey or event is InputEventMouseButton
	if _has_started and is_press and event.is_pressed() and not event.is_echo():
		# The same key also does what it does in the match.
		stop()


func show_character(character: StringName) -> void:
	_card.show_character(character)


## Everybody has loaded: the match goes on behind it.
func allow_closing() -> void:
	_has_started = true
	_hint.text = "UI_CARD_START"


func stop() -> void:
	hide()
	set_process(false)
	set_process_input(false)
