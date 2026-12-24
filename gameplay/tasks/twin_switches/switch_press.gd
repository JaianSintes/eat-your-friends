class_name SwitchPress
extends RefCounted
## The press of one of the two switches (GDD §7.2): who did it, and the time that the other one
## has to arrive. Only the clock of the host counts, between the two messages that it gets.

const NOBODY: int = 0

## Who has pressed it, or NOBODY.
var presser_id: int = NOBODY

## Seconds left. INF if nobody is waiting.
var _left: float = INF


func press(player_id: int, window: float) -> void:
	presser_id = player_id
	_left = window


func is_pressed() -> bool:
	return presser_id != NOBODY


## Lets time pass. True only in the step in which the other one is already late.
func advance(delta: float) -> bool:
	_left -= delta
	if _left >= 0.0:
		return false
	stop_waiting()
	return true


## The other one has arrived: it stays pressed.
func stop_waiting() -> void:
	_left = INF


## Back to the start.
func clear() -> void:
	presser_id = NOBODY
	stop_waiting()
