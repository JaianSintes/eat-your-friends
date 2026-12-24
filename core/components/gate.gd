class_name Gate
extends Node
## Child of a solid body that opens and closes during the match. The machines do not open and
## close it at the same time, so the host cannot check who crosses it only with its own copy
## (TECH_SPEC §7.4): who saw it open has to be able to cross it.

## Seconds after closing in which the host still accepts who crosses it: what the message takes
## to arrive, and what the movement of the player takes to come back.
const LATE: float = 1.0

## Whether that player can cross it also when it is closed. It gets its body.
var is_free_for: Callable = func(_player: PlayerBase) -> bool: return false

## Whether there is a way through it: a part of the body can still be there, as in a shutter that
## does not go up to the top.
var is_open: bool = false

var _closed_for: float = INF


## The gate of that body, or null if it is always solid.
static func of(body: Node) -> Gate:
	for child: Node in body.get_children():
		if child is Gate:
			return child as Gate
	return null


func _physics_process(delta: float) -> void:
	_closed_for += delta


func open() -> void:
	is_open = true


## It has just closed.
func close() -> void:
	is_open = false
	_closed_for = 0.0


func lets_through(player: PlayerBase) -> bool:
	return _closed_for < LATE or is_free_for.call(player)
