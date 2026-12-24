class_name TaskLink
extends Node
## Service of the tasks (GDD §7): it puts them where they have been drawn, and tells everybody
## when they are completed. The keys and the distances are checked by InteractionLink.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

## In every machine, with how many are completed.
signal completed(task: StringName, count: int)

## What is put in each drawn place.
const SCENES: Dictionary[StringName, PackedScene] = {
	TaskDraw.FUSE_ITEM: preload("res://gameplay/tasks/fuse/fuse.tscn"),
	TaskDraw.FUSE_PANEL: preload("res://gameplay/tasks/fuse/fuse_panel.tscn"),
	TaskDraw.GRATE: preload("res://gameplay/tasks/grate/grate.tscn"),
	TaskDraw.LIFT_LEVER: preload("res://gameplay/tasks/freight_lift/lift_lever.tscn"),
	TaskDraw.LIFT: preload("res://gameplay/tasks/freight_lift/freight_lift.tscn"),
	TaskDraw.SWITCH: preload("res://gameplay/tasks/twin_switches/twin_switch.tscn"),
}

## Gives the players of the session.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
## What this machine knows about the tasks. The one of the host decides.
var board: TaskBoard = TaskBoard.new()

var _seed: int = 0
## In the same order in every machine. Empty out of a match.
var _objects: Array[TaskObject] = []


## A match starts to load: the host has drawn that number.
func prepare(random_seed: int) -> void:
	finish()
	_seed = random_seed


## The level is ready. It has to be called before InteractionLink begins.
func begin(level: Node, find_player: Callable) -> void:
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
		for number: int in drawn[group].size():
			var object: TaskObject = SCENES[group].instantiate()
			var place: Marker3D = places[group][drawn[group][number]]
			object.number = number
			object.find_player = find_player
			_add(object, level, place)
	for object: TaskObject in _objects:
		object.others = _objects.filter(
			func(other: TaskObject) -> bool: return other.task == object.task and other != object
		)
		object.start()


## The objects go away with their level.
func finish() -> void:
	for object: TaskObject in _objects:
		if is_instance_valid(object):
			object.finished.disconnect(_on_finished)
			object.progressed.disconnect(_on_progressed)
			object.failed.disconnect(_on_failed)
			if object is Fuse:
				(object as Fuse).taken.disconnect(_on_taken)
				(object as Fuse).fell.disconnect(_on_fell)
	_objects.clear()


## The ones of this match, completed or not.
func objects() -> Array[TaskObject]:
	return _objects


## Who has completed it. With two players in the cooperative ones.
@rpc("authority", "call_local", "reliable")
func notify_task_completed(task: StringName, player_ids: PackedInt32Array) -> void:
	if _objects.is_empty() or not board.complete(task):
		return
	for object: TaskObject in _objects:
		if object.task == task:
			object.complete()
	EventBus.task_completed.emit(task, player_ids)
	completed.emit(task, board.count())


## The players were too slow: it goes back to the start.
@rpc("authority", "call_local", "reliable")
func notify_task_reset(task: StringName) -> void:
	for object: TaskObject in _objects:
		if object.task == task and not object.is_completed:
			object.reset()


## `player_id` is who carried it, or nobody if it goes back to its origin.
@rpc("authority", "call_local", "reliable")
func notify_item_dropped(task: StringName, player_id: int, place: Vector3) -> void:
	var fuse: Fuse = _find_fuse()
	if fuse == null or fuse.task != task or fuse.is_completed or not place.is_finite():
		return
	fuse.put(place)
	if player_id != Fuse.NOBODY:
		EventBus.task_item_dropped.emit(task, player_id, place)


func _add(object: TaskObject, level: Node, place: Marker3D) -> void:
	level.add_child(object)
	object.global_transform = place.global_transform
	object.finished.connect(_on_finished.bind(object.task))
	object.progressed.connect(_on_progressed.bind(object.task))
	object.failed.connect(_on_failed.bind(object.task))
	if object is Fuse:
		var fuse: Fuse = object
		fuse.taken.connect(_on_taken)
		fuse.fell.connect(_on_fell)
	_objects.append(object)


## The only task with something to carry. Null out of a match.
func _find_fuse() -> Fuse:
	for object: TaskObject in _objects:
		if object is Fuse:
			return object
	return null


func _on_taken(player_id: int) -> void:
	var fuse: Fuse = _find_fuse()
	EventBus.task_item_picked_up.emit(fuse.task, player_id, fuse.global_position)


## Every machine sees it, but only the host tells it.
func _on_fell(player_id: int, place: Vector3) -> void:
	if not multiplayer.is_server():
		return
	print("[tasks] the fuse of %d falls in %s" % [player_id, place])
	var players: PackedInt32Array = get_players.call()
	for id: int in players:
		notify_item_dropped.rpc_id(id, TaskBoard.FUSE, player_id, place)


## Every machine sees it, but only the host tells it.
func _on_finished(player_ids: PackedInt32Array, task: StringName) -> void:
	if not multiplayer.is_server() or board.is_completed(task):
		return
	print("[tasks] %s completed by %s" % [task, player_ids])
	var players: PackedInt32Array = get_players.call()
	# The host is the last one: with the fourth task it opens the exit at once, and nobody can
	# hear of that before.
	players.erase(multiplayer.get_unique_id())
	players.append(multiplayer.get_unique_id())
	for player_id: int in players:
		notify_task_completed.rpc_id(player_id, task, player_ids)


## Every machine sees it, but only the host tells it.
func _on_failed(task: StringName) -> void:
	if not multiplayer.is_server():
		return
	print("[tasks] %s goes back to the start" % task)
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		notify_task_reset.rpc_id(player_id, task)


func _on_progressed(progress: float, task: StringName) -> void:
	EventBus.task_progressed.emit(task, progress)
