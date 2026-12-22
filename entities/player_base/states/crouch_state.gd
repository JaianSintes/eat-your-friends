class_name CrouchState
extends PlayerState


func enter() -> void:
	player.set_crouched(true)


func update(delta: float) -> StringName:
	var next: StringName = advance(player.data.crouch_speed, delta)
	# Who jumps or falls while crouched stands up only if there is room.
	return name if next == &"Air" and not player.can_stand() else next


func exit() -> void:
	player.set_crouched(false)
