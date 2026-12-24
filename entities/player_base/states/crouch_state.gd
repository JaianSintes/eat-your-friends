class_name CrouchState
extends PlayerState


func enter() -> void:
	player.set_crouched(true)


func update(delta: float) -> StringName:
	return advance(player.data.crouch_speed, delta)


func exit() -> void:
	stand_up()
