class_name Pockets
extends RefCounted
## What a player carries, and which of it is in its hand (GDD §7.4). The objects go by their
## number in the match.

const NOTHING: int = 0

## The slot of its hand, from 0. With an empty one, it has nothing in its hand.
var active: int = 0

var _numbers: Array[int] = []


func _init(slots: int) -> void:
	_numbers.resize(slots)
	_numbers.fill(NOTHING)


## It never loses one.
func grow(slots: int) -> void:
	while _numbers.size() < slots:
		_numbers.append(NOTHING)


func size() -> int:
	return _numbers.size()


func has_room() -> bool:
	return _numbers.has(NOTHING)


## It goes to its hand, or to the first free slot, that becomes the one of its hand. False if
## there is no room.
func add(number: int) -> bool:
	if not has_room():
		return false
	if in_hand() != NOTHING:
		active = _numbers.find(NOTHING)
	_numbers[active] = number
	return true


## False if it was not here.
func remove(number: int) -> bool:
	var slot: int = _numbers.find(number)
	if number == NOTHING or slot < 0:
		return false
	_numbers[slot] = NOTHING
	return true


func in_hand() -> int:
	return _numbers[active]


func at(slot: int) -> int:
	return _numbers[slot]


## Without the empty slots, and first the one in its hand.
func all() -> Array[int]:
	var found: Array[int] = _numbers.filter(func(number: int) -> bool: return number != NOTHING)
	if in_hand() != NOTHING:
		found.erase(in_hand())
		found.push_front(in_hand())
	return found


## False if there is no such slot.
func select(slot: int) -> bool:
	if slot < 0 or slot >= _numbers.size():
		return false
	active = slot
	return true
