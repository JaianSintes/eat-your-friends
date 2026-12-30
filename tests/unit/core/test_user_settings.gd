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
var _path: String
var _settings: UserSettings


func before_test() -> void:
	_path = create_temp_dir("settings").path_join("settings.cfg")
	DirAccess.remove_absolute(_path)
	DirAccess.remove_absolute(_path + UserSettings.OLD_SUFFIX)
	_settings = UserSettings.new()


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
