class_name TrappedState
extends PlayerState
## In a trap of the chef (GDD §7.6): it can only look around, speak, and press its keys to move, in
## order, to get out.


func update(delta: float) -> StringName:
	player.stamina.advance(delta, false, false)
	if player.can_move:
		for way: StringName in player.input.read(delta).pressed_ways:
			player.captivity.struggle(way)
	return &""
