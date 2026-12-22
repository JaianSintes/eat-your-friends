class_name JumpWindow
extends RefCounted
## Forgives a jump asked a little late, after leaving the floor (coyote time), or a little
## early, before touching it (buffer).

var _coyote_time: float
var _buffer: float
var _since_floor: float = INF
var _since_asked: float = INF


func _init(data: CharacterData) -> void:
	_coyote_time = data.coyote_time
	_buffer = data.jump_buffer


## Returns true if the character jumps in this step.
func advance(delta: float, is_on_floor: bool, is_asked: bool) -> bool:
	_since_floor = 0.0 if is_on_floor else _since_floor + delta
	_since_asked = 0.0 if is_asked else _since_asked + delta
	if _since_floor > _coyote_time or _since_asked > _buffer:
		return false
	# Used up: neither the same floor nor the same key gives a second jump.
	_since_floor = INF
	_since_asked = INF
	return true
