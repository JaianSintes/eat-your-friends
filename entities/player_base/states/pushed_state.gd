class_name PushedState
extends PlayerState
## Somebody has pushed this player: it goes that way, and its keys do not count.


func enter() -> void:
	player.set_crouched(player.is_crouched or player.intent.wants_crouch)


func update(delta: float) -> StringName:
	player.stamina.advance(delta, false, player.intent.wants_sprint)
	var step: Vector3 = player.push.limit_length(player.push_speed * delta)
	player.push -= step
	player.glide(step / delta, delta)
	return next_state() if player.push.is_zero_approx() else name
