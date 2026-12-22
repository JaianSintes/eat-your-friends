class_name State
extends Node
## One state of a StateMachine. The name of the node is the name of the state.


func enter() -> void:
	pass


func exit() -> void:
	pass


## Runs once per physics step while the state is active. Returns the name of the next state,
## or empty to stay in this one.
func update(_delta: float) -> StringName:
	return &""
