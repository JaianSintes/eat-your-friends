class_name TestMatchScene
extends GdUnitTestSuite
## Phases of the match and places where the players appear.

const MATCH: PackedScene = preload("res://gameplay/match/match.tscn")

var _phases: Array[Array] = []


func before_test() -> void:
	_phases.clear()
	EventBus.match_phase_changed.connect(_note)


func after_test() -> void:
	EventBus.match_phase_changed.disconnect(_note)
	var nobody: Dictionary[int, StringName] = {}
	NetSession.set("_characters", nobody)


func test_the_match_waits_until_everybody_has_loaded() -> void:
	var controller: MatchController = _open_match().get_node("MatchController")
	assert_str(controller.phase()).is_equal(&"waiting")
	assert_array(_phases).is_empty()
	NetSession.everybody_loaded.emit()
	assert_str(controller.phase()).is_equal(&"playing")
	assert_array(_phases).is_equal([[&"waiting", &"playing"]])


func test_the_exit_changes_the_phase() -> void:
	var controller: MatchController = _open_match().get_node("MatchController")
	EventBus.exit_opened.emit(30.0)
	assert_str(controller.phase()).is_equal(&"waiting")
	NetSession.everybody_loaded.emit()
	EventBus.exit_closed.emit()
	assert_str(controller.phase()).is_equal(&"playing")
	EventBus.exit_opened.emit(30.0)
	assert_str(controller.phase()).is_equal(&"exit_open")
	EventBus.exit_closed.emit()
	assert_str(controller.phase()).is_equal(&"exit_closed")


## Whatever the exit is like: it no longer changes the phase.
func test_the_last_survivor_has_its_phase_and_its_countdown() -> void:
	var scene: MatchScene = _open_match()
	var controller: MatchController = scene.get_node("MatchController")
	NetSession.everybody_loaded.emit()
	var survivor: Label = scene.get_node("Interface/Countdowns/Survivor")
	var exit: Label = scene.get_node("Interface/Countdowns/Exit")
	assert_bool(survivor.visible or exit.visible).is_false()
	NetSession.services.finale.survivor_started.emit(1, 90.0)
	EventBus.exit_opened.emit(30.0)
	assert_str(controller.phase()).is_equal(&"last_survivor")
	var countdowns: Countdowns = scene.get_node("Interface/Countdowns")
	countdowns._process(0.5)
	assert_str(survivor.text).is_equal(tr("UI_HUD_LAST_SURVIVOR_ME") % 90)
	assert_str(exit.text).is_equal(tr("UI_HUD_EXIT_OPEN") % 30)
	EventBus.exit_closed.emit()
	NetSession.services.finale.survivor_started.emit(7, 90.0)
	countdowns._process(1.0)
	assert_str(survivor.text).is_equal(tr("UI_HUD_LAST_SURVIVOR") % 89)
	assert_bool(exit.visible).is_false()
	assert_str(controller.phase()).is_equal(&"last_survivor")


func test_the_ingredients_appear_together_and_the_chef_alone() -> void:
	_open_match()
	var places: SpawnPoints = SpawnPoints.new(get_tree())
	var seen: Array[Marker3D] = []
	for character: StringName in GameConfig.CHARACTERS:
		var place: Marker3D = places.next_for(character)
		var is_chef: bool = character == GameConfig.CHEF
		assert_bool(place.is_in_group(&"spawn_chef")).is_equal(is_chef)
		assert_bool(place.is_in_group(&"spawn_ingredient")).is_equal(not is_chef)
		assert_array(seen).not_contains([place])
		seen.append(place)


func test_the_drawn_tasks_are_in_the_kitchen() -> void:
	var scene: MatchScene = _open_match()
	var count: int = 0
	for group: StringName in TaskLink.SCENES:
		count += TaskDraw.USED[group]
	assert_array(scene.find_children("*", "TaskObject", true, false)).has_size(count)


