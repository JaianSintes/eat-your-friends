class_name IdleState
extends PlayerState


func update(delta: float) -> StringName:
	return advance(0.0, delta)
