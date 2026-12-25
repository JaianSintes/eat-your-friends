class_name TestRoleCard
extends GdUnitTestSuite
## What explains the game: the cards of the roles and the panel of the tasks.

const CARD: PackedScene = preload("res://ui/menus/role_card.tscn")
const CARDS: PackedScene = preload("res://ui/menus/how_to_play.tscn")
const SCREEN: PackedScene = preload("res://ui/hud/role_screen.tscn")
const PANEL: PackedScene = preload("res://ui/hud/task_panel.tscn")


func after_test() -> void:
	TranslationServer.set_locale("en")
	Input.action_release(TaskPanel.ACTION)
	NetSession.tasks.board = TaskBoard.new()


func test_each_character_sees_its_role_and_its_ability() -> void:
	var card: RoleCard = auto_free(CARD.instantiate())
	add_child(card)
	card.show_character(&"steak")
	assert_str(_text(card, "%Title")).is_equal("CHARACTER_STEAK")
	assert_str(_text(card, "%Text")).is_equal("UI_CARD_INGREDIENT")
	assert_str(_text(card, "%Abilities")).starts_with("[Q] Dash: ")
	card.show_character(GameConfig.CHEF)
	assert_str(_text(card, "%Title")).is_equal("CHARACTER_CHEF")
	assert_str(_text(card, "%Text")).is_equal("UI_CARD_CHEF")
	assert_str(_text(card, "%Abilities")).starts_with("[Q] Smell: ")


## GDD §8.3.
func test_a_card_has_three_sentences_at_most() -> void:
	for locale: String in ["en", "es"]:
		TranslationServer.set_locale(locale)
		for key: String in ["UI_CARD_INGREDIENT", "UI_CARD_CHEF"]:
			assert_int(tr(key).count(".")).is_between(1, 3)


func test_the_texts_say_the_keys_of_now() -> void:
	for action: StringName in [RoleCard.ABILITY_KEY, &"disguise_4"]:
		var events: Array[InputEvent] = InputMap.action_get_events(action)
		var other: InputEventKey = InputEventKey.new()
		other.physical_keycode = KEY_K
		InputMap.action_erase_events(action)
		InputMap.action_add_event(action, other)
		var card: RoleCard = auto_free(CARD.instantiate())
		add_child(card)
		card.show_character(&"mushroom")
		var text: String = _text(card, "%Abilities")
		InputMap.action_erase_events(action)
		for event: InputEvent in events:
			InputMap.action_add_event(action, event)
		assert_str(text).contains("K")


## At the size of the design: the window only scales it.
func test_how_to_play_has_every_ability_and_fits() -> void:
	for locale: String in ["en", "es"]:
		TranslationServer.set_locale(locale)
		var cards: HowToPlay = auto_free(CARDS.instantiate())
		add_child(cards)
		cards.open()
		var text: String = _text(cards.get_node("%Ingredients"), "%Abilities")
		for ability: StringName in GameConfig.ABILITIES.values():
			assert_str(text).contains(RoleCard.describe(ability))
		# The lines are known when the width is.
		await get_tree().process_frame
		await get_tree().process_frame
		var content: Control = cards.get_node("Center").get_child(0)
		assert_float(content.size.y).is_less_equal(1080.0)
		assert_float(content.size.x).is_less_equal(1920.0)


func test_the_card_waits_for_everybody_and_for_who_reads() -> void:
	var screen: RoleScreen = auto_free(SCREEN.instantiate())
	add_child(screen)
	screen._process(RoleScreen.READ_SECONDS * 2.0)
	get_viewport().push_input(_press(KEY_ENTER))
	assert_bool(screen.visible).is_true()
	screen.allow_closing()
	assert_str(_text(screen, "%Hint")).is_equal("Press Enter to start")
	# The keys of the match: it would be lost unread.
	for key: Key in [KEY_W, KEY_V, KEY_SPACE, KEY_Q, KEY_TAB]:
		get_viewport().push_input(_press(key))
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	get_viewport().push_input(click)
	assert_bool(screen.visible).is_true()
	get_viewport().push_input(_press(KEY_ENTER))
	assert_bool(screen.visible).is_false()


func test_the_panel_of_the_tasks_takes_its_place() -> void:
	var screen: RoleScreen = auto_free(SCREEN.instantiate())
	add_child(screen)
	var card: RoleCard = screen.get_node("%Card")
	for is_held: bool in [true, false]:
		if is_held:
			Input.action_press(TaskPanel.ACTION)
		else:
			Input.action_release(TaskPanel.ACTION)
		screen._process(0.0)
		assert_bool(card.is_visible_in_tree()).is_equal(not is_held)


func test_the_card_goes_away_when_there_has_been_time_to_read_it() -> void:
	var screen: RoleScreen = auto_free(SCREEN.instantiate())
	add_child(screen)
	screen.allow_closing()
	screen._process(RoleScreen.READ_SECONDS * 0.9)
	assert_bool(screen.visible).is_true()
	screen._process(RoleScreen.READ_SECONDS * 0.2)
	assert_bool(screen.visible).is_false()


func test_the_panel_shows_the_tasks_while_its_key_is_held() -> void:
	NetSession.tasks.board = TaskBoard.new()
	NetSession.tasks.board.complete(TaskBoard.GRATE)
	var panel: TaskPanel = auto_free(PANEL.instantiate())
	add_child(panel)
	panel._process(0.0)
	assert_bool(panel.visible).is_false()
	Input.action_press(TaskPanel.ACTION)
	panel._process(0.0)
	assert_bool(panel.visible).is_true()
	assert_array(_done(panel)).is_equal([false, true, false, false])
	# Somebody completes another one with the panel open.
	NetSession.tasks.board.complete(TaskBoard.FUSE)
	NetSession.tasks.completed.emit(TaskBoard.FUSE, 2)
	assert_array(_done(panel)).is_equal([true, true, false, false])
	Input.action_release(TaskPanel.ACTION)
	panel._process(0.0)
	assert_bool(panel.visible).is_false()


## In the order of TaskBoard.ALL.
func _done(panel: TaskPanel) -> Array[bool]:
	var done: Array[bool] = []
	var cells: Array[Node] = panel.get_node("%Rows").get_children()
	for index: int in TaskBoard.ALL.size():
		var label: Label = cells[index * 2 + 1]
		done.append(label.text == "UI_HUD_TASK_DONE")
	return done


func _press(key: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	return event


func _text(from: Node, path: String) -> String:
	return (from.get_node(path) as Label).text
