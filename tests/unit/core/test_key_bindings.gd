class_name TestKeyBindings
extends GdUnitTestSuite
## The keys of the actions: which ones they can have, and which ones clash.


func after_test() -> void:
	_give({})


func test_without_changes_every_action_has_its_default_key() -> void:
	_give({&"jump": KEY_K})
	_give({})
	assert_int(KeyBindings.code_of(&"jump")).is_equal(KEY_SPACE)
	assert_int(KeyBindings.code_of(&"spectate_next")).is_equal(-MOUSE_BUTTON_LEFT)


func test_every_action_of_the_game_can_change_but_the_menu() -> void:
	var actions: Array[StringName] = []
	for property: Dictionary in ProjectSettings.get_property_list():
		var path: String = property["name"]
		if path.begins_with("input/") and not path.begins_with("input/ui_"):
			actions.append(StringName(path.trim_prefix("input/")))
	actions.erase(&"menu")
	assert_array(actions).contains_exactly_in_any_order(KeyBindings.ROLES.keys())


func test_a_changed_key_replaces_the_default_one() -> void:
	_give({&"jump": KEY_K, &"interact": -MOUSE_BUTTON_LEFT})
	assert_bool(InputMap.event_is_action(_key(KEY_K), &"jump")).is_true()
	assert_bool(InputMap.event_is_action(_key(KEY_SPACE), &"jump")).is_false()
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	assert_bool(InputMap.event_is_action(click, &"interact")).is_true()


## Only what is changed is kept: a new version of the game can bring other default ones.
func test_going_back_to_the_default_key_is_not_a_change() -> void:
	var none: Dictionary[StringName, int] = {}
	var changed: Dictionary[StringName, int] = KeyBindings.with(none, &"jump", KEY_K)
	assert_dict(none).is_empty()
	assert_dict(changed).contains_key_value(&"jump", KEY_K)
	assert_dict(KeyBindings.with(changed, &"jump", KEY_SPACE)).is_empty()


func test_only_the_same_role_has_conflicts() -> void:
	for action: StringName in KeyBindings.ROLES:
		(
			assert_array(KeyBindings.find_conflicts(action))
			. override_failure_message("the default key of %s is of another one too" % action)
			. is_empty()
		)
	# The E of who grabs and of who uses things.
	assert_int(KeyBindings.code_of(&"grab")).is_equal(KeyBindings.code_of(&"interact"))
	_give({&"flashlight": KEY_Q})
	assert_array(KeyBindings.find_conflicts(&"flashlight")).contains_exactly([&"ability"])
	assert_array(KeyBindings.find_conflicts(&"ability")).contains_exactly([&"flashlight"])
	assert_array(KeyBindings.find_conflicts(&"smell")).is_empty()
	_give({&"smell": KEY_W})
	assert_array(KeyBindings.find_conflicts(&"smell")).contains_exactly([&"move_forward"])


func test_some_keys_cannot_be_chosen() -> void:
	assert_int(KeyBindings.code_from(_key(KEY_K), &"jump")).is_equal(KEY_K)
	for key: Key in [KEY_ESCAPE, KEY_META, KEY_NONE]:
		assert_int(KeyBindings.code_from(_key(key), &"jump")).is_equal(KeyBindings.NOTHING)


## Nobody can hold it.
func test_the_wheel_is_only_for_what_is_not_held() -> void:
	var wheel: InputEventMouseButton = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	for action: StringName in KeyBindings.ROLES:
		var expected: int = KeyBindings.NOTHING
		if action not in KeyBindings.HELD:
			expected = -MOUSE_BUTTON_WHEEL_UP
		assert_int(KeyBindings.code_from(wheel, action)).override_failure_message(action).is_equal(
			expected
		)
	for action: StringName in KeyBindings.HELD:
		assert_dict(KeyBindings.ROLES).contains_keys([action])
	var held: Dictionary[StringName, int] = {&"throw_item": -MOUSE_BUTTON_WHEEL_UP}
	assert_bool(KeyBindings.are_valid(held)).is_false()


## The file can be changed by hand.
func test_what_makes_no_sense_is_not_accepted() -> void:
	var good: Dictionary[StringName, int] = {&"jump": KEY_K, &"grab": -MOUSE_BUTTON_LEFT}
	assert_bool(KeyBindings.are_valid(good)).is_true()
	var unknown: Dictionary[StringName, int] = {&"fly": KEY_K}
	var menu: Dictionary[StringName, int] = {&"menu": KEY_K}
	var wrong_key: Dictionary[StringName, int] = {&"jump": KEY_ESCAPE}
	var wrong_button: Dictionary[StringName, int] = {&"jump": -999}
	for wrong: Dictionary in [unknown, menu, wrong_key, wrong_button, {"jump": "K"}]:
		assert_bool(KeyBindings.are_valid(wrong)).is_false()


func test_the_names_are_in_the_language_of_the_player() -> void:
	var locale: String = TranslationServer.get_locale()
	_give({&"grab": -MOUSE_BUTTON_LEFT, &"smell": KEY_K})
	TranslationServer.set_locale("es")
	assert_str(KeyBindings.name_of(&"jump")).is_equal("Espacio")
	assert_str(KeyBindings.name_of(&"grab")).is_equal("Clic izquierdo")
	assert_str(KeyBindings.name_of(&"smell")).is_equal("K")
	TranslationServer.set_locale("en")
	assert_str(KeyBindings.name_of(&"jump")).is_equal("Space")
	TranslationServer.set_locale(locale)


func _give(changed: Dictionary[StringName, int]) -> void:
	KeyBindings.apply(changed)


func _key(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	return event
