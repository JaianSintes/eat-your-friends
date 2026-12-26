class_name SettingRow
extends HBoxContainer
## The name of a setting and what changes it: a box, a slider or a list, according to its value.

signal changed

const NAME_KEY: String = "UI_SETTING_%s"
## Of the choices with a text of their own: the setting and the value.
const CHOICE_KEY: String = "UI_CHOICE_%s_%s"
const NAME_WIDTH: float = 660.0
const CONTROL_WIDTH: float = 580.0
const VALUE_WIDTH: float = 130.0
const STEPS: int = 100
## Sliders that go in whole numbers.
const WHOLE: Array[StringName] = [&"field_of_view", &"voice_threshold_db"]

var _id: StringName
var _control: Control
var _value: Label = Label.new()


func _init(id: StringName) -> void:
	_id = id
	name = String(id).to_pascal_case()
	var label: Label = Label.new()
	label.text = NAME_KEY % String(id).to_upper()
	label.custom_minimum_size.x = NAME_WIDTH
	add_child(label)
	if UserSettings.LIMITS.has(id):
		_control = _create_slider()
	elif UserSettings.CHOICES.has(id):
		_control = _create_list()
	else:
		_control = _create_box()
	_control.custom_minimum_size.x = CONTROL_WIDTH
	add_child(_control)
	_value.custom_minimum_size.x = VALUE_WIDTH
	_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(_value)


## What it is now, without changing anything.
func show_value() -> void:
	var value: Variant = GameConfig.settings.get(_id)
	if _control is HSlider:
		var number: float = value
		if _id == &"field_of_view":
			# Until the player chooses, it is the one of the game.
			number = GameConfig.field_of_view(GameConfig.characters[GameConfig.INGREDIENT])
		(_control as HSlider).set_value_no_signal(number)
		_value.text = describe(_id, number)
	elif _control is OptionButton:
		(_control as OptionButton).select(UserSettings.CHOICES[_id].find(value))
	else:
		var is_on: bool = value
		(_control as CheckBox).set_pressed_no_signal(is_on)


func set_enabled(value: bool) -> void:
	if _control is HSlider:
		(_control as HSlider).editable = value
	else:
		(_control as BaseButton).disabled = not value


## The number of a slider, as the player reads it.
static func describe(id: StringName, value: float) -> String:
	if id == &"field_of_view":
		return "%d°" % roundi(value)
	if id == &"voice_threshold_db":
		return "%d dB" % roundi(value)
	if id == &"mouse_sensitivity":
		# 1 is the one that the game brings.
		return "%.2f" % (value / UserSettings.new().mouse_sensitivity)
	return "%d %%" % roundi(value * 100.0)


## The text of an option, or its key.
static func describe_choice(id: StringName, value: Variant) -> String:
	if value is Vector2i:
		var pixels: Vector2i = value
		return "%d × %d" % [pixels.x, pixels.y]
	if id == &"max_fps" and value != 0:
		return str(value)
	var option: String = str(value).to_upper()
	if id == &"window_mode":
		var mode: int = value
		option = UserSettings.WindowMode.keys()[mode]
	elif option.is_empty() or option == "0":
		option = "NONE"
	return CHOICE_KEY % [String(id).to_upper(), option]


func _create_slider() -> HSlider:
	var limits: Vector2 = UserSettings.LIMITS[_id]
	var slider: HSlider = HSlider.new()
	slider.min_value = limits.x
	slider.max_value = limits.y
	slider.step = 1.0 if _id in WHOLE else (limits.y - limits.x) / STEPS
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(_change)
	return slider


func _create_list() -> OptionButton:
	var list: OptionButton = OptionButton.new()
	for value: Variant in UserSettings.CHOICES[_id]:
		list.add_item(describe_choice(_id, value))
	list.item_selected.connect(func(index: int) -> void: _change(UserSettings.CHOICES[_id][index]))
	return list


func _create_box() -> CheckBox:
	var box: CheckBox = CheckBox.new()
	box.toggled.connect(_change)
	return box


func _change(value: Variant) -> void:
	GameConfig.change_setting(_id, value)
	show_value()
	changed.emit()
