class_name StillState
extends PlayerState
## The chef stands still while it eats who it has eliminated, or while it is stunned. It can only
## look around and speak.


func update(delta: float) -> StringName:
	player.stamina.advance(delta, false, false)
	player.glide(Vector3.ZERO, delta)
	# The match can end in the middle of it.
	return name if player.can_move and (player as Chef).is_busy() else next_state()


func exit() -> void:
	stand_up()
