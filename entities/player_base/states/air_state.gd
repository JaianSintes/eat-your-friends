class_name AirState
extends PlayerState
## Jumping or falling. The speed that the player asks for only counts in part (air_control).


func update(delta: float) -> StringName:
	var wants_sprint: bool = (
		player.intent.wants_sprint
		and player.stamina.can_sprint()
		and not player.intent.direction.is_zero_approx()
	)
	var speed: float = player.data.sprint_speed if wants_sprint else player.walk_speed()
	return advance(speed, delta, wants_sprint)
