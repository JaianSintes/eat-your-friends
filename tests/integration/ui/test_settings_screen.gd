class_name TestSettingsScreen
extends GdUnitTestSuite
## Every setting can be changed in its screen, that opens from both menus.

const SCREEN: PackedScene = preload("res://ui/settings/settings_screen.tscn")
const MAIN_MENU: PackedScene = preload("res://ui/menus/main_menu.tscn")
const MATCH_MENU: PackedScene = preload("res://ui/menus/match_menu.tscn")
const ROLE_SCREEN: PackedScene = preload("res://ui/hud/role_screen.tscn")
const SPECTATOR_LABEL: PackedScene = preload("res://ui/hud/spectator_label.tscn")

var _locale: String


## In the place of the match, that opens and closes its menu.
class Behind:
	extends Node
	var heard: int = 0

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed("menu"):
			heard += 1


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
	for id: StringName in _in_rows():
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
	var degrees: float = GameConfig.characters[GameConfig.INGREDIENT].fov_horizontal
	assert_float((_row(screen, &"field_of_view").get_child(1) as HSlider).value).is_equal(degrees)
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
		if id == &"keys":
			keys.clear()
		for value: Variant in UserSettings.CHOICES.get(id, []):
			var text: String = SettingRow.describe_choice(id, value)
			if text.begins_with("UI_"):
				keys.append(text)
		_check_texts(keys)
	for action: StringName in KeyBindings.ROLES:
		_check_texts([KeyRow.NAME_KEY % String(action).to_upper()])
	for button: int in KeyBindings.BUTTONS:
		_check_texts([KeyBindings.BUTTON_KEY % button])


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


## The texts with a value inside are written by the code: the engine does not translate them.
func test_what_is_already_written_changes_with_the_language() -> void:
	GameConfig.change_setting(&"language", "en")
	var menu: MainMenu = auto_free(MAIN_MENU.instantiate())
	add_child(menu)
	(menu.get_node("%Settings") as Button).pressed.emit()
	var card: RoleScreen = auto_free(ROLE_SCREEN.instantiate())
	add_child(card)
	card.show_character(&"potato")
	card.allow_closing()
	var watching: SpectatorLabel = auto_free(SPECTATOR_LABEL.instantiate())
	add_child(watching)
	watching.show_player(1, 3)
	var labels: Array[Label] = [
		menu.get_node("%Version"), card.get_node("%Hint"), watching.get_node("Left")
	]
	labels.append_array([card.find_child("Abilities", true, false), watching.get_node("Player")])
	var english: Array[String] = _texts(labels)
	GameConfig.change_setting(&"language", "es")
	(menu.get_node("%SettingsScreen") as SettingsScreen).closed.emit()
	card._process(0.0)
	watching._process(0.0)
	var spanish: Array[String] = _texts(labels)
	for index: int in labels.size():
		assert_str(english[index]).is_not_empty()
		assert_str(spanish[index]).is_not_equal(english[index])


## Esc goes back to the menu of the match, and only the next one closes it.
func test_over_the_match_esc_closes_only_the_settings() -> void:
	var behind: Behind = auto_free(Behind.new())
	add_child(behind)
	var menu: MatchMenu = MATCH_MENU.instantiate()
	behind.add_child(menu)
	var closed: Array[bool] = []
	menu.closed.connect(func() -> void: closed.append(true))
	(menu.get_node("%Settings") as Button).pressed.emit()
	var screen: SettingsScreen = menu.get_node("%SettingsScreen")
	assert_bool(screen.visible).is_true()
	var esc: InputEventAction = InputEventAction.new()
	esc.action = &"menu"
	esc.pressed = true
	get_viewport().push_input(esc)
	assert_bool(screen.visible).is_false()
	assert_bool(menu.visible).is_true()
	assert_array(closed).is_empty()
	assert_int(behind.heard).is_equal(0)
	get_viewport().push_input(esc)
	assert_int(behind.heard).is_equal(1)


func test_an_action_takes_the_next_key() -> void:
	var screen: SettingsScreen = _create_screen()
	_show_controls(screen)
	_press(screen, &"jump", KEY_K)
	assert_str(_key_button(screen, &"jump").text).is_equal("K")
	assert_int(KeyBindings.code_of(&"jump")).is_equal(KEY_K)
	assert_dict(GameConfig.settings.keys).has_size(1)
	assert_bool(_key_button(screen, &"jump").button_pressed).is_false()


