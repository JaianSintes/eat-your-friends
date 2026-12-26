class_name TestUserSettings
extends GdUnitTestSuite
## The file of the settings (TECH_SPEC §9.1).

## Another value for each setting: a new one has to be added here.
const OTHERS: Dictionary[StringName, Variant] = {
	&"master_volume": 0.5,
	&"music_volume": 0.4,
	&"sfx_volume": 0.3,
	&"voice_volume": 0.2,
	&"ui_volume": 0.0,
	&"is_push_to_talk": true,
	&"voice_threshold_db": -30.0,
	&"mouse_sensitivity": 0.004,
	&"is_vertical_inverted": true,
	&"is_crouch_toggled": true,
	&"keys": {&"jump": KEY_K} as Dictionary[StringName, int],
	&"field_of_view": 100.0,
	&"does_view_roll": false,
	&"language": "es",
	&"quality": "low",
	&"window_mode": UserSettings.WindowMode.WINDOWED,
	&"resolution": Vector2i(1920, 1080),
	&"max_fps": 60,
}
const WRONG: Dictionary[StringName, Variant] = {
	&"master_volume": 1.5,
	&"voice_threshold_db": NAN,
	&"is_push_to_talk": 1,
	&"keys": {&"menu": KEY_K} as Dictionary[StringName, int],
	&"field_of_view": 120.0,
	&"language": "fr",
	&"quality": "ultra",
	&"window_mode": 7,
	&"resolution": Vector2i(10, 10),
	&"max_fps": -1,
}

var _path: String
var _settings: UserSettings


func before_test() -> void:
	_path = create_temp_dir("settings").path_join("settings.cfg")
	DirAccess.remove_absolute(_path)
	DirAccess.remove_absolute(_path + UserSettings.OLD_SUFFIX)
	_settings = UserSettings.new()


func test_the_default_values_are_right() -> void:
	assert_array(UserSettings.names()).contains_exactly_in_any_order(OTHERS.keys())
	for id: StringName in UserSettings.names():
		assert_bool(_settings.accepts(id, _settings.get(id))).override_failure_message(id).is_true()
	# In both places it is the same number.
	var balance: float = GameConfig.characters[GameConfig.INGREDIENT].fov_horizontal
	assert_float(_settings.field_of_view).is_equal(balance)
	assert_array(UserSettings.CHOICES[&"language"].slice(1)).is_equal(GameConfig.LANGUAGES)


func test_everything_comes_back_from_the_file() -> void:
	for id: StringName in OTHERS:
		assert_bool(_settings.accepts(id, OTHERS[id])).override_failure_message(id).is_true()
		assert_bool(_settings.get(id) == OTHERS[id]).override_failure_message(id).is_false()
		_settings.set(id, OTHERS[id])
	assert_int(_settings.save_to(_path)).is_equal(OK)
	var again: UserSettings = UserSettings.new()
	assert_array(again.load_from(_path)).is_empty()
	for id: StringName in OTHERS:
		assert_bool(again.get(id) == OTHERS[id]).override_failure_message(id).is_true()


func test_a_wrong_value_does_not_touch_the_rest() -> void:
	var file: ConfigFile = _create_file(UserSettings.VERSION)
	file.set_value(UserSettings.VALUES, "ui_volume", 0.25)
	for id: StringName in WRONG:
		file.set_value(UserSettings.VALUES, id, WRONG[id])
	# Of another version of the game: nobody asks for it.
	file.set_value(UserSettings.VALUES, "nothing", 1)
	file.save(_path)
	assert_array(_settings.load_from(_path)).has_size(WRONG.size())
	var defaults: UserSettings = UserSettings.new()
	for id: StringName in WRONG:
		assert_bool(_settings.get(id) == defaults.get(id)).override_failure_message(id).is_true()
	assert_float(_settings.ui_volume).is_equal(0.25)


func test_without_a_file_there_is_nothing_to_say() -> void:
	assert_array(_settings.load_from(_path)).is_empty()


## One that cannot be read at all goes the same way, but the engine writes an error.
func test_a_file_that_cannot_be_used_is_kept() -> void:
	for text: String in ["", _text_of_version(UserSettings.VERSION + 1)]:
		FileAccess.open(_path, FileAccess.WRITE).store_string(text)
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(_path)
		assert_array(_settings.load_from(_path)).has_size(1)
		assert_float(_settings.ui_volume).is_equal(1.0)
		var kept: PackedByteArray = FileAccess.get_file_as_bytes(_path + UserSettings.OLD_SUFFIX)
		assert_array(kept).is_equal(bytes)


func _text_of_version(version: int) -> String:
	var file: ConfigFile = _create_file(version)
	file.set_value(UserSettings.VALUES, "ui_volume", 0.25)
	return file.encode_to_text()


func _create_file(version: int) -> ConfigFile:
	var file: ConfigFile = ConfigFile.new()
	file.set_value(UserSettings.FILE, "version", version)
	return file
