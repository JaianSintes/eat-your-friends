class_name AbilityState
extends PlayerState
## The ability moves the body, until it says that it has finished, or until something worse
## happens to the player.


## Who goes crouched fits in a gap.
func enter() -> void:
	player.set_crouched(player.is_crouched or player.intent.wants_crouch)


func update(delta: float) -> StringName:
	player.stamina.advance(delta, false, player.intent.wants_sprint)
	# The match can end in the middle of it.
	var goes_on: bool = player.can_move and player.ability.move(delta)
	return name if goes_on else next_state()


## It can end in the air, where nobody is crouched.
func exit() -> void:
	player.ability.leave()
	stand_up()
