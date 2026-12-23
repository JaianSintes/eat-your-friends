class_name WalkState
extends PlayerState


func update(delta: float) -> StringName:
	return advance(player.walk_speed(), delta)