## The same keys that press a button of the interface: letting them go does not press it again.
func test_the_keys_of_the_interface_can_be_chosen_too() -> void:
	var screen: SettingsScreen = _create_screen()
	_show_controls(screen)
	for key: Key in [KEY_ENTER, KEY_SPACE]:
		_press(screen, &"grab", key)
		assert_int(KeyBindings.code_of(&"grab")).is_equal(key)
		assert_bool(_key_button(screen, &"grab").button_pressed).is_false()


func test_a_double_click_on_a_row_does_not_choose_the_click() -> void:
	var screen: SettingsScreen = _create_screen()
	_show_controls(screen)
	_key_button(screen, &"jump").button_pressed = true
	for is_double: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.double_click = is_double
		get_viewport().push_input(click)
		assert_bool(_key_button(screen, &"jump").button_pressed).is_equal(is_double)
	assert_int(KeyBindings.code_of(&"jump")).is_equal(-MOUSE_BUTTON_LEFT)


func test_without_a_row_waiting_no_key_changes_anything() -> void:
	var screen: SettingsScreen = _create_screen()
	_show_controls(screen)
	_type(KEY_K)
	assert_dict(GameConfig.settings.keys).is_empty()


func test_esc_leaves_the_key_as_it_was() -> void:
	var screen: SettingsScreen = _create_screen()
	_show_controls(screen)
	_press(screen, &"jump", KEY_ESCAPE)
	assert_str(_key_button(screen, &"jump").text).is_equal(KeyBindings.name_of(&"jump"))
	assert_dict(GameConfig.settings.keys).is_empty()
	assert_bool(_key_button(screen, &"jump").button_pressed).is_false()


func test_the_same_key_twice_warns_in_both_until_the_default_ones_come_back() -> void:
	var screen: SettingsScreen = _create_screen()
	_show_controls(screen)
	_press(screen, &"flashlight", KEY_Q)
	assert_str(_warning(screen, &"flashlight")).contains(tr("UI_ACTION_ABILITY"))
	assert_str(_warning(screen, &"ability")).contains(tr("UI_ACTION_FLASHLIGHT"))
	assert_str(_warning(screen, &"smell")).is_empty()
	(screen.find_child("Reset", true, false) as Button).pressed.emit()
	assert_str(_warning(screen, &"flashlight")).is_empty()
	assert_int(KeyBindings.code_of(&"flashlight")).is_equal(KEY_F)


func _check_texts(keys: Array[String]) -> void:
	for key: String in keys:
		assert_str(tr(key)).is_not_equal(key)


## The ones with a row of their own.
func _in_rows() -> Array[StringName]:
	var names: Array[StringName] = UserSettings.names()
	names.erase(&"keys")
	return names


func _show_controls(screen: SettingsScreen) -> void:
	var tabs: TabContainer = screen.get_node("%Tabs")
	tabs.current_tab = SettingsScreen.TABS.keys().find(&"UI_SETTINGS_CONTROLS")


## By the way of the real events, so that any other row that listens is noticed.
func _press(screen: SettingsScreen, action: StringName, key: Key) -> void:
	_key_button(screen, action).grab_focus()
	_type(KEY_ENTER)
	assert_bool(_key_button(screen, action).button_pressed).is_true()
	_type(key)


func _type(key: Key) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = is_pressed
		get_viewport().push_input(event)


func _key_button(screen: SettingsScreen, action: StringName) -> Button:
	var row: Node = screen.find_child(String(action).to_pascal_case(), true, false)
	return row.get_child(1)


func _warning(screen: SettingsScreen, action: StringName) -> String:
	return (_key_button(screen, action).get_parent().get_child(2) as Label).text


func _create_screen() -> SettingsScreen:
	var screen: SettingsScreen = auto_free(SCREEN.instantiate())
	add_child(screen)
	screen.open()
	return screen


func _texts(labels: Array[Label]) -> Array[String]:
	var texts: Array[String] = []
	for label: Label in labels:
		texts.append(label.text)
	return texts


func _row(screen: SettingsScreen, id: StringName) -> SettingRow:
	return screen.find_child(String(id).to_pascal_case(), true, false)