func test_each_player_has_the_body_and_the_place_of_its_character() -> void:
	var cast: Dictionary[int, StringName] = {7: &"potato", 1: &"chef", 9: &"steak"}
	NetSession.set("_characters", cast)
	var scene: MatchScene = _open_match()
	for player_id: int in cast:
		var player: PlayerBase = scene.get_node(str(player_id))
		var is_chef: bool = cast[player_id] == GameConfig.CHEF
		assert_bool(player is Chef).is_equal(is_chef)
		assert_object(player.data).is_same(GameConfig.characters[cast[player_id]])
		assert_bool(player.is_local).is_equal(player_id == 1)
		var group: StringName = &"spawn_chef" if is_chef else &"spawn_ingredient"
		var places: Array[Vector3] = []
		for marker: Marker3D in get_tree().get_nodes_in_group(group):
			places.append(marker.global_position)
		assert_array(places).contains([player.global_position])
	# The station belongs to this match: there is nobody to rescue yet.
	assert_array(StationPost.find_all(get_tree())).has_size(4)
	for post: StationPost in StationPost.find_all(get_tree()):
		assert_bool(post.rescue.is_available_to(9)).is_false()


## From the local chef to the rules, through the session.
func test_the_key_of_the_chef_grabs_who_is_in_front() -> void:
	var cast: Dictionary[int, StringName] = {7: &"potato", 1: &"chef", 9: &"steak"}
	NetSession.set("_characters", cast)
	var grabbed: Array[int] = []
	var note: Callable = func(id: int, _captures: int) -> void: grabbed.append(id)
	EventBus.ingredient_grabbed.connect(note)
	NetSession.capture.get_players = func() -> PackedInt32Array: return [1]
	var scene: MatchScene = _open_match()
	NetSession.everybody_loaded.emit()
	var chef: Chef = scene.get_node("1")
	var ingredient: PlayerBase = scene.get_node("9")
	var ahead: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, chef.input.yaw)
	ingredient.global_position = chef.global_position + ahead
	await get_tree().physics_frame
	chef.grab_pressed.emit()
	NetSession.capture.get_players = NetSession.players
	EventBus.ingredient_grabbed.disconnect(note)
	assert_array(grabbed).is_equal([9])


## The host can be an ingredient too.
func test_the_key_of_an_ingredient_uses_its_ability() -> void:
	var cast: Dictionary[int, StringName] = {7: &"chef", 1: &"carrot"}
	NetSession.set("_characters", cast)
	var used: Array[Array] = []
	var note: Callable = func(id: int, ability: StringName) -> void: used.append([id, ability])
	EventBus.ability_activated.connect(note)
	NetSession.services.abilities.get_players = func() -> PackedInt32Array: return [1]
	var scene: MatchScene = _open_match()
	NetSession.everybody_loaded.emit()
	var carrot: PlayerBase = scene.get_node("1")
	carrot.global_position = NetSession.tasks.objects()[0].global_position
	carrot.ability_pressed.emit()
	NetSession.services.abilities.get_players = NetSession.players
	EventBus.ability_activated.disconnect(note)
	assert_array(used).is_equal([[1, &"vision"]])
	var label: AbilityLabel = scene.get_node("Interface/AbilityLabel")
	label._process(0.0)
	assert_bool(label.visible).is_true()
	EventBus.match_finished.emit(cast)
	assert_bool(label.visible).is_false()


## The host counts them, and it would ignore a player that has forgotten one.
func test_a_correction_that_arrives_while_loading_is_not_forgotten() -> void:
	NetSession.movement.notify_corrected(3, Vector3.ZERO)
	_open_match()
	assert_int(NetSession.movement.get("_corrections")).is_equal(3)
	NetSession.movement.reset()


## The session goes on in the lobby, and the players still send for a moment.
func test_what_arrives_after_leaving_the_match_is_ignored() -> void:
	var cast: Dictionary[int, StringName] = {7: &"potato", 1: &"chef"}
	NetSession.set("_characters", cast)
	var scene: MatchScene = _open_match()
	var sync: MovementSync = (scene.get_node("7") as PlayerBase).sync
	var chef: PlayerBase = scene.get_node("1")
	var place: Vector3 = chef.position
	remove_child(scene)
	var state: MovementState = MovementState.create(1.0, Vector3.ZERO, Vector2.ZERO, false)
	NetSession.movement.received.emit(7, state)
	NetSession.movement.corrected.emit(place + Vector3.UP)
	assert_vector(chef.position).is_equal(place)
	assert_int(sync.corrections).is_equal(0)
	assert_object(sync.buffer.newest()).is_null()


