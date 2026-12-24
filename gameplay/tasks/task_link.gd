class_name TaskLink
extends Node
## Service of the tasks (GDD §7): it puts them where they have been drawn, and tells everybody
## when they are completed. The keys and the distances are checked by InteractionLink.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

## What is put in each drawn place.
const SCENES: Dictionary[StringName, PackedScene] = {
	TaskDraw.GRATE: preload("res://gameplay/tasks/grate/grate.tscn"),
}

## Gives the players of the session.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
## What this machine knows about the tasks. The one of the host decides.
var board: TaskBoard = TaskBoard.new()

var _seed: int = 0
## Empty out of a match.
var _objects: Array[TaskObject] = []


## A match starts to load: the host has drawn that number.
func prepare(random_seed: int) -> void:
	finish()
	_seed = random_seed


## The level is ready. It has to be called before InteractionLink begins.
func begin(level: Node) -> void:
	finish()
	board = TaskBoard.new()
	var places: Dictionary[StringName, Array] = {}
	var sizes: Dictionary[StringName, int] = {}
	for group: StringName in TaskDraw.USED:
		places[group] = get_tree().get_nodes_in_group(group).filter(level.is_ancestor_of)
		sizes[group] = places[group].size()
	var drawn: Dictionary[StringName, PackedInt32Array] = TaskDraw.draw(_seed, sizes)
	print("[tasks] drawn: %s" % drawn)
	for group: StringName in SCENES:
		for index: int in drawn[group]:
			var object: TaskObject = SCENES[group].instantiate()
			var place: Marker3D = places[group][index]
			_add(object, level, place)


## The objects go away with their level.
func finish() -> void:
	for object: TaskObject in _objects:
		if is_instance_valid(object):
			object.finished.disconnect(_on_finished)
			object.progressed.disconnect(_on_progressed)
	_objects.clear()


## Who has completed it. With two players in the cooperative ones.
@rpc("authority", "call_local", "reliable")
func notify_task_completed(task: StringName, player_ids: PackedInt32Array) -> void:
	if _objects.is_empty() or not board.complete(task):
		return
	for object: TaskObject in _objects:
		if object.task == task:
			object.complete()
	EventBus.task_completed.emit(task, player_ids)


func _add(object: TaskObject, level: Node, place: Marker3D) -> void:
	level.add_child(object)
	object.global_transform = place.global_transform
	object.finished.connect(_on_finished.bind(object.task))
	object.progressed.connect(_on_progressed.bind(object.task))
	_objects.append(object)


## Every machine sees it, but only the host tells it.
func _on_finished(player_ids: PackedInt32Array, task: StringName) -> void:
	if not multiplayer.is_server() or board.is_completed(task):
		return
	print("[tasks] %s completed by %s" % [task, player_ids])
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		notify_task_completed.rpc_id(player_id, task, player_ids)


func _on_progressed(progress: float, task: StringName) -> void:
	EventBus.task_progressed.emit(task, progress)
