class_name RoleScreen
extends Control
## The card of the own role while the match loads. It stays until there has been time to read
## it, or until its key, but never before everybody has loaded. No key of the match closes it:
## somebody that is already running or talking would lose it unread.

## The longest card takes this at a normal reading speed.
const READ_SECONDS: float = 10.0
const ACTION: StringName = &"close_card"

var _left: float = READ_SECONDS
var _has_started: bool = false
var _character: StringName

@onready var _card: RoleCard = %Card
@onready var _hint: Label = %Hint


func _process(delta: float) -> void:
	_left -= delta
	if _has_started and _left <= 0.0:
		stop()
	else:
		# The language and the keys can change meanwhile.
		_write()


func _unhandled_input(event: InputEvent) -> void:
	if _has_started and event.is_action_pressed(ACTION):
		stop()


func show_character(character: StringName) -> void:
	_character = character
	_write()


## Everybody has loaded: the match goes on behind it.
func allow_closing() -> void:
	_has_started = true
	_write()


func stop() -> void:
	hide()
	set_process(false)
	set_process_unhandled_input(false)


func _write() -> void:
	if not _character.is_empty():
		_card.show_character(_character)
	if _has_started:
		_hint.text = tr("UI_CARD_START") % KeyBindings.name_of(ACTION)
