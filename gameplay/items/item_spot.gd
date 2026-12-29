class_name ItemSpot
extends RefCounted
## An object of the match, and the place where it starts.

var item: StringName
var place: Transform3D


func _init(id: StringName, where: Transform3D) -> void:
	item = id
	place = where
