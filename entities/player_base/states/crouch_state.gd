class_name CrouchState
extends PlayerState


func enter() -> void:
	player.set_crouched(true)


func update(delta: float) -> StringName:
	return advance(player.data.crouch_speed, delta)


## An ability or a push can take it out of here in a gap. The captured ones have their own place.
func exit() -> void:
	player.set_crouched(not player.can_stand() and not player.captivity.is_active())
