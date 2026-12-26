class_name TestSettingsScreen
extends GdUnitTestSuite
## Every setting can be changed in its screen, that opens from both menus.

const SCREEN: PackedScene = preload("res://ui/settings/settings_screen.tscn")
const MAIN_MENU: PackedScene = preload("res://ui/menus/main_menu.tscn")
const MATCH_MENU: PackedScene = preload("res://ui/menus/match_menu.tscn")

var _locale: String


## The engine needs a moment to let go of a sound, and these can be the last tests.
func after() -> void:
	AudioManager.stop_sounds()
	await get_tree().create_timer(0.1).timeout


func before_test() -> void:
	_locale = TranslationServer.get_locale()


func after_test() -> void:
	GameConfig.start_settings("")
	TranslationServer.set_locale(_locale)


func test_every_setting_is_in_one_tab() -> void:
	var shown: Array = []
	for title: StringName in SettingsScreen.TABS:
		shown.append_array(SettingsScreen.TABS[title])
	assert_array(shown).contains_exactly_in_any_order(UserSettings.names())


func test_each_control_changes_its_setting() -> void:
	var screen: SettingsScreen = _create_screen()
	for id: StringName in UserSettings.names():
		var old: Variant = GameConfig.settings.get(id)
		var control: Control = _row(screen, id).get_child(1)
		if control is HSlider:
			var slider: HSlider = control
			slider.value = slider.min_value if old > slider.min_value else slider.max_value
		elif control is OptionButton:
			var list: OptionButton = control
			var other: int = (list.selected + 1) % list.item_count
			list.item_selected.emit(other)
		else:
			(control as CheckBox).button_pressed = not old
		var new: Variant = GameConfig.settings.get(id)
		assert_bool(old == new).override_failure_message(id).is_false()


func test_it_shows_the_values_of_now() -> void:
	GameConfig.change_setting(&"sfx_volume", 0.4)
	GameConfig.change_setting(&"max_fps", 60)
	GameConfig.change_setting(&"is_push_to_talk", true)
	var screen: SettingsScreen = _create_screen()
	assert_float((_row(screen, &"sfx_volume").get_child(1) as HSlider).value).is_equal(0.4)
	assert_str((_row(screen, &"sfx_volume").get_child(2) as Label).text).is_equal("40 %")
	assert_str((_row(screen, &"max_fps").get_child(1) as OptionButton).text).is_equal("60")
	(
		assert_bool((_row(screen, &"is_push_to_talk").get_child(1) as CheckBox).button_pressed)
		. is_true()
	)


func test_only_a_window_has_a_size() -> void:
	var screen: SettingsScreen = _create_screen()
	var sizes: OptionButton = _row(screen, &"resolution").get_child(1)
	assert_bool(sizes.disabled).is_true()
	var modes: OptionButton = _row(screen, &"window_mode").get_child(1)
	modes.item_selected.emit(UserSettings.WindowMode.WINDOWED)
	assert_bool(sizes.disabled).is_false()


## The names of the settings and of their options, in both languages.
func test_every_text_is_in_the_table() -> void:
	for id: StringName in UserSettings.names():
		var keys: Array[String] = [SettingRow.NAME_KEY % String(id).to_upper()]
		for value: Variant in UserSettings.CHOICES.get(id, []):
			var text: String = SettingRow.describe_choice(id, value)
			if text.begins_with("UI_"):
				keys.append(text)
		for key: String in keys:
			assert_str(tr(key)).is_not_equal(key)


func test_it_opens_and_closes_from_the_main_menu() -> void:
	var menu: MainMenu = auto_free(MAIN_MENU.instantiate())
	add_child(menu)
	var screen: SettingsScreen = menu.get_node("%SettingsScreen")
	(menu.get_node("%Settings") as Button).pressed.emit()
	assert_bool(screen.visible).is_true()
	assert_bool((menu.get_node("%Center") as Control).visible).is_false()
	screen.closed.emit()
	assert_bool(screen.visible).is_false()
	assert_bool((menu.get_node("%Center") as Control).visible).is_true()


## Esc goes back to the menu of the match, and only the next one closes it.
func test_over_the_match_esc_closes_only_the_settings() -> void:
	var menu: MatchMenu = auto_free(MATCH_MENU.instantiate())
	add_child(menu)
	var closed: Array[bool] = []
	menu.closed.connect(func() -> void: closed.append(true))
	(menu.get_node("%Settings") as Button).pressed.emit()
	var screen: SettingsScreen = menu.get_node("%SettingsScreen")
	assert_bool(screen.visible).is_true()
	var esc: InputEventAction = InputEventAction.new()
	esc.action = &"menu"
	esc.pressed = true
	screen._unhandled_input(esc)
	assert_bool(screen.visible).is_false()
	assert_bool(menu.visible).is_true()
	assert_array(closed).is_empty()


func _create_screen() -> SettingsScreen:
	var screen: SettingsScreen = auto_free(SCREEN.instantiate())
	add_child(screen)
	screen.open()
	return screen


func _row(screen: SettingsScreen, id: StringName) -> SettingRow:
	return screen.find_child(String(id).to_pascal_case(), true, false)
