class_name Mission
extends RefCounted
## What the veteran has asked an ingredient for (GDD §7.9).

var id: StringName
## The objects that it has to bring, if any.
var asked: Array[StringName] = []
## Only going back to the veteran is left.
var is_done: bool = false


func _init(new_id: StringName, objects: Array[StringName] = []) -> void:
	id = new_id
	asked = objects
