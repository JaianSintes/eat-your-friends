class_name PushedState
extends PlayerState
## Somebody has pushed this player: it goes that way, and its keys do not count.


func enter() -> void:
	player.set_crouched(player.is_crouched or player.intent.wants_crouch)


func update(delta: float) -> StringName:
	player.stamina.advance(delta, false, player.intent.wants_sprint)
	var step: Vector3 = player.push.limit_length(player.push_speed * delta)
	# The push is faster than what takes two bodies apart: it ends before touching the chef.
	if player.probe.is_somebody_ahead(step):
		player.push = Vector3.ZERO
		return next_state()
	player.push -= step
	player.glide(step / delta, delta)
	return next_state() if player.push.is_zero_approx() else name


## It can end in the air, where nobody is crouched.
func exit() -> void:
	stand_up()
