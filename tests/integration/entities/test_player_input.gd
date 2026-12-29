class_name TestPlayerInput
extends GdUnitTestSuite
## The keys of TECH_SPEC §9.2 and what each one asks for.

const KEYS: Dictionary[StringName, Key] = {
	&"move_forward": KEY_W,
	&"move_back": KEY_S,
	&"move_left": KEY_A,
	&"move_right": KEY_D,
	&"jump": KEY_SPACE,
	&"sprint": KEY_SHIFT,
	&"crouch": KEY_CTRL,
	&"interact": KEY_E,
	&"grab": KEY_E,
	&"flashlight": KEY_F,
	&"ability": KEY_Q,
	&"smell": KEY_Q,
	&"slot_1": KEY_1,
	&"slot_2": KEY_2,
	&"slot_3": KEY_3,
	&"slot_4": KEY_4,
	&"slot_5": KEY_5,
	&"disguise_1": KEY_6,
	&"disguise_2": KEY_7,
	&"disguise_3": KEY_8,
	&"disguise_4": KEY_9,
	&"drop_item": KEY_G,
	&"push_to_talk": KEY_V,
	&"toggle_mute": KEY_M,
	&"close_card": KEY_ENTER,
	&"menu": KEY_ESCAPE,
}


func test_each_action_has_its_key() -> void:
	for action: StringName in KEYS:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = KEYS[action]
		assert_bool(InputMap.has_action(action)).override_failure_message(action).is_true()
		(
			assert_bool(InputMap.event_is_action(event, action))
			. override_failure_message("%s has another key" % action)
			. is_true()
		)


func test_the_buttons_of_the_mouse() -> void:
	var buttons: Dictionary[StringName, MouseButton] = {
		&"spectate_next": MOUSE_BUTTON_LEFT,
		&"spectate_previous": MOUSE_BUTTON_RIGHT,
		&"use_item": MOUSE_BUTTON_LEFT,
		&"throw_item": MOUSE_BUTTON_RIGHT,
		&"slot_next": MOUSE_BUTTON_WHEEL_DOWN,
		&"slot_prev": MOUSE_BUTTON_WHEEL_UP,
	}
	for action: StringName in buttons:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = buttons[action]
		assert_bool(InputMap.event_is_action(event, action)).is_true()


func test_each_action_reaches_the_character() -> void:
	var wants: Dictionary[StringName, StringName] = {
		&"jump": &"wants_jump",
		&"sprint": &"wants_sprint",
		&"crouch": &"wants_crouch",
		&"interact": &"wants_interact",
		&"grab": &"wants_grab",
		&"flashlight": &"wants_flashlight",
		&"ability": &"wants_ability",
		&"drop_item": &"wants_drop",
		&"use_item": &"wants_use",
		&"throw_item": &"holds_throw",
	}
	var input: PlayerInput = auto_free(PlayerInput.new())
	for action: StringName in wants:
		Input.action_press(action)
		# The engine says that a key has just been pressed in the next step.
		await get_tree().physics_frame
		var intent: PlayerIntent = input.read_keys()
		Input.action_release(action)
		await get_tree().physics_frame
		for field: StringName in wants.values():
			(
				assert_bool(intent.get(field))
				. override_failure_message("%s with %s" % [field, action])
				. is_equal(field == wants[action])
			)


func test_the_keys_of_the_slots_reach_the_character() -> void:
	var input: PlayerInput = auto_free(PlayerInput.new())
	var expected: Dictionary[StringName, Vector2i] = {
		&"slot_1": Vector2i(1, 0),
		&"slot_5": Vector2i(5, 0),
		&"slot_next": Vector2i(0, 1),
		&"slot_prev": Vector2i(0, -1),
	}
	for action: StringName in expected:
		Input.action_press(action)
		await get_tree().physics_frame
		var intent: PlayerIntent = input.read_keys()
		Input.action_release(action)
		await get_tree().physics_frame
		assert_vector(Vector2i(intent.slot, intent.slot_step)).is_equal(expected[action])


## Without the mouse captured, a key that was held is not let go: it is interrupted.
func test_with_a_menu_open_what_was_held_is_interrupted() -> void:
	var input: PlayerInput = auto_free(PlayerInput.new())
	Input.action_press("throw_item")
	assert_bool(input.read_keys().is_interrupted).is_false()
	var intent: PlayerIntent = input.read(0.0)
	Input.action_release("throw_item")
	assert_bool(PlayerInput.is_captured()).is_false()
	assert_bool(intent.holds_throw).is_false()
	assert_bool(intent.is_interrupted).is_true()


func test_the_vertical_axis_can_be_inverted() -> void:
	var settings: UserSettings = UserSettings.new()
	assert_vector(PlayerInput.angles(Vector2(100.0, 10.0), settings)).is_equal_approx(
		Vector2(100.0, 10.0) * settings.mouse_sensitivity, Vector2.ONE * 0.0001
	)
	settings.is_vertical_inverted = true
	settings.mouse_sensitivity = 0.01
	assert_vector(PlayerInput.angles(Vector2(100.0, 10.0), settings)).is_equal_approx(
		Vector2(1.0, -0.1), Vector2.ONE * 0.0001
	)


## Also with the menu open: it does not stand up in its hiding place.
func test_crouching_can_be_held_or_toggled() -> void:
	var input: PlayerInput = auto_free(PlayerInput.new())
	assert_array(await _crouch_twice(input)).is_equal([true, false, true, false])
	GameConfig.change_setting(&"is_crouch_toggled", true)
	assert_array(await _crouch_twice(input)).is_equal([true, true, false, false])
	Input.action_press("crouch")
	input.read_keys()
	Input.action_release("crouch")
	assert_bool(input.read(0.0).wants_crouch).is_true()
	GameConfig.start_settings("")
	assert_bool(input.read(0.0).wants_crouch).is_false()
	# The key that was held when the menu opened does not count as the one that toggles it.
	Input.action_press("crouch")
	assert_bool(input.read_keys().wants_crouch).is_true()
	Input.action_release("crouch")
	input.read(0.0)
	GameConfig.change_setting(&"is_crouch_toggled", true)
	await get_tree().process_frame
	assert_bool(input.read_keys().wants_crouch).is_false()
	GameConfig.start_settings("")


## Whether it is crouched with the key down, up, down and up.
func _crouch_twice(input: PlayerInput) -> Array[bool]:
	var seen: Array[bool] = []
	for _press: int in 2:
		Input.action_press("crouch")
		seen.append(input.read_keys().wants_crouch)
		await get_tree().process_frame
		Input.action_release("crouch")
		seen.append(input.read_keys().wants_crouch)
		await get_tree().process_frame
	return seen
