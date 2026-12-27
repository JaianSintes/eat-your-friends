class_name MicrophoneMeter
extends VBoxContainer
## How loud the microphone hears the player, next to the threshold, and the way to choose another
## one: Steam records the voice, so it is chosen there.

## Seconds that the bar takes to go down all the way. It goes up at once.
const FALL_TIME: float = 1.0

var _capture: VoiceCapture
var _level_db: float = -INF

@onready var _bar: ProgressBar = %Level
@onready var _name: Label = %Name
@onready var _choose: Button = %Choose


func _ready() -> void:
	var limits: Vector2 = UserSettings.LIMITS[&"voice_threshold_db"]
	_bar.min_value = limits.x
	# The same as the threshold, that is just over it.
	_bar.max_value = limits.y
	_bar.value = limits.x
	_name.custom_minimum_size.x = SettingRow.NAME_WIDTH
	_bar.custom_minimum_size.x = SettingRow.CONTROL_WIDTH
	_choose.pressed.connect(SteamService.open_settings)
	_choose.disabled = not SteamService.is_available
	visibility_changed.connect(_on_visibility_changed)
	_on_visibility_changed()


func _process(delta: float) -> void:
	var fall: float = (_bar.max_value - _bar.min_value) / FALL_TIME * delta
	_level_db = maxf(_hear(delta), maxf(_level_db - fall, _bar.min_value))
	_bar.value = _level_db
	var is_loud: bool = _level_db >= GameConfig.settings.voice_threshold_db
	_bar.modulate = Color.WHITE if is_loud else Color(1.0, 1.0, 1.0, 0.5)


## Only one at a time can read what Steam records: with a voice chat, it is the one who does.
func _hear(delta: float) -> float:
	var chat: VoiceChat = get_tree().get_first_node_in_group(VoiceChat.GROUP)
	if chat != null:
		_stop()
		return chat.test_microphone()
	if _capture == null:
		_capture = VoiceCapture.new(SteamVoice.new(), 0.0)
	_capture.advance(delta, false, false)
	return _capture.take_level()


func _on_visibility_changed() -> void:
	var is_seen: bool = is_visible_in_tree()
	set_process(is_seen and SteamService.is_available)
	if not is_seen:
		_stop()


func _exit_tree() -> void:
	_stop()


func _stop() -> void:
	if _capture != null:
		_capture.stop()
		_capture = null
