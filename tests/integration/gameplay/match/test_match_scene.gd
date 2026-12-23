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


func test_the_match_waits_until_everybody_has_loaded() -> void:
	var controller: MatchController = _open_match().get_node("MatchController")
	assert_str(controller.phase()).is_equal(&"waiting")
	assert_array(_phases).is_empty()
	NetSession.everybody_loaded.emit()
	assert_str(controller.phase()).is_equal(&"playing")
	assert_array(_phases).is_equal([[&"waiting", &"playing"]])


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


func _open_match() -> MatchScene:
	var scene: MatchScene = auto_free(MATCH.instantiate())
	add_child(scene)
	return scene


func _note(previous: StringName, current: StringName) -> void:
	_phases.append([previous, current])
