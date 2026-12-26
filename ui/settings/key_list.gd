class_name KeyList
extends VBoxContainer
## The keys of all the actions, by who uses them, and the way back to the default ones.

const TITLES: Dictionary[int, String] = {
	KeyBindings.PLAYERS: "UI_SETTINGS_KEYS_PLAYERS",
	KeyBindings.Role.INGREDIENT: "UI_SETTINGS_KEYS_INGREDIENT",
	KeyBindings.Role.CHEF: "UI_SETTINGS_KEYS_CHEF",
	KeyBindings.Role.SPECTATOR: "UI_SETTINGS_KEYS_SPECTATOR",
}

## Of the letters, in pixels of 1920 x 1080.

var _rows: Array[KeyRow] = []


func _init() -> void:
	name = "Keys"
	add_theme_constant_override("separation", SettingsScreen.SEPARATION)
	for roles: int in TITLES:
		var title: Label = Label.new()
		title.text = TITLES[roles]
		title.theme_type_variation = &"SectionTitle"
		add_child(title)
		for action: StringName in KeyBindings.ROLES:
			if _group_of(action) == roles:
				_add_row(action)
	var reset: Button = Button.new()
	reset.name = "Reset"
	reset.theme_type_variation = &"QuietButton"
	reset.text = "UI_SETTINGS_DEFAULT_KEYS"
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.pressed.connect(_on_reset_pressed)
	add_child(reset)


func show_value() -> void:
	for row: KeyRow in _rows:
		row.show_key()


## What everybody uses goes with what both players use.
static func _group_of(action: StringName) -> int:
	var roles: int = KeyBindings.ROLES[action]
	return KeyBindings.PLAYERS if roles == KeyBindings.EVERYBODY else roles


func _add_row(action: StringName) -> void:
	var row: KeyRow = KeyRow.new(action)
	# One key can change the warnings of the others.
	row.changed.connect(show_value)
	_rows.append(row)
	add_child(row)


func _on_reset_pressed() -> void:
	var none: Dictionary[StringName, int] = {}
	GameConfig.change_setting(&"keys", none)
	show_value()
