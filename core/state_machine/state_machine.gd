class_name StateMachine
extends Node
## Keeps one active state among its children. Every change goes through here (TECH_SPEC §5.3).

signal changed(previous: StringName, current: StringName)

## Starts here.
@export var initial: State

var current: State


## The owner calls it when it is ready, because the states need its data.
func start() -> void:
	current = initial
	current.enter()


func update(delta: float) -> void:
	var next: StringName = current.update(delta)
	if next != &"" and next != current.name:
		change_to(next)


func change_to(state_name: StringName) -> void:
	var next: State = get_node_or_null(NodePath(state_name)) as State
	if next == null:
		push_error("[state] %s has no state %s" % [get_path(), state_name])
		return
	var previous: StringName = current.name
	current.exit()
	current = next
	current.enter()
	changed.emit(previous, state_name)
