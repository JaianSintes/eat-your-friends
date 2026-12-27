class_name KeyRow
extends HBoxContainer
## An action and its key. Its button waits for the next key or button of the mouse; Esc leaves
## everything as it was.

signal changed

const NAME_KEY: String = "UI_ACTION_%s"
const WARNING: Color = Color(1.0, 0.75, 0.3)

var _action: StringName
var _button: Button = Button.new()
var _warning: Label = Label.new()


func _init(action: StringName) -> void:
	_action = action
	name = String(action).to_pascal_case()
	var label: Label = Label.new()
	label.text = NAME_KEY % String(action).to_upper()
	label.custom_minimum_size.x = SettingRow.NAME_WIDTH
	add_child(label)
	_button.custom_minimum_size.x = SettingRow.CONTROL_WIDTH * 0.5
	_button.toggle_mode = true
	_button.theme_type_variation = &"ChoiceButton"
	_button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_button.toggled.connect(_on_toggled)
	add_child(_button)
	_warning.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_warning.modulate = WARNING
	_warning.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_warning.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# With several, only the start fits.
	_warning.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_warning)


## Not in `_init`: the engine turns it on again just before this.
func _ready() -> void:
	set_process_input(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		show_key()


## Before the interface: while it waits, no key does anything else.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		_button.button_pressed = false
		return
	var is_key: bool = event is InputEventKey or event is InputEventMouseButton
	if not is_key or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	# The second click of who presses the row twice is not its new key.
	if event is InputEventMouseButton and (event as InputEventMouseButton).double_click:
		return
	var code: int = KeyBindings.code_from(event)
	if code != KeyBindings.NOTHING:
		var keys: Dictionary[StringName, int] = GameConfig.settings.keys
		GameConfig.change_setting(&"keys", KeyBindings.with(keys, _action, code))
	elif not event.is_action(&"menu"):
		return
	_button.button_pressed = false
	changed.emit()


func show_key() -> void:
	_button.text = KeyBindings.name_of(_action)
	var others: PackedStringArray = []
	for other: StringName in KeyBindings.find_conflicts(_action):
		others.append(tr(NAME_KEY % String(other).to_upper()))
	_warning.text = "" if others.is_empty() else tr("UI_SETTINGS_SAME_KEY") % ", ".join(others)
	_warning.tooltip_text = _warning.text


func _on_toggled(is_waiting: bool) -> void:
	set_process_input(is_waiting)
	if is_waiting:
		_button.text = tr("UI_SETTINGS_PRESS_KEY")
	else:
		show_key()
