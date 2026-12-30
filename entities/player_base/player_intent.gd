class_name PlayerIntent
extends RefCounted
## What the player wants to do in one physics step.

## Right and forward, of length 1 at most.
var direction: Vector2 = Vector2.ZERO
var wants_sprint: bool = false
var wants_crouch: bool = false
## Only in the step in which the key is pressed.
var wants_jump: bool = false
## While the key is pressed.
var wants_interact: bool = false
## The chef uses its hands. Only in the step in which the key is pressed.
var wants_grab: bool = false
## While the key is pressed.
var holds_grab: bool = false
## Turn the flashlight on or off. Only in the step in which the key is pressed.
var wants_flashlight: bool = false
## Only in the step in which the key is pressed.
var wants_ability: bool = false
## While the key is pressed.
var holds_ability: bool = false
## Of the chef. Only in the step in which the key is pressed.
var wants_smell: bool = false
var wants_disguise: bool = false
## Drop what it has in its hand. Only in the step in which the key is pressed.
var wants_drop: bool = false
## Use what it has in its hand. Only in the step in which the key is pressed.
var wants_use: bool = false
## While the key is pressed.
var holds_use: bool = false
## While the key is pressed.
var holds_throw: bool = false
## The ones of EscapeSequence that are pressed in this step.
var pressed_ways: Array[StringName] = []
## A menu is open: what was being held is let go without doing it.
var is_interrupted: bool = false
## From 1 to 5, or 0. Only in the step in which its key is pressed.
var slot: int = 0
## To the next slot or to the previous one, or 0.
var slot_step: int = 0


## What the hands do, and the ability: the player is choosing something with them.
func forget_hands() -> void:
	wants_ability = false
	wants_disguise = false
	holds_ability = false
	wants_drop = false
	wants_use = false
	holds_use = false
	holds_throw = false
	is_interrupted = true
	slot = 0
	slot_step = 0
