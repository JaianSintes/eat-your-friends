class_name MissionData
extends Resource
## One of the missions of the veteran (GDD §7.9). Its identifier is the name of its file.

## What it can ask for, if it asks for objects.
@export var objects: Array[StringName] = []
## How many of them, all different.
@export var asked_count: int = 0


func find_problems() -> PackedStringArray:
	if asked_count < 0 or asked_count > objects.size():
		return ["it asks for more objects than it knows"]
	return []
