class_name ChoiceWheel
extends Control
## A wheel to choose one of a few things with the mouse, while the match goes on: the character
## can walk, but the camera does not turn. It decides nothing.

const STYLE: StringName = &"ChoiceButton"
## Pixels from the middle to each option.
const RADIUS: float = 230.0
## At least. A long name makes it wider.
const OPTION_SIZE: Vector2 = Vector2(300.0, 88.0)
## Pixels that the mouse has to move to point at one, and the farthest that it counts.
const NEAREST: float = 24.0
const FARTHEST: float = 90.0
const NEXT: StringName = &"slot_next"
const PREVIOUS: StringName = &"slot_prev"
const CONFIRM: StringName = &"use_item"
const CANCEL: Array[StringName] = [&"throw_item", &"menu"]

var _player: PlayerBase
## The key that has opened it. Again, it chooses too.
var _action: StringName
var _on_chosen: Callable
var _chosen: int = 0
var _pointer: Vector2 = Vector2.ZERO
var _buttons: Array[Button] = []

@onready var _help: Label = %Help


func _ready() -> void:
	hide()
	set_process(false)


func _process(_delta: float) -> void:
	var is_free: bool = (
		is_instance_valid(_player)
		and _player.can_move
		and not _player.captivity.is_active()
		and not _player.knockdown.is_active()
	)
	if not is_free or not PlayerInput.is_captured():
		close()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		_point(motion.screen_relative)
	elif event.is_action_pressed(CONFIRM) or event.is_action_pressed(_action):
		_on_chosen.call(_chosen)
		close()
	elif CANCEL.any(func(action: StringName) -> bool: return event.is_action_pressed(action)):
		close()
	elif event.is_action_pressed(NEXT):
		_mark(_chosen + 1)
	elif event.is_action_pressed(PREVIOUS):
		_mark(_chosen - 1)
	else:
		return
	get_viewport().set_input_as_handled()


## `options` are texts or their keys, `now`, the one that is already chosen, and `on_chosen` hears
## the index of the new one.
func open(
	player: PlayerBase, options: Array[String], now: int, action: StringName, on_chosen: Callable
) -> void:
	if options.is_empty():
		return
	_player = player
	_action = action
	_on_chosen = on_chosen
	_pointer = Vector2.ZERO
	_place(options)
	_mark(now)
	_help.text = (
		tr("UI_HUD_WHEEL") % [KeyBindings.name_of(CONFIRM), KeyBindings.name_of(CANCEL[0])]
	)
	player.input.is_choosing = true
	show()
	set_process(true)


func close() -> void:
	if visible and is_instance_valid(_player):
		_player.input.is_choosing = false
	hide()
	set_process(false)


## Around the middle, from above and to the right.
func _place(options: Array[String]) -> void:
	for button: Button in _buttons:
		button.queue_free()
	_buttons.clear()
	for index: int in options.size():
		var button: Button = Button.new()
		button.theme_type_variation = STYLE
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.text = options[index]
		add_child(button)
		button.size = OPTION_SIZE
		var way: Vector2 = Vector2.UP.rotated(TAU * index / options.size())
		button.position = size * 0.5 + way * RADIUS - button.size * 0.5
		_buttons.append(button)


func _point(motion: Vector2) -> void:
	_pointer = (_pointer + motion).limit_length(FARTHEST)
	if _pointer.length() >= NEAREST:
		var turn: float = fposmod(Vector2.UP.angle_to(_pointer), TAU) / TAU
		_mark(roundi(turn * _buttons.size()))


func _mark(index: int) -> void:
	_chosen = posmod(index, _buttons.size())
	for other: int in _buttons.size():
		_buttons[other].set_pressed_no_signal(other == _chosen)
