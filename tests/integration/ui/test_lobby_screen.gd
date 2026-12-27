class_name TestLobbyScreen
extends GdUnitTestSuite

const LOBBY: PackedScene = preload("res://ui/lobby/lobby.tscn")
const GUEST: int = 7

var _link: SessionLink
var _lobby: LobbyScreen
var _roster: SessionRoster
var _allowed_few: bool = GameConfig.debug_allow_small_matches


## The engine needs a moment to let go of a sound, and these can be the last tests.
func after() -> void:
	AudioManager.stop_sounds()
	await get_tree().create_timer(0.1).timeout


## A session without a network: a real one would change the scene.
func before_test() -> void:
	_link = NetSession.get("_link")
	_roster = SessionRoster.new()
	_roster.add(SessionLink.HOST_ID, "Host")
	_roster.add(GUEST, "Guest")
	_link.set("_roster", _roster)
	_lobby = auto_free(LOBBY.instantiate())
	add_child(_lobby)


func after_test() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_link.set("_roster", null)
	NetSession.choices.current = LobbyChoices.new()
	GameConfig.debug_allow_small_matches = _allowed_few
	GameConfig.settings.is_push_to_talk = false


func test_who_speaks_is_still_highlighted_when_somebody_leaves() -> void:
	EventBus.player_speaking_changed.emit(SessionLink.HOST_ID, true)
	var highlight: Color = _color_of(SessionLink.HOST_ID)
	assert_that(highlight).is_not_equal(_color_of(GUEST))
	_roster.remove(GUEST)
	EventBus.player_left.emit(GUEST)
	assert_that(_color_of(SessionLink.HOST_ID)).is_equal(highlight)
	EventBus.player_speaking_changed.emit(SessionLink.HOST_ID, false)
	assert_that(_color_of(SessionLink.HOST_ID)).is_not_equal(highlight)


func test_the_way_of_speaking_is_chosen_here() -> void:
	var choice: Button = _lobby.get_node("%PushToTalk")
	choice.button_pressed = true
	assert_bool(GameConfig.settings.is_push_to_talk).is_true()
	assert_str(choice.text).is_equal(tr("UI_LOBBY_PUSH_TO_TALK") % "V")
	choice.button_pressed = false
	assert_bool(GameConfig.settings.is_push_to_talk).is_false()
	assert_str(choice.text).is_equal("UI_LOBBY_OPEN_MICROPHONE")


func test_a_row_says_what_each_one_has_chosen() -> void:
	NetSession.choices.current.choose(SessionLink.HOST_ID, &"steak")
	_show_chef(true)
	assert_array(_row(0)).is_equal(["Host (host) · you", "Steak", "Wants to be the chef", "Ready"])
	assert_array(_row(1)).is_equal(["Guest", "Any ingredient", "", ""])


func test_the_ingredients_of_the_others_are_blocked() -> void:
	_guest_chooses(&"steak")
	var taken: Button = _ingredient("Steak")
	assert_str(taken.text).is_equal("Steak · Dash (Guest)")
	assert_bool(taken.disabled).is_true()
	var free: Button = _ingredient("Carrot")
	assert_str(free.text).is_equal("Carrot · Vision")
	assert_bool(free.disabled).is_false()


func test_the_own_ingredient_can_be_changed_and_let_go() -> void:
	_be_alone()
	_press(_ingredient("Carrot"))
	assert_str(_chosen()).is_equal("carrot")
	assert_bool(_ingredient("Carrot").button_pressed).is_true()
	assert_bool(_ingredient("Carrot").disabled).is_false()
	_press(_ingredient("Potato"))
	assert_str(_chosen()).is_equal("potato")
	assert_bool(_ingredient("Carrot").button_pressed).is_false()
	_press(_ingredient("Potato"))
	assert_str(_chosen()).is_empty()
	assert_bool(_ingredient("Potato").button_pressed).is_false()


func test_the_box_says_who_wants_to_be_the_chef() -> void:
	_be_alone()
	var box: CheckBox = _lobby.get_node("%WantChef")
	box.button_pressed = true
	assert_bool(NetSession.choices.current.wants_chef(SessionLink.HOST_ID)).is_true()
	box.button_pressed = false
	assert_bool(NetSession.choices.current.wants_chef(SessionLink.HOST_ID)).is_false()


