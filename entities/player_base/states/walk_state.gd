class_name WalkState
extends PlayerState


func update(delta: float) -> StringName:
	return advance(player.data.walk_speed, delta)
