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


func _menu_of(scene: MatchScene) -> MatchMenu:
	return scene.get_node("%MatchMenu")


func _open_match() -> MatchScene:
	var scene: MatchScene = auto_free(MATCH.instantiate())
	add_child(scene)
	return scene


func _note(previous: StringName, current: StringName) -> void:
	_phases.append([previous, current])
