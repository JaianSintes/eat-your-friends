class_name PlayerState
extends State
## Common part of the states of a player.

@onready var player: PlayerBase = owner


## Uses up or recovers stamina, moves, and chooses the state of the next step.
func advance(speed: float, delta: float, is_sprinting: bool = false) -> StringName:
	player.stamina.advance(delta, is_sprinting, player.intent.wants_sprint)
	player.move(speed, delta)
	return next_state()


## After moving. Who jumps or falls while crouched stands up only if there is room.
func next_state() -> StringName:
	if player.is_on_floor():
		return player.choose_ground_state()
	return &"Air" if player.can_stand() else &"Crouch"
