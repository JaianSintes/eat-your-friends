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

## Identifier of its task.
@export var task: StringName

var is_completed: bool = false
## Its position among the ones of its kind that have been drawn. Set it before adding it.
var number: int = 0
## Gives the PlayerBase of a player, or null.
var find_player: Callable = func(_player_id: int) -> PlayerBase: return null
## The rest of the objects of the same task.
var others: Array[TaskObject] = []


## It is already in its place, and `others` are too.
func start() -> void:
	pass


## The host has said that the task is completed, here or in another of its objects.
func complete() -> void:
	is_completed = true


## The host has said that the task goes back to the start.
func reset() -> void:
	pass


func _finish(player_ids: PackedInt32Array) -> void:
	finished.emit(player_ids)


func _advance(progress: float) -> void:
	progressed.emit(progress)


func _fail() -> void:
	failed.emit()


func _light_up(light: MeshInstance3D, color: Color) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	light.material_override = material
