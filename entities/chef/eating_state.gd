class_name EatingState
extends PlayerState
## The chef stands still and eats who it has eliminated. It can only look around and speak.


func update(delta: float) -> StringName:
	player.stamina.advance(delta, false, false)
	player.glide(Vector3.ZERO, delta)
	# The match can end in the middle of it.
	return name if player.can_move and (player as Chef).meal.is_active else next_state()


func exit() -> void:
	stand_up()
