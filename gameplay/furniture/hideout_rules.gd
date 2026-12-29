class_name HideoutRules
extends RefCounted
## Which furniture is open and who hides in each piece (GDD §7.5). A piece is known by its place
## in the level. Only the host has one.

## What using a piece does.
enum Act { OPEN, CLOSE, ENTER }

const NOBODY: int = 0

var _are_open: Array[bool] = []
var _occupants: PackedInt32Array = []


func _init(count: int) -> void:
	_are_open.resize(count)
	_occupants.resize(count)


## `can_enter` is whether that player fits in it. The chef never does.
static func find_act(is_it_open: bool, its_occupant: int, can_enter: bool) -> Act:
	if not is_it_open:
		return Act.OPEN
	return Act.ENTER if can_enter and its_occupant == NOBODY else Act.CLOSE


## Who enters closes it from inside.
func use(index: int, player_id: int, can_enter: bool) -> void:
	var act: Act = find_act(is_open(index), occupant_of(index), can_enter)
	_are_open[index] = act == Act.OPEN
	if act == Act.ENTER:
		empty(player_id)
		_occupants[index] = player_id


## It comes out, and leaves it open. Returns the piece, or -1 if it was in none.
func leave(player_id: int) -> int:
	var index: int = empty(player_id)
	if index >= 0:
		_are_open[index] = true
	return index


## Somebody has taken it out, or it is not in the match any more. Returns the piece, or -1.
func empty(player_id: int) -> int:
	var index: int = _occupants.find(player_id)
	if player_id == NOBODY or index < 0:
		return -1
	_occupants[index] = NOBODY
	return index


func is_open(index: int) -> bool:
	return _are_open[index]


func occupant_of(index: int) -> int:
	return _occupants[index]
