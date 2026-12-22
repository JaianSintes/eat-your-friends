class_name SprintState
extends PlayerState


func update(delta: float) -> StringName:
	return advance(player.data.sprint_speed, delta, true)
