class_name TaskStep
extends RefCounted
## Development: something that a character does in TaskRoute. It walks to a place, or uses what
## is there until something happens.

var place: Vector3
## Empty if it is only walking.
var until: StringName


func _init(where: Vector3, last: StringName = &"") -> void:
	place = where
	until = last
