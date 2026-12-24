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


## Every state that crouches leaves the body standing, and the next one crouches it again if it
## has to. In a gap there is no room for that. The captured ones have their own place.
func stand_up() -> void:
	player.set_crouched(not player.can_stand() and not player.captivity.is_active())
