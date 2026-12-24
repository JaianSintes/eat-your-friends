class_name TestMatchServices
extends GdUnitTestSuite
## The scene of the match turns its services on when it starts, and off when it ends or closes.
## Out of the match, their messages change nothing.

const MATCH: PackedScene = preload("res://gameplay/match/match.tscn")
const CAST: Dictionary[int, StringName] = {1: &"chef", 7: &"potato", 9: &"steak"}

var _scene: MatchScene
var _services: MatchServices
var _openings: Array[float] = []


func before_test() -> void:
	_openings.clear()
	NetSession.set("_characters", CAST.duplicate())
	_services = NetSession.services
	_scene = MATCH.instantiate()
	add_child(_scene)
	NetSession.everybody_loaded.emit()
	EventBus.exit_opened.connect(_note_opening)


func after_test() -> void:
	EventBus.exit_opened.disconnect(_note_opening)
	if is_instance_valid(_scene):
		_scene.free()
	var nobody: Dictionary[int, StringName] = {}
	NetSession.set("_characters", nobody)


func test_the_exit_opens_only_during_the_match() -> void:
	_services.exit.notify_exit_opened(30.0)
	assert_array(_openings).is_equal([30.0])
	_end_match()
	_services.exit.notify_exit_opened(30.0)
	assert_array(_openings).has_size(1)


func test_the_last_survivor_is_shown_only_during_the_match() -> void:
	var survivor: Label = _scene.get_node("Interface/Countdowns/Survivor")
	var sound: AudioStreamPlayer = _scene.get_node("Interface/Countdowns/Sound")
	_services.finale.notify_last_survivor(7, 90.0)
	(_scene.get_node("Interface/Countdowns") as Countdowns)._process(0.1)
	assert_bool(survivor.is_visible_in_tree()).is_true()
	assert_bool(sound.playing).is_false()
	_services.finale.notify_pulse()
	assert_bool(sound.playing).is_true()
	_end_match()
	assert_bool(survivor.is_visible_in_tree()).is_false()
	sound.stop()
	_services.finale.notify_pulse()
	assert_bool(sound.playing).is_false()


func test_the_hunger_reaches_the_chef_only_during_the_match() -> void:
	var chef: Chef = _scene.get_node("1")
	_services.hunger.notify_hunger_phase(1)
	assert_int(chef.hunger_phase).is_equal(1)
	_end_match()
	_services.hunger.notify_hunger_phase(2)
	assert_int(chef.hunger_phase).is_equal(1)


## With its key, in the kitchen. The end comes when it was about to find somebody: the captures do
## not exist any more.
func test_the_chef_smells_only_during_the_match() -> void:
	var chef: Chef = _scene.get_node("1")
	_services.smell.get_players = func() -> PackedInt32Array: return [1]
	for _step: int in 30:
		await get_tree().physics_frame
	chef.smell_pressed.emit()
	assert_bool(_services.smell.is_smelling()).is_true()
	assert_bool(chef.smell.is_active).is_true()
	_services.smell.set("_left", 0.0)
	_end_match()
	assert_bool(chef.smell.is_active).is_false()
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_float(_services.smell.cooldown_left).is_equal(0.0)
	chef.smell_pressed.emit()
	assert_bool(_services.smell.is_smelling()).is_false()
	_services.smell.get_players = NetSession.players


## As when leaving in the middle of the match: the services outlive the scene.
func test_nothing_goes_on_when_the_scene_closes() -> void:
	for task: StringName in TaskBoard.ALL:
		_services.tasks.notify_task_completed(task, [7])
	var timed: Array[Node] = [
		_services.exit, _services.finale, _services.hunger, _services.abilities, _services.smell
	]
	for service: Node in timed:
		assert_bool(service.is_physics_processing()).is_true()
	_scene.free()
	for service: Node in timed:
		(
			assert_bool(service.is_physics_processing())
			. override_failure_message("%s goes on" % service.name)
			. is_false()
		)
	var objects: Array = _services.tasks.get("_objects")
	assert_array(objects).is_empty()


func _end_match() -> void:
	var nobody: Dictionary[int, StringName] = {}
	EventBus.match_finished.emit(nobody)


func _note_opening(duration: float) -> void:
	_openings.append(duration)
