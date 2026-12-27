class_name CreditsScreen
extends Control
## Who made the game and what it uses, and the licences of all of it (GDD §8.4).

signal closed

const SECTIONS: Dictionary[bool, String] = {false: "UI_CREDITS_ASSETS", true: "UI_CREDITS_SOFTWARE"}

@onready var _list: VBoxContainer = %List
@onready var _scroll: ScrollContainer = %Scroll
@onready var _licences: TextEdit = %Licences
@onready var _show_licences: Button = %ShowLicences
@onready var _back: Button = %Back


func _ready() -> void:
	var entries: Array[Credits.Entry] = Credits.read()
	for is_software: bool in SECTIONS:
		_add_text(SECTIONS[is_software], &"SectionTitle").auto_translate_mode = (
			Node.AUTO_TRANSLATE_MODE_ALWAYS
		)
		for entry: Credits.Entry in entries:
			if entry.is_software == is_software:
				_add_text("%s · %s · %s" % [entry.title, entry.author, entry.licence], &"SmallText")
				_add_text(entry.source, &"NoteText")
	_show_licences.toggled.connect(_on_licences_toggled)
	_back.pressed.connect(closed.emit)


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		closed.emit()


func open() -> void:
	_show_licences.button_pressed = false
	_scroll.scroll_vertical = 0
	show()
	_back.grab_focus()


## They are long, so they are only written when somebody asks for them.
func _on_licences_toggled(is_on: bool) -> void:
	if is_on and _licences.text.is_empty():
		_licences.text = Credits.licence_texts()
	_licences.visible = is_on
	_scroll.visible = not is_on


func _add_text(text: String, style: StringName) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = style
	# Names, and not keys.
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(label)
	return label
