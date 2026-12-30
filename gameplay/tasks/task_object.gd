class_name TaskObject
extends Node3D
## One of the objects of a task, in the place that has been drawn. It says when the players have
## done it, and TaskLink tells everybody.

## The players have done it. Every machine sees it, and only the one of the host counts.
signal finished(player_ids: PackedInt32Array)
## From 0 to 1.
signal progressed(progress: float)
## The players were too slow. As with `finished`, only the one of the host counts.
signal failed

const SOUNDS: SoundLibrary = preload(SoundLibrary.PATH)

## Identifier of its task.
@export var task: StringName

var is_completed: bool = false
## Its position among the ones of its kind that have been drawn. Set it before adding it.
var number: int = 0
## Gives the PlayerBase of a player, or null.
var find_player: Callable = func(_player_id: int) -> PlayerBase: return null
## Whether a player carries an object of that kind.
var carries: Callable = func(_player_id: int, _item: StringName) -> bool: return false
## Only in the machine of the chef, if its dish tells it (GDD §6.6).
var is_heard_anywhere: bool = false
## The rest of the objects of the same task.
var others: Array[TaskObject] = []


## It is already in its place, and `others` are too.
func start() -> void:
	pass


## The host has said that the task is completed, here or in another of its objects.
func complete() -> void:
	is_completed = true
	var metres: float = INF if is_heard_anywhere else GameConfig.balance.footstep_radius_sprint
	_play(SoundLibrary.TASK_DONE, metres)


## The host has said that the task goes back to the start.
func reset() -> void:
	pass


## From its place. As far as somebody who walks, unless it says more.
func _play(id: StringName, metres: float = GameConfig.balance.footstep_radius_walk) -> void:
	if is_inside_tree():
		PlacedSound.play_at(self, global_position, SOUNDS.find(id), metres)


func _finish(player_ids: PackedInt32Array) -> void:
	finished.emit(player_ids)


func _advance(progress: float) -> void:
	progressed.emit(progress)


func _fail() -> void:
	failed.emit()