## Nobody plays with the results on the screen, and everybody hears everybody.
func test_the_end_stops_the_match_and_shows_the_results() -> void:
	var cast: Dictionary[int, StringName] = {7: &"potato", 1: &"chef", 9: &"steak"}
	NetSession.set("_characters", cast)
	var scene: MatchScene = _open_match()
	NetSession.everybody_loaded.emit()
	assert_bool(NetSession.voice.places.is_valid()).is_true()
	scene.call("_set_menu_open", false)
	var outcomes: Dictionary[int, StringName] = {1: MatchOutcome.BANQUET, 7: MatchOutcome.COOKED}
	EventBus.match_finished.emit(outcomes)
	assert_str((scene.get_node("MatchController") as MatchController).phase()).is_equal(&"finished")
	assert_bool((scene.get_node("Interface/Results") as Control).visible).is_true()
	assert_bool((scene.get_node("1") as PlayerBase).can_move).is_false()
	assert_bool(NetSession.voice.places.is_valid()).is_false()
	assert_object(NetSession.capture.rules).is_null()
	# The mouse is free to press the buttons.
	assert_bool((scene.get_node("%Leave") as Button).visible).is_true()
	assert_bool(_menu_of(scene).visible).is_false()


## The match goes on behind it: only the keys of the player stop, because the mouse is free.
func test_the_key_opens_and_closes_the_menu() -> void:
	var scene: MatchScene = _open_match()
	scene.call("_set_menu_open", false)
	for is_open: bool in [true, false, true]:
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = KEY_ESCAPE
		key.pressed = true
		get_viewport().push_input(key)
		assert_bool(_menu_of(scene).visible).is_equal(is_open)
	assert_bool(get_tree().paused).is_false()
	(_menu_of(scene).get_node("%Back") as Button).pressed.emit()
	assert_bool(_menu_of(scene).visible).is_false()


## The wheel moves the slider that is under it. It is a button of the mouse for the engine.
func test_only_a_click_out_of_the_menu_closes_it() -> void:
	NetSession.voice.volumes = PlayerVolumes.new()
	var roster: SessionRoster = SessionRoster.new()
	roster.add(SessionLink.HOST_ID, "Host")
	roster.add(7, "Guest")
	var link: SessionLink = NetSession.get("_link")
	var scene: MatchScene = _open_match()
	link.set("_roster", roster)
	scene.call("_set_menu_open", true)
	link.set("_roster", null)
	await get_tree().process_frame
	var slider: HSlider = _menu_of(scene).find_children("*", "HSlider", true, false)[0]
	var middle: Vector2 = slider.get_global_rect().get_center()
	_click(MOUSE_BUTTON_WHEEL_DOWN, middle)
	assert_float(NetSession.voice.volumes.volume_of(7)).is_less(1.0)
	assert_bool(_menu_of(scene).visible).is_true()
	_click(MOUSE_BUTTON_WHEEL_DOWN, Vector2.ONE)
	_click(MOUSE_BUTTON_LEFT, middle)
	assert_bool(_menu_of(scene).visible).is_true()
	# With the press the mouse is still free, so an action of that button does nothing.
	_click(MOUSE_BUTTON_LEFT, Vector2.ONE, [true])
	assert_bool(_menu_of(scene).visible).is_true()
	_click(MOUSE_BUTTON_LEFT, Vector2.ONE, [false])
	assert_bool(_menu_of(scene).visible).is_false()
	# Letting go of a button that was held before opening it is not a click.
	scene.call("_set_menu_open", true)
	_click(MOUSE_BUTTON_LEFT, Vector2.ONE, [false])
	assert_bool(_menu_of(scene).visible).is_true()
	NetSession.voice.volumes = PlayerVolumes.new()


## They last as long as the session (B7-D20).
func test_the_volumes_stay_after_the_match() -> void:
	NetSession.voice.volumes = PlayerVolumes.new()
	NetSession.voice.volumes.silence(7, true)
	var scene: MatchScene = MATCH.instantiate()
	add_child(scene)
	scene.free()
	assert_bool(NetSession.voice.volumes.is_silenced(7)).is_true()
	NetSession.voice.volumes = PlayerVolumes.new()


func _click(button: MouseButton, place: Vector2, steps: Array[bool] = [true, false]) -> void:
	for is_pressed: bool in steps:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = button
		event.position = place
		event.global_position = place
		event.pressed = is_pressed
		get_viewport().push_input(event, true)


func _menu_of(scene: MatchScene) -> MatchMenu:
	return scene.get_node("%MatchMenu")


func _open_match() -> MatchScene:
	var scene: MatchScene = auto_free(MATCH.instantiate())
	add_child(scene)
	return scene


func _note(previous: StringName, current: StringName) -> void:
	_phases.append([previous, current])
