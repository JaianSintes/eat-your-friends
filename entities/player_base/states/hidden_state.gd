class_name HiddenState
extends PlayerState
## Inside some furniture (GDD §7.5): it rests, and the key to use things takes it out.

## The key that has taken it in is still pressed.
var _was_pressed: bool = true


func enter() -> void:
	_was_pressed = true


func update(delta: float) -> StringName:
	player.stamina.advance(delta, false, false)
	var is_pressed: bool = player.can_move and player.input.read(delta).wants_interact
	if is_pressed and not _was_pressed:
		player.captivity.ask_to_leave()
	_was_pressed = is_pressed
	return &""
