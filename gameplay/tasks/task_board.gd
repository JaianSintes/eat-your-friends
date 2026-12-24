class_name TaskBoard
extends RefCounted
## Which tasks are completed (GDD §7.1). In any order, and a completed one is never undone.

const FUSE: StringName = &"fuse"
const GRATE: StringName = &"grate"
const FREIGHT_LIFT: StringName = &"freight_lift"
const TWIN_SWITCHES: StringName = &"twin_switches"
const ALL: Array[StringName] = [FUSE, GRATE, FREIGHT_LIFT, TWIN_SWITCHES]

var _completed: Array[StringName] = []


## False if it does not exist or it was already completed.
func complete(task: StringName) -> bool:
	if not ALL.has(task) or is_completed(task):
		return false
	_completed.append(task)
	return true


func is_completed(task: StringName) -> bool:
	return _completed.has(task)


func count() -> int:
	return _completed.size()
