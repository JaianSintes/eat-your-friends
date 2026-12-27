class_name SettingsScreen
extends Control
## Every setting of the player (GDD §8.4), from the main menu and over the match, that goes on
## behind it. A change counts at once: there is nothing to accept.

signal closed

## The settings of each tab, in order.
const TABS: Dictionary[StringName, Array] = {
	&"UI_SETTINGS_GAME": [&"language", &"field_of_view", &"does_view_roll"],
	&"UI_SETTINGS_CONTROLS":
	[&"mouse_sensitivity", &"is_vertical_inverted", &"is_crouch_toggled", &"keys"],
	&"UI_SETTINGS_PICTURE": [&"quality", &"window_mode", &"resolution", &"max_fps"],
	&"UI_SETTINGS_SOUND":
	[&"master_volume", &"music_volume", &"sfx_volume", &"voice_volume", &"ui_volume"],
	&"UI_SETTINGS_VOICE": [&"is_push_to_talk", &"voice_threshold_db"],
}
const VOICE: StringName = &"UI_SETTINGS_VOICE"
const SEPARATION: int = 20
const MARGIN: int = 28

var _rows: Dictionary[StringName, SettingRow] = {}
var _keys: KeyList = KeyList.new()

@onready var _tabs: TabContainer = %Tabs
@onready var _back: Button = %Back
@onready var _microphone: MicrophoneMeter = %Microphone


func _ready() -> void:
	for title: StringName in TABS:
		_tabs.add_child(_create_tab(title))
	_microphone.reparent(_tabs.get_node("%s/Scroll/Rows" % VOICE))
	_back.pressed.connect(closed.emit)


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("menu"):
		# What is behind does not close too.
		get_viewport().set_input_as_handled()
		closed.emit()


func open() -> void:
	for row: SettingRow in _rows.values():
		row.show_value()
	_keys.show_value()
	_update_resolution()
	show()
	_tabs.get_tab_bar().grab_focus()


func _create_tab(title: StringName) -> Control:
	var tab: MarginContainer = MarginContainer.new()
	# It is the text of the tab, and the engine translates it.
	tab.name = title
	for side: String in ["left", "top", "right", "bottom"]:
		tab.add_theme_constant_override("margin_%s" % side, MARGIN)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.name = "Rows"
	rows.add_theme_constant_override("separation", SEPARATION)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(rows)
	tab.add_child(scroll)
	for id: StringName in TABS[title]:
		if id == &"keys":
			rows.add_child(_keys)
			continue
		var row: SettingRow = SettingRow.new(id)
		row.changed.connect(_update_resolution)
		_rows[id] = row
		rows.add_child(row)
	return tab


## Only a window has a size of its own.
func _update_resolution() -> void:
	var mode: UserSettings.WindowMode = GameConfig.settings.window_mode
	_rows[&"resolution"].set_enabled(mode == UserSettings.WindowMode.WINDOWED)
