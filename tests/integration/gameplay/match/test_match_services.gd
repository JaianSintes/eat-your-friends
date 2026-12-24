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


## As when leaving in the middle of the match: the services outlive the scene.
func test_nothing_goes_on_when_the_scene_closes() -> void:
	for task: StringName in TaskBoard.ALL:
		_services.tasks.notify_task_completed(task, [7])
	var timed: Array[Node] = [_services.exit]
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
