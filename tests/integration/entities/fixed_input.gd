class_name FixedInput
extends PlayerInput
## Keys that the test presses.

var keys: PlayerIntent = PlayerIntent.new()


func read(_delta: float) -> PlayerIntent:
	var now: PlayerIntent = PlayerIntent.new()
	now.direction = keys.direction
	now.wants_sprint = keys.wants_sprint
	now.wants_crouch = keys.wants_crouch
	now.wants_jump = keys.wants_jump
	now.wants_interact = keys.wants_interact
	now.wants_grab = keys.wants_grab
	now.holds_grab = keys.holds_grab
	now.wants_flashlight = keys.wants_flashlight
	now.wants_ability = keys.wants_ability
	now.wants_smell = keys.wants_smell
	now.disguise = keys.disguise
	keys.disguise = 0
	keys.wants_jump = false
	keys.wants_grab = false
	keys.wants_flashlight = false
	keys.wants_ability = false
	keys.wants_smell = false
	return now
