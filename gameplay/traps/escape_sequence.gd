class_name EscapeSequence
extends RefCounted
## How somebody gets out of a trap on its own (GDD §7.6): forward, left, back and right, in that
## order, again and again. A wrong key does nothing: the one that is missing has to be pressed.

const WAYS: Array[StringName] = [&"move_forward", &"move_left", &"move_back", &"move_right"]

var _pressed: int = 0
var _total: int


func _init(sequences: int) -> void:
	_total = sequences * WAYS.size()


## The one that has to be pressed now.
func next() -> StringName:
	return WAYS[_pressed % WAYS.size()]


## False if it is not that one.
func press(way: StringName) -> bool:
	if is_done() or way != next():
		return false
	_pressed += 1
	return true


func is_done() -> bool:
	return _pressed >= _total


## From 0 to 1.
func progress() -> float:
	return float(_pressed) / _total
