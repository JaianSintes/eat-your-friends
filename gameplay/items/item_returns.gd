class_name ItemReturns
extends RefCounted
## The objects that go back to the level after a while (GDD §7.4): the ones where nobody can reach
## them, and the ones that are used up. Only the host counts them.

## Seconds left of each one, by its number.
var _left: Dictionary[int, float] = {}


func wait(number: int, seconds: float) -> void:
	_left[number] = seconds


## Somebody has taken it, or it is somewhere else now.
func forget(number: int) -> void:
	_left.erase(number)


func clear() -> void:
	_left.clear()


## Lets time pass, and returns the ones that go back now. They do not wait any more.
func advance(delta: float) -> Array[int]:
	var due: Array[int] = []
	for number: int in _left:
		_left[number] -= delta
		if _left[number] <= 0.0:
			due.append(number)
	for number: int in due:
		_left.erase(number)
	return due
