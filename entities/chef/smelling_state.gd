class_name SmellingState
extends PlayerState
## The chef stands still and smells, until it ends or until it moves.


## It can smell crouched.
func enter() -> void:
	player.set_crouched(player.is_crouched or player.intent.wants_crouch)


func update(delta: float) -> StringName:
	player.stamina.advance(delta, false, player.intent.wants_sprint)
	# The match can end in the middle of it.
	var goes_on: bool = player.can_move and (player as Chef).smell.move(delta)
	return name if goes_on else next_state()


func exit() -> void:
	(player as Chef).smell.leave()
	stand_up()
