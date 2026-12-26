class_name MatchMenu
extends Control
## The menu over the match, that goes on behind it: the voice of each one and the way out
## (GDD §8.4).

signal closed

const SLIDER_WIDTH: float = 360.0
const VOLUME_STEP: float = 0.05

## The cells of each one of the others.
var _rows: Dictionary[int, Array] = {}

@onready var _main: Control = %Main
@onready var _players: GridContainer = %Players
@onready var _alone: Label = %Alone
@onready var _back: Button = %Back
@onready var _settings: Button = %Settings
@onready var _leave: Button = %Leave
@onready var _confirmation: Control = %Confirmation
@onready var _stay: Button = %Stay
@onready var _end: Button = %End
@onready var _center: Control = %Center
@onready var _settings_screen: SettingsScreen = %SettingsScreen


func _ready() -> void:
	_back.pressed.connect(closed.emit)
	_leave.pressed.connect(ask_to_leave)
	_settings.pressed.connect(_open_settings)
	_settings_screen.closed.connect(_close_settings)
	_stay.pressed.connect(closed.emit)
	_end.pressed.connect(NetSession.leave)
	EventBus.player_left.connect(_remove_row)


func open() -> void:
	_close_settings()
	_confirmation.hide()
	_main.show()
	_show_players()
	show()
	_back.grab_focus()


## Without the host nobody can go on, so it has to say it twice.
func ask_to_leave() -> void:
	if not NetSession.is_host():
		NetSession.leave()
		return
	_close_settings()
	_main.hide()
	_confirmation.show()
	show()
	_stay.grab_focus()


func _open_settings() -> void:
	_center.hide()
	_settings_screen.open()


func _close_settings() -> void:
	_settings_screen.hide()
	_center.show()
	_settings.grab_focus()


func _show_players() -> void:
	for player_id: int in _rows.keys():
		_remove_row(player_id)
	for player_id: int in NetSession.players():
		if player_id != multiplayer.get_unique_id():
			_add_row(player_id)
	_alone.visible = _rows.is_empty()


## The rows of the rest stay: one of their sliders can be moving.
func _remove_row(player_id: int) -> void:
	for cell: Control in _rows.get(player_id, []):
		_players.remove_child(cell)
		cell.queue_free()
	_rows.erase(player_id)
	_alone.visible = _rows.is_empty()


func _add_row(player_id: int) -> void:
	var volumes: PlayerVolumes = NetSession.voice.volumes
	var label: Label = Label.new()
	# A name is not a key of the translations.
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = PlayerRows.describe(player_id)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var slider: HSlider = HSlider.new()
	slider.custom_minimum_size.x = SLIDER_WIDTH
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.max_value = 1.0
	slider.step = VOLUME_STEP
	slider.value = volumes.volume_of(player_id)
	slider.value_changed.connect(func(value: float) -> void: volumes.set_volume(player_id, value))
	var box: CheckBox = CheckBox.new()
	box.text = "UI_MENU_SILENCE"
	box.button_pressed = volumes.is_silenced(player_id)
	box.toggled.connect(func(is_on: bool) -> void: volumes.silence(player_id, is_on))
	_rows[player_id] = [label, slider, box]
	for cell: Control in _rows[player_id]:
		_players.add_child(cell)