func test_the_button_to_start_says_what_is_missing() -> void:
	GameConfig.debug_allow_small_matches = false
	_show_chef(true)
	var start: Button = _lobby.get_node("%Start")
	assert_bool(start.disabled).is_true()
	assert_str(_hint()).is_equal("At least 4 players are needed")
	for index: int in [8, 9]:
		_roster.add(index, "Guest %d" % index)
		NetSession.choices.current.set_ready(index, true)
	_show_chef(false)
	assert_bool(start.disabled).is_true()
	assert_str(_hint()).is_equal("Not ready yet: Guest")
	NetSession.choices.current.set_ready(GUEST, true)
	_show_chef(true)
	assert_bool(start.disabled).is_false()
	assert_str(_hint()).is_empty()


## A slow PC takes several seconds. It can still leave.
func test_nothing_changes_while_the_match_loads() -> void:
	GameConfig.debug_allow_small_matches = true
	NetSession.choices.current.set_ready(GUEST, true)
	_show_chef(true)
	var expel: Button = _lobby.get_node("%Players").find_children("*", "Button", true, false)[0]
	assert_array([_button("%Start").disabled, expel.disabled]).is_equal([false, false])
	# Here only the lobby has to hear it: the router would load the match over the tests.
	var go_to_match: Callable = SceneRouter._go_to.bind(SceneRouter.MATCH)
	NetSession.match_started.disconnect(go_to_match)
	NetSession.match_started.emit()
	NetSession.match_started.connect(go_to_match)
	assert_bool(expel.disabled).is_true()
	assert_str(_hint()).is_equal("The match is loading…")
	# Somebody can still change something in its own machine.
	NetSession.choices.changed.emit()
	for path: String in ["%WantChef", "%Ready", "%Start", "%Invite", "%Copy"]:
		assert_bool(_button(path).disabled).override_failure_message(path).is_true()
	assert_bool(_ingredient("Carrot").disabled).is_true()
	assert_bool(_button("%Leave").disabled).is_false()


## The host starts, so it does not say that it is ready, and nobody takes the host out.
func test_only_the_others_can_be_taken_out() -> void:
	assert_bool((_lobby.get_node("%Ready") as Control).visible).is_false()
	var buttons: Array[Node] = _lobby.get_node("%Players").find_children("*", "Button", true, false)
	assert_array(buttons).has_size(1)
	assert_int(buttons[0].get_index()).is_equal(9)


func test_who_is_not_the_host_says_that_it_is_ready() -> void:
	var asked: Array[bool] = []
	_be_the_guest()
	var button: Button = _button("%Ready")
	button.toggled.disconnect(NetSession.choices.set_ready)
	button.toggled.connect(func(value: bool) -> void: asked.append(value))
	assert_bool(button.visible).is_true()
	assert_bool(_button("%Start").visible).is_false()
	assert_str(_hint()).is_equal(tr("UI_LOBBY_PRESS_READY"))
	button.button_pressed = true
	assert_array(asked).is_equal([true])
	NetSession.choices.current.set_ready(GUEST, true)
	NetSession.choices.changed.emit()
	assert_str(_hint()).is_equal(tr("UI_LOBBY_WAITING"))
	# After a match everybody says it again. The button does not ask on its own.
	NetSession.choices.return_to_lobby()
	assert_bool(button.button_pressed).is_false()
	assert_array(asked).is_equal([true])


## A click that has begun on the button of somebody cannot end on the one of another.
func test_each_player_keeps_its_row() -> void:
	_roster.add(8, "Second")
	_show_chef(false)
	var second: Button = _lobby.get_node("%Players").get_child(14)
	_show_chef(true)
	assert_object(_lobby.get_node("%Players").get_child(14)).is_same(second)
	_roster.remove(GUEST)
	EventBus.player_left.emit(GUEST)
	assert_int(second.get_index()).is_equal(9)
	assert_str(_row(1)[0]).is_equal("Second")


