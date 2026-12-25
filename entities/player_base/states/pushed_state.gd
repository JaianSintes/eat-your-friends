class_name PushedState
extends PlayerState
## A Dash has knocked this player down: it goes where it was pushed and lies there, low, until
## it gets up.


func enter() -> void:
	# Who is already low may be in a gap, or about to enter one: it only slides. With room above,
	# the state Crouch has just left it standing, so its key counts too.
	var is_low: bool = player.is_crouched or player.intent.wants_crouch
	if player.is_on_floor() and not is_low:
		var height: float = GameConfig.abilities[&"dash"].push_height
		player.velocity.y = Motion.jump_speed(height, player.data.gravity)
	player.set_crouched(true)


func update(delta: float) -> StringName:
	player.stamina.advance(delta, false, false)
	var step: Vector3 = player.knockdown.advance(delta)
	# The push is faster than what takes two bodies apart: it ends before touching the chef.
	if player.probe.is_somebody_ahead(step):
		player.knockdown.crash()
		step = Vector3.ZERO
	player.glide(step / delta, delta)
	return name if player.knockdown.is_active() else next_state()


## It can end in the air, where nobody is crouched.
func exit() -> void:
	stand_up()
