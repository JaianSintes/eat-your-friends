class_name TaskObject
extends Node3D
## One of the objects of a task, in the place that has been drawn. It says when the players have
## done it, and TaskLink tells everybody.

## The players have done it. Every machine sees it, and only the one of the host counts.
signal finished(player_ids: PackedInt32Array)
## From 0 to 1.
signal progressed(progress: float)

## Identifier of its task.
@export var task: StringName

var is_completed: bool = false


## The host has said that the task is completed, here or in another of its objects.
func complete() -> void:
	is_completed = true


func _finish(player_ids: PackedInt32Array) -> void:
	finished.emit(player_ids)


func _advance(progress: float) -> void:
	progressed.emit(progress)