## The rows and the hint of the host, that is the one with the longest texts.
func test_nothing_is_cut_with_long_names() -> void:
	const LONG: String = "Somebody with a very long name"
	for player_id: int in [SessionLink.HOST_ID, GUEST]:
		_roster.remove(player_id)
	for player_id: int in [SessionLink.HOST_ID, GUEST, 8, 9, 10]:
		_roster.add(player_id, LONG)
	for locale: String in ["en", "es"]:
		TranslationServer.set_locale(locale)
		_show_chef(true)
		await get_tree().process_frame
		await get_tree().process_frame
		var labels: Array[Node] = _lobby.get_node("%Players").find_children(
			"*", "Label", true, false
		)
		assert_array(labels).has_size(20)
		for label: Label in labels:
			assert_float(_width_of(label)).is_less_equal(label.size.x)
		var hint: Label = _lobby.get_node("%Hint")
		assert_int(hint.get_visible_line_count()).is_equal(hint.get_line_count())
		assert_float(_width_of(hint)).is_less(hint.size.x * hint.get_line_count())
	TranslationServer.set_locale("en")


## With five players of long names, at the size of the design: the window only scales it.
func test_a_full_lobby_fits_in_both_languages() -> void:
	for index: int in [8, 9, 10]:
		_roster.add(index, "W".repeat(JoinRules.MAX_NAME_LENGTH))
		NetSession.choices.current.want_chef(index, true)
	var content: Control = _lobby.get_node("Center/Panel")
	var width: float = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: float = ProjectSettings.get_setting("display/window/size/viewport_height")
	for locale: String in ["en", "es"]:
		TranslationServer.set_locale(locale)
		_guest_chooses(&"steak")
		await get_tree().process_frame
		var needed: Vector2 = content.get_combined_minimum_size()
		assert_float(needed.x).is_less_equal(width)
		assert_float(needed.y).is_less_equal(height)
	TranslationServer.set_locale("en")


func test_a_long_name_does_not_hide_the_rest() -> void:
	_roster.remove(GUEST)
	_roster.add(GUEST, "Somebody with a very long name")
	_show_chef(false)
	assert_str(_row(1)[0]).is_equal("Somebody with a…")


## The same screen for somebody that is not the host.
func _be_the_guest() -> void:
	multiplayer.multiplayer_peer = GuestPeer.new(GUEST)
	_lobby.free()
	_lobby = auto_free(LOBBY.instantiate())
	add_child(_lobby)


func _button(path: String) -> Button:
	return _lobby.get_node(path)


func _guest_chooses(ingredient: StringName) -> void:
	NetSession.choices.current.choose(GUEST, ingredient)
	_show_chef(false)


## What the host has said, without the messages: there is nobody at the other end.
func _show_chef(value: bool) -> void:
	NetSession.choices.current.want_chef(SessionLink.HOST_ID, value)
	NetSession.choices.changed.emit()


## The host really asks, and it would answer to everybody.
func _be_alone() -> void:
	_roster.remove(GUEST)
	EventBus.player_left.emit(GUEST)


func _press(button: Button) -> void:
	button.button_pressed = not button.button_pressed
	button.pressed.emit()


func _ingredient(text: String) -> Button:
	for button: Button in _lobby.get_node("%Ingredients").get_children():
		if button.text.begins_with(text):
			return button
	return null


func _chosen() -> String:
	return NetSession.choices.current.ingredient_of(SessionLink.HOST_ID)


func _hint() -> String:
	return (_lobby.get_node("%Hint") as Label).text


## Without the button to take it out.
func _row(index: int) -> Array[String]:
	var texts: Array[String] = []
	var cells: Array[Node] = _lobby.get_node("%Players").get_children()
	for cell: Label in cells.slice(index * 5, index * 5 + 4):
		texts.append(cell.text)
	return texts


func _width_of(label: Label) -> float:
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	return font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _color_of(player_id: int) -> Color:
	var rows: Dictionary[int, Array] = _lobby.get_node("%Players").get("_rows")
	var label: Label = rows[player_id][0]
	return label.get_theme_color(&"font_color")
