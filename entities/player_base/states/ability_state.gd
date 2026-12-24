class_name AbilityState
extends PlayerState
## The ability moves the body, until it says that it has finished.


func update(delta: float) -> StringName:
	player.stamina.advance(delta, false, false)
	# The match can end in the middle of it.
	var goes_on: bool = player.can_move and player.ability.move(delta)
	return name if goes_on else next_state()
