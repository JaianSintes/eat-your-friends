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
	&"disguise_1": KEY_1,
	&"disguise_2": KEY_2,
	&"disguise_3": KEY_3,
	&"disguise_4": KEY_4,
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


func test_the_spectator_uses_the_mouse() -> void:
	var buttons: Dictionary[StringName, MouseButton] = {
		&"spectate_next": MOUSE_BUTTON_LEFT, &"spectate_previous": MOUSE_BUTTON_RIGHT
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
