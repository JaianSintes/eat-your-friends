class_name TestSettingsEffects
extends GdUnitTestSuite
## What changes when a setting does, and that it is saved.

const CONFIG: GDScript = preload("res://autoloads/game_config.gd")
const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")

var _path: String
var _locale: String


func before_test() -> void:
	_path = create_temp_dir("effects").path_join("settings.cfg")
	DirAccess.remove_absolute(_path)
	_locale = TranslationServer.get_locale()


func after_test() -> void:
	GameConfig.start_settings("")
	TranslationServer.set_locale(_locale)


func test_each_volume_is_the_one_of_its_bus() -> void:
	for id: StringName in SettingsEffects.VOLUMES:
		GameConfig.change_setting(id, 0.5)
		var bus: int = AudioServer.get_bus_index(SettingsEffects.VOLUMES[id])
		assert_int(bus).is_greater_equal(0)
		assert_float(AudioServer.get_bus_volume_linear(bus)).is_equal_approx(0.5, 0.001)
	assert_int(SettingsEffects.VOLUMES.size()).is_equal(AudioServer.bus_count)


func test_the_picture_and_the_language_change_at_once() -> void:
	GameConfig.change_setting(&"quality", "low")
	assert_bool(GameConfig.graphics.has_flashlight_shadow).is_false()
	GameConfig.change_setting(&"max_fps", 60)
	assert_int(Engine.max_fps).is_equal(60)
	GameConfig.change_setting(&"language", "es")
	assert_str(TranslationServer.get_locale()).is_equal("es")


## The settings can be opened in the middle of a match.
func test_the_quality_reaches_the_flashlights_that_already_exist() -> void:
	var player: PlayerBase = auto_free(PLAYER.instantiate())
	add_child(player)
	var light: SpotLight3D = player.get_node("Head/Flashlight")
	for quality: String in ["high", "low", "medium", "low", "high"]:
		GameConfig.change_setting(&"quality", quality)
		assert_bool(light.shadow_enabled).is_equal(quality != "low")


func test_the_chosen_language_wins_over_the_one_of_steam() -> void:
	var config: Node = auto_free(CONFIG.new())
	add_child(config)
	config.call("use_language_of_steam", "spanish")
	assert_str(TranslationServer.get_locale()).is_equal("es")
	config.call("change_setting", &"language", "en")
	config.call("use_language_of_steam", "latam")
	assert_str(TranslationServer.get_locale()).is_equal("en")
	config.call("change_setting", &"language", "")
	assert_str(TranslationServer.get_locale()).is_equal("es")


## The tools give one to the instances, so that they do not take the processor from each other.
func test_without_a_choice_the_limit_of_the_command_line_stays() -> void:
	Engine.max_fps = 60
	var config: Node = auto_free(CONFIG.new())
	add_child(config)
	assert_int(Engine.max_fps).is_equal(60)
	for limit: int in [30, 0]:
		config.call("change_setting", &"max_fps", limit)
		assert_int(Engine.max_fps).is_equal(limit if limit > 0 else 60)
	Engine.max_fps = 0


func test_what_the_file_says_is_applied_at_the_start() -> void:
	var saved: UserSettings = UserSettings.new()
	saved.master_volume = 0.5
	saved.quality = "low"
	saved.language = "es"
	saved.save_to(_path)
	GameConfig.start_settings(_path)
	assert_float(AudioServer.get_bus_volume_linear(0)).is_equal_approx(0.5, 0.001)
	assert_bool(GameConfig.graphics.has_flashlight_shadow).is_false()
	assert_str(TranslationServer.get_locale()).is_equal("es")


## The size is only of the window mode, and without a screen there is no room for it.
func test_the_window_takes_the_chosen_mode() -> void:
	var window: Window = auto_free(Window.new())
	var settings: UserSettings = UserSettings.new()
	for mode: UserSettings.WindowMode in SettingsEffects.MODES:
		if mode != UserSettings.WindowMode.WINDOWED:
			settings.window_mode = mode
			SettingsEffects.apply_window(settings, window)
			assert_int(window.mode).is_equal(SettingsEffects.MODES[mode])
	assert_int(SettingsEffects.MODES.size()).is_equal(UserSettings.WindowMode.size())


func test_a_wrong_value_changes_nothing() -> void:
	var heard: Array[StringName] = []
	var hear: Callable = func(id: StringName) -> void: heard.append(id)
	EventBus.settings_changed.connect(hear)
	assert_bool(GameConfig.change_setting(&"max_fps", 30)).is_true()
	GameConfig.change_setting(&"max_fps", 0)
	assert_bool(GameConfig.change_setting(&"max_fps", 61)).is_false()
	assert_int(Engine.max_fps).is_equal(0)
	EventBus.settings_changed.disconnect(hear)
	assert_array(heard).is_equal([&"max_fps", &"max_fps"])


func test_what_changes_is_saved() -> void:
	var config: Node = auto_free(CONFIG.new())
	add_child(config)
	config.set("_settings_path", _path)
	config.call("change_setting", &"max_fps", 60)
	assert_bool(FileAccess.file_exists(_path)).is_false()
	# Also when the game closes before the delay.
	remove_child(config)
	var saved: UserSettings = UserSettings.new()
	saved.load_from(_path)
	assert_int(saved.max_fps).is_equal(60)


func test_only_the_ingredients_choose_their_field_of_view() -> void:
	var player: PlayerBase = auto_free(PLAYER.instantiate())
	var chef: PlayerBase = auto_free(CHEF.instantiate())
	# Until then it is the one of the data of each one.
	player.data = player.data.duplicate()
	player.data.fov_horizontal = 85.0
	add_child(player)
	add_child(chef)
	player._process(0.1)
	assert_float(_fov(player)).is_equal(85.0)
	GameConfig.change_setting(&"field_of_view", 100.0)
	player._process(0.1)
	chef._process(0.1)
	assert_float(_fov(player)).is_equal(100.0)
	assert_float(_fov(chef)).is_equal(chef.data.fov_horizontal)


func test_the_window_fits_in_the_screen() -> void:
	var screen: Vector2i = Vector2i(1920, 1040)
	assert_vector(SettingsEffects.fit(Vector2i(1280, 720), screen)).is_equal(Vector2i(1280, 720))
	var size: Vector2i = SettingsEffects.fit(Vector2i(3840, 2160), screen)
	assert_int(size.y).is_equal(1040)
	assert_float(float(size.x) / size.y).is_equal_approx(16.0 / 9.0, 0.01)


func test_the_frame_of_the_window_is_in_the_screen_too() -> void:
	var room: Rect2i = Rect2i(100, 0, 2560, 1392)
	var frame: Vector2i = Vector2i(16, 39)
	var corner: Vector2i = Vector2i(8, 31)
	for size: Vector2i in UserSettings.CHOICES[&"resolution"]:
		var inside: Rect2i = SettingsEffects.place_in(room, size, frame, corner)
		var outside: Rect2i = Rect2i(inside.position - corner, inside.size + frame)
		assert_bool(room.encloses(outside)).override_failure_message(str(outside)).is_true()


func _fov(player: PlayerBase) -> float:
	return (player.get_node("Head/Camera") as Camera3D).fov
